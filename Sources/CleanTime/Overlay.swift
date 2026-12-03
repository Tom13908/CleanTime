import AppKit

/// 在所有显示器上铺满纯黑窗口，并管理角落提示。
final class CleanOverlay {

    private var windows: [NSWindow] = []
    private var surfaces: [CleanSurfaceView] = []
    private var observing = false

    func show() {
        build()
        guard !observing else { return }
        observing = true
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenChange),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
    }

    func hide() {
        if observing {
            observing = false
            NotificationCenter.default.removeObserver(
                self,
                name: NSApplication.didChangeScreenParametersNotification,
                object: nil
            )
        }
        teardown()
    }

    func updateProgress(_ value: CGFloat?) {
        for surface in surfaces { surface.progress = value }
    }

    @objc private func handleScreenChange() {
        // 插拔显示器后重建窗口，保持每块屏都被盖住
        let value = surfaces.first?.progress
        teardown()
        build()
        updateProgress(value)
    }

    private func build() {
        for screen in NSScreen.screens {
            let window = NSWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.isReleasedWhenClosed = false
            window.backgroundColor = .black
            window.isOpaque = true
            window.hasShadow = false
            // shielding 级别高于屏保和菜单栏，会盖住 Dock、通知与全屏应用
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary]
            window.animationBehavior = .none
            window.isMovable = false
            window.isMovableByWindowBackground = false
            window.setFrame(screen.frame, display: true)

            let surface = CleanSurfaceView(frame: NSRect(origin: .zero, size: screen.frame.size))
            surface.autoresizingMask = [.width, .height]
            window.contentView = surface
            window.orderFrontRegardless()

            windows.append(window)
            surfaces.append(surface)
        }
    }

    private func teardown() {
        for window in windows {
            window.orderOut(nil)
            window.contentView = nil
        }
        windows.removeAll()
        surfaces.removeAll()
    }
}

/// 单个显示器上的黑屏画布。
final class CleanSurfaceView: NSView {

    private let hint = HintPanel()

    var progress: CGFloat? {
        get { hint.progress }
        set { hint.progress = newValue }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.backgroundColor = NSColor.black.cgColor
        addSubview(hint)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.setFill()
        bounds.fill()
    }

    override func layout() {
        super.layout()
        let size = hint.intrinsicSize
        hint.frame = NSRect(
            x: bounds.width - 26 - size.width,
            y: bounds.height - 26 - size.height,
            width: size.width,
            height: size.height
        )
    }

    /// 万一事件拦截失效，窗口本身也把点击吃掉
    override func hitTest(_ point: NSPoint) -> NSView? {
        bounds.contains(point) ? self : nil
    }

    override func swipe(with event: NSEvent) {}
    override func magnify(with event: NSEvent) {}
    override func rotate(with event: NSEvent) {}
}

/// 右下角的提示块：一个呼吸的状态点 + 退出说明（按住时下方出现进度条）。
final class HintPanel: NSView {

    var progress: CGFloat? {
        didSet { needsDisplay = true }
    }

    private static let dotDiameter: CGFloat = 6
    private static let dotGap: CGFloat = 8
    private static let barHeight: CGFloat = 2
    private static let barTopGap: CGFloat = 7
    private static let minWidth: CGFloat = 150

    private static let hintFont = NSFont.systemFont(ofSize: 11, weight: .regular)

    /// 呼吸亮度 0.55...1.0
    private var breathPhase: CGFloat = 0
    private var breathLevel: CGFloat = 1
    private var breathTimer: Timer?

    override var isFlipped: Bool { true }

    private var idleText: String { L10n.s.overlayHint }
    private var activeText: String { L10n.s.overlayStatusActive }

    var intrinsicSize: NSSize {
        let idleSize = Self.measure(idleText)
        let activeSize = Self.measure(activeText)
        let textWidth = max(idleSize.width, activeSize.width)
        // ⌃⌥⌘⇧ 这类符号用 size(withAttributes:) 量出来偏窄，末尾会被吃掉几个像素，
        // 所以统一留 6pt 余量
        let width = textWidth + Self.dotDiameter + Self.dotGap + 6
        let height = max(idleSize.height, Self.dotDiameter) + Self.barTopGap + Self.barHeight
        return NSSize(width: max(ceil(width), Self.minWidth), height: ceil(height))
    }

    private static func measure(_ text: String) -> NSSize {
        let rect = (text as NSString).boundingRect(
            with: NSSize(width: CGFloat.greatestFiniteMagnitude,
                         height: CGFloat.greatestFiniteMagnitude),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: hintFont]
        )
        return NSSize(width: ceil(rect.width), height: ceil(rect.height))
    }

    // MARK: - 呼吸

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window == nil {
            stopBreathing()
        } else {
            startBreathing()
        }
    }

    deinit {
        breathTimer?.invalidate()
    }

    private func startBreathing() {
        guard breathTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0 / 25.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            self.breathPhase += 0.15
            if self.breathPhase > 2 * .pi { self.breathPhase -= 2 * .pi }
            self.breathLevel = 0.55 + 0.45 * (0.5 + 0.5 * sin(self.breathPhase))
            self.needsDisplay = true
        }
        RunLoop.main.add(timer, forMode: .common)
        breathTimer = timer
    }

    private func stopBreathing() {
        breathTimer?.invalidate()
        breathTimer = nil
    }

    // MARK: - 绘制

    override func draw(_ dirtyRect: NSRect) {
        let active = progress != nil
        let text = active ? activeText : idleText
        let attrs: [NSAttributedString.Key: Any] = [
            .font: Self.hintFont,
            .foregroundColor: NSColor(white: active ? 0.68 : 0.42, alpha: 1)
        ]
        let textSize = (text as NSString).size(withAttributes: attrs)

        let dotColor = active ? NSColor.systemYellow : NSColor.systemGreen
        let baseAlpha: CGFloat = active ? 0.95 : 0.75
        dotColor.withAlphaComponent(baseAlpha * breathLevel).setFill()
        NSBezierPath(ovalIn: NSRect(
            x: 0,
            y: (textSize.height - Self.dotDiameter) / 2,
            width: Self.dotDiameter,
            height: Self.dotDiameter
        )).fill()

        (text as NSString).draw(
            at: NSPoint(x: Self.dotDiameter + Self.dotGap, y: 0),
            withAttributes: attrs
        )

        if let progress {
            let y = bounds.height - Self.barHeight
            let clamped = max(0, min(1, progress))

            NSColor(white: 0.22, alpha: 1).setFill()
            NSRect(x: 0, y: y, width: bounds.width, height: Self.barHeight).fill()

            NSColor.systemGreen.withAlphaComponent(0.9).setFill()
            NSRect(x: 0, y: y, width: bounds.width * clamped, height: Self.barHeight).fill()
        }
    }
}
