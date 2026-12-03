import AppKit

/// 启动窗口：一个图标、一句说明、一个蓝色主按钮。
final class LauncherWindow: NSObject, NSWindowDelegate {

    var onEnter: (() -> Void)?
    var onClose: (() -> Void)?

    private let window: NSWindow

    override init() {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 400, height: 360),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        super.init()

        window.title = L10n.s.appName
        window.isReleasedWhenClosed = false
        window.isMovableByWindowBackground = true
        window.delegate = self

        let (content, stack) = makeContent()
        window.contentView = content
        content.layoutSubtreeIfNeeded()
        let fit = stack.fittingSize
        window.setContentSize(NSSize(
            width: max(400, ceil(fit.width) + 80),
            height: ceil(fit.height) + 64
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
        let container = NSView(frame: NSRect(x: 0, y: 0, width: 400, height: 360))

        let iconView = NSImageView()
        iconView.image = NSImage(named: NSImage.applicationIconName) ?? NSApp.applicationIconImage
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 92).isActive = true
        iconView.heightAnchor.constraint(equalToConstant: 92).isActive = true

        let title = NSTextField(labelWithString: L10n.s.appName)
        title.font = .systemFont(ofSize: 20, weight: .semibold)
        title.alignment = .center

        let subtitle = NSTextField(wrappingLabelWithString: L10n.s.launcherSubtitle)
        subtitle.font = .systemFont(ofSize: 12.5)
        subtitle.textColor = .secondaryLabelColor
        subtitle.alignment = .center
        subtitle.preferredMaxLayoutWidth = 320

        let button = PrimaryButton()
        button.title = L10n.s.launcherButton
        button.target = self
        button.action = #selector(handleEnter)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.widthAnchor.constraint(equalToConstant: 240).isActive = true
        button.heightAnchor.constraint(equalToConstant: 44).isActive = true

        let hint = NSTextField(labelWithString: L10n.s.launcherHint)
        hint.font = .systemFont(ofSize: 11)
        hint.textColor = .tertiaryLabelColor
        hint.alignment = .center

        let stack = NSStackView(views: [iconView, title, subtitle, button, hint])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 0
        stack.setCustomSpacing(18, after: iconView)
        stack.setCustomSpacing(8, after: title)
        stack.setCustomSpacing(26, after: subtitle)
        stack.setCustomSpacing(16, after: button)
        stack.translatesAutoresizingMaskIntoConstraints = false

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: container.topAnchor, constant: 32),
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 40),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -40),
            stack.bottomAnchor.constraint(lessThanOrEqualTo: container.bottomAnchor, constant: -32)
        ])

        return (container, stack)
    }

    // MARK: - 动作

    @objc private func handleEnter() {
        onEnter?()
    }

    func windowWillClose(_ notification: Notification) {
        onClose?()
    }
}

/// 蓝色填充的圆角主按钮。系统圆角按钮的染色不够明显，自己画。
final class PrimaryButton: NSButton {

    private let baseColor = NSColor(srgbRed: 0.10, green: 0.56, blue: 0.90, alpha: 1)
    private var hovering = false
    private var pressing = false

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        isBordered = false
        focusRingType = .none
        wantsLayer = true
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var isFlipped: Bool { true }

    private var currentColor: NSColor {
        if pressing { return baseColor.blended(withFraction: 0.18, of: .black) ?? baseColor }
        if hovering { return baseColor.blended(withFraction: 0.14, of: .white) ?? baseColor }
        return baseColor
    }

    override func draw(_ dirtyRect: NSRect) {
        let path = NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10)
        currentColor.setFill()
        path.fill()

        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 14, weight: .semibold),
            .foregroundColor: NSColor.white
        ]
        let text = title as NSString
        let size = text.size(withAttributes: attrs)
        text.draw(
            at: NSPoint(x: (bounds.width - size.width) / 2,
                        y: (bounds.height - size.height) / 2),
            withAttributes: attrs
        )
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeInKeyWindow],
            owner: self,
            userInfo: nil
        ))
    }

    override func mouseEntered(with event: NSEvent) {
        hovering = true
        needsDisplay = true
    }

    override func mouseExited(with event: NSEvent) {
        hovering = false
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        pressing = true
        needsDisplay = true
        super.mouseDown(with: event)
    }

    override func mouseUp(with event: NSEvent) {
        pressing = false
        needsDisplay = true
        super.mouseUp(with: event)
    }
}
