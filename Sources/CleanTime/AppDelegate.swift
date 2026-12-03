import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {

    private let overlay = CleanOverlay()
    private var blocker: EventBlocker?
    private var activity: NSObjectProtocol?
    private var permissionProbe: Timer?
    private var launcher: LauncherWindow?
    private var guide: PermissionGuideWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 重置权限之后重启的那一次，直接进引导，不再经过启动窗口
        if CommandLine.arguments.contains("--request-permission") {
            runPermissionFlow()
        } else {
            showLauncher()
        }
    }

    /// 用户再次双击图标时，把当前该显示的窗口拉回前面。
    /// 没有这个，窗口被别的应用挡住之后看起来就像程序没反应。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard blocker == nil else { return true }

        if let launcher, launcher.isVisible {
            launcher.present()
        } else if let guide, guide.isVisible {
            guide.present()
        } else if let launcher {
            launcher.present()
        } else {
            showLauncher()
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        permissionProbe?.invalidate()
        blocker?.stop()
        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
    }

    // MARK: - 启动窗口

    private func showLauncher() {
        let window = LauncherWindow()
        window.onEnter = { [weak self] in
            self?.handleEnterTapped()
        }
        window.onClose = { NSApp.terminate(nil) }
        launcher = window
        window.present()
    }

    private func handleEnterTapped() {
        if Permissions.isTrusted {
            launcher?.dismiss()
            enterCleanMode()
        } else {
            launcher?.dismiss()
            runPermissionFlow()
        }
    }

    // MARK: - 权限

    private func runPermissionFlow() {
        guard guide == nil else {
            guide?.present()
            return
        }

        let window = PermissionGuideWindow()
        window.onOpenSettings = { Permissions.openSettings() }
        window.onReset = { [weak self] in self?.resetPermissionAndRelaunch() }
        window.onClose = { NSApp.terminate(nil) }
        guide = window
        window.present()

        // 注册进「辅助功能」列表并触发系统授权弹窗
        Permissions.requestPrompt()

        // 用户授权后不用重启程序，轮询到就直接开始
        let timer = Timer(timeInterval: 0.5, repeats: true) { [weak self] timer in
            guard let self else {
                timer.invalidate()
                return
            }
            guard Permissions.isTrusted else { return }
            timer.invalidate()
            self.permissionProbe = nil
            self.enterCleanMode()
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionProbe = timer
    }

    // MARK: - 清洁模式

    private func enterCleanMode() {
        guard blocker == nil else { return }
        permissionProbe?.invalidate()
        permissionProbe = nil

        let blocker = EventBlocker()
        blocker.onProgress = { [weak self] value in
            self?.overlay.updateProgress(value)
        }
        blocker.onCancel = { [weak self] in
            self?.overlay.updateProgress(nil)
        }
        blocker.onTriggered = { [weak self] in
            self?.leaveCleanMode()
        }

        // 先接管输入，再铺黑屏。顺序反过来的话，黑屏期间会有输入漏过去。
        guard blocker.start() else {
            showFailureAlert()
            NSApp.terminate(nil)
            return
        }

        self.blocker = blocker

        // 隐藏窗口不触发 windowWillClose，不会被当成「用户关窗」
        launcher?.dismiss()
        guide?.dismiss()
        overlay.show()
        NSApp.activate(ignoringOtherApps: true)

        activity = ProcessInfo.processInfo.beginActivity(
            options: [.idleDisplaySleepDisabled, .userInitiated],
            reason: "CleanTime运行中，保持屏幕点亮"
        )
    }

    private func leaveCleanMode() {
        blocker?.stop()
        blocker = nil

        if let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }

        overlay.hide()
        NSApp.terminate(nil)
    }

    /// 清掉本应用在辅助功能列表里的记录，重启程序，新实例直接进入授权引导。
    ///
    /// 这是给「系统设置里开关明明开着，程序却始终认为没权限」准备的出口。
    /// 根因是 ad-hoc 签名的 app 靠 cdhash 识别，重新构建后旧记录就对不上了。
    private func resetPermissionAndRelaunch() {
        let bundleID = Bundle.main.bundleIdentifier ?? "dev.junwelee.cleantime"

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        task.arguments = ["reset", "Accessibility", bundleID]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice

        var succeeded = false
        do {
            try task.run()
            task.waitUntilExit()
            succeeded = task.terminationStatus == 0
        } catch {
            succeeded = false
        }

        guard succeeded else {
            // 系统拒绝了重置请求，退回手动路径：把设置页推到前面，
            // 用户照窗口里的说明自己删条目。
            Permissions.openSettings()
            return
        }

        relaunchApp(requestingPermission: true)
    }

    private func relaunchApp(requestingPermission: Bool = false) {
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        if requestingPermission {
            config.arguments = ["--request-permission"]
        }
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: config) { _, _ in
            DispatchQueue.main.async { NSApp.terminate(nil) }
        }
    }

    private func showFailureAlert() {
        let alert = NSAlert()
        alert.messageText = L10n.s.failureTitle
        alert.informativeText = L10n.s.failureBody
        NSApp.activate(ignoringOtherApps: true)
        alert.window.level = .floating
        alert.runModal()
    }
}

// MARK: - 权限工具

enum Permissions {

    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// 把本 App 注册进「辅助功能」列表，并触发系统授权弹窗。
    static func requestPrompt() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openSettings() {
        let target = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        guard let url = URL(string: target) else { return }
        NSWorkspace.shared.open(url)
    }
}
