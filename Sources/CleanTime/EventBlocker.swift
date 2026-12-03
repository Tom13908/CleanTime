import CoreGraphics
import Foundation

/// 在 HID 层截获全部输入事件，并识别退出组合键。
///
/// 拦截位置选在 `.cghidEventTap`（硬件层之后第一个用户态出口），
/// 加上 `.headInsertEventTap` 保证优先于其他 tap。
/// 回调对每个事件都返回 `nil`，即彻底吞掉，不向上层分发。
final class EventBlocker {

    /// 退出组合键 = Control + Option + Command + Shift + Q
    static let exitFlags: CGEventFlags = [.maskControl, .maskAlternate, .maskCommand, .maskShift]
    /// kVK_ANSI_Q，键盘物理位置，与输入法/布局无关
    static let exitKey: Int64 = 12
    /// 需要持续按住的时长，防误触
    static let holdSeconds: CFTimeInterval = 2.0

    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var holdStart: CFTimeInterval?
    private var ticker: Timer?
    private var qIsDown = false

    /// 按住进度 0...1
    var onProgress: ((CGFloat) -> Void)?
    /// 中途松开，需要清除进度显示
    var onCancel: (() -> Void)?
    /// 组合键按满时长，可以退出
    var onTriggered: (() -> Void)?

    // MARK: - 生命周期

    /// 创建并启用事件拦截。失败通常意味着缺少辅助功能权限。
    @discardableResult
    func start() -> Bool {
        guard tap == nil else { return true }
        clearCombo()

        // 覆盖 0...31 全部 CGEventType。不用 ~0，避免带上保留位导致创建失败。
        let mask: CGEventMask = (1 << 32) - 1

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: Self.callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        self.tap = tap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        clearCombo()
        qIsDown = false
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
            CFMachPortInvalidate(tap)
        }
        tap = nil
        source = nil
    }

    // MARK: - 事件处理

    private static let callback: CGEventTapCallBack = { _, type, event, refcon in
        guard let refcon else { return nil }
        let blocker = Unmanaged<EventBlocker>.fromOpaque(refcon).takeUnretainedValue()
        return blocker.handle(type: type, event: event)
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        // 系统在回调过慢时会自动停用 tap，必须重新打开，否则输入会漏过去
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            return nil
        }
        track(type: type, event: event)
        return nil
    }

    private func track(type: CGEventType, event: CGEvent) {
        switch type {
        case .keyDown:
            guard event.getIntegerValueField(.keyboardEventKeycode) == Self.exitKey else { return }
            qIsDown = true
            // 先按住四个修饰键、再按 Q 的路径
            if event.flags.isSuperset(of: Self.exitFlags) {
                beginHold()
            } else {
                cancelHold()
            }

        case .keyUp:
            guard event.getIntegerValueField(.keyboardEventKeycode) == Self.exitKey else { return }
            qIsDown = false
            cancelHold()

        case .flagsChanged:
            // 先按 Q、再补齐四个修饰键的路径
            if event.flags.isSuperset(of: Self.exitFlags) {
                if qIsDown { beginHold() }
            } else {
                cancelHold()
            }

        default:
            break
        }
    }

    // MARK: - 长按计时

    private func beginHold() {
        guard holdStart == nil else { return }
        holdStart = CFAbsoluteTimeGetCurrent()

        let timer = Timer(timeInterval: 1.0 / 30.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        ticker = timer
    }

    private func tick() {
        guard let start = holdStart else { return }
        let ratio = (CFAbsoluteTimeGetCurrent() - start) / Self.holdSeconds
        if ratio >= 1 {
            completeHold()
        } else {
            onProgress?(CGFloat(ratio))
        }
    }

    private func completeHold() {
        let fire = onTriggered
        clearCombo()
        qIsDown = false
        // 不在 tap 回调栈里拆掉 tap 本身，推到下一个 run loop 周期
        DispatchQueue.main.async { [weak self] in
            self?.stop()
            fire?()
        }
    }

    private func cancelHold() {
        guard holdStart != nil else { return }
        clearCombo()
        onCancel?()
    }

    private func clearCombo() {
        ticker?.invalidate()
        ticker = nil
        holdStart = nil
    }
}
