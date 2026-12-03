import AppKit

/// 等待辅助功能授权时显示的常驻窗口。
///
/// 用窗口而不是 modal alert，是因为 alert 关掉之后进程还在后台轮询，
/// 此时没有任何可见界面，用户再双击图标只会把隐形进程激活，看起来像没反应。
final class PermissionGuideWindow: NSObject, NSWindowDelegate {

    var onOpenSettings: (() -> Void)?
    var onReset: (() -> Void)?
    var onClose: (() -> Void)?

    private let window: NSWindow
    private let appPath: String
    private let statusLabel = NSTextField(labelWithString: L10n.s.statusWaiting)

    init(appPath: String = Bundle.main.bundlePath) {
        self.appPath = appPath
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 468, height: 318),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        super.init()

        window.title = L10n.s.appName
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.delegate = self

        // 窗口尺寸跟着内容走：提示里带 Bundle 路径，各语言文案长度也差很多
        let (content, stack) = makeContent()
        window.contentView = content
        content.layoutSubtreeIfNeeded()
        let fit = stack.fittingSize
        window.setContentSize(NSSize(
            width: max(468, ceil(fit.width) + 60),
            height: ceil(fit.height) + 52
        ))
        window.center()
    }

    func present() {
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    func dismiss() {
        window.orderOut(nil)
    }

    var isVisible: Bool {
        window.isVisible
    }

    /// 仅用于离屏渲染验证
    var contentViewForSnapshot: NSView? { window.contentView }

    // MARK: - 界面

    private func makeContent() -> (NSView, NSStackView) {
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 468, height: 400))

        let title = NSTextField(labelWithString: L10n.s.appName)
        title.font = .systemFont(ofSize: 19, weight: .semibold)

        let intro = makeLabel(L10n.s.guideIntro)
        intro.textColor = .secondaryLabelColor

        let need = makeLabel(L10n.s.guideNeed)
        need.textColor = .secondaryLabelColor

        let steps = makeLabel(L10n.s.guideSteps)
        steps.textColor = .labelColor

        let hint = makeLabel(String(format: L10n.s.guideHint, appPath))
        hint.font = .systemFont(ofSize: 11.5)
        hint.textColor = .tertiaryLabelColor

        let settingsButton = NSButton(title: L10n.s.buttonOpenSettings, target: self, action: #selector(handleOpenSettings))
        settingsButton.bezelStyle = .rounded
        settingsButton.keyEquivalent = "\r"

        let resetButton = NSButton(title: L10n.s.buttonReset, target: self, action: #selector(handleReset))
        resetButton.bezelStyle = .rounded

        let quitButton = NSButton(title: L10n.s.buttonQuit, target: self, action: #selector(handleQuit))
        quitButton.bezelStyle = .rounded

        let buttonRow = NSStackView(views: [settingsButton, resetButton, quitButton])
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 10

        let spinner = NSProgressIndicator()
        spinner.style = .spinning
        spinner.controlSize = .small
        spinner.isIndeterminate = true
        spinner.startAnimation(nil)

        statusLabel.font = .systemFont(ofSize: 11)
        statusLabel.textColor = .tertiaryLabelColor

        let statusRow = NSStackView(views: [spinner, statusLabel])
        statusRow.orientation = .horizontal
        statusRow.spacing = 7
        statusRow.alignment = .centerY

        let stack = NSStackView(views: [title, intro, need, steps, hint, buttonRow, statusRow])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 13
        stack.setCustomSpacing(8, after: title)
        stack.setCustomSpacing(20, after: steps)
        stack.setCustomSpacing(20, after: hint)
        stack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 26),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 30),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -30),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -26),
            spinner.widthAnchor.constraint(equalToConstant: 13),
            spinner.heightAnchor.constraint(equalToConstant: 13)
        ])

        return (container, stack)
    }

    private func makeLabel(_ text: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: text)
        label.font = .systemFont(ofSize: 12.5)
        label.isSelectable = false
        label.preferredMaxLayoutWidth = 408
        return label
    }

    // MARK: - 动作

    @objc private func handleOpenSettings() {
        onOpenSettings?()
        statusLabel.stringValue = L10n.s.statusSettingsOpened
    }

    @objc private func handleReset() {
        let alert = NSAlert()
        alert.messageText = L10n.s.resetTitle
        alert.informativeText = L10n.s.resetBody
        alert.alertStyle = .warning
        alert.addButton(withTitle: L10n.s.resetConfirm)
        alert.addButton(withTitle: L10n.s.resetCancel)

        NSApp.activate(ignoringOtherApps: true)
        alert.window.level = .floating

        if alert.runModal() == .alertFirstButtonReturn {
            onReset?()
        }
    }

    @objc private func handleQuit() {
        onClose?()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }
}
