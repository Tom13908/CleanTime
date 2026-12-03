import AppKit

let application = NSApplication.shared
let appDelegate = AppDelegate()
application.delegate = appDelegate

// 常驻 Dock，清洁模式运行期间也能在 Dock 里看到
application.setActivationPolicy(.regular)

// 最小菜单，让 Cmd+Q 和 Cmd+H 有落脚点
let mainMenu = NSMenu()
let appMenuItem = NSMenuItem()
mainMenu.addItem(appMenuItem)

let appMenu = NSMenu()
appMenu.addItem(withTitle: L10n.s.menuAbout,
                action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
                keyEquivalent: "")
appMenu.addItem(.separator())
appMenu.addItem(withTitle: L10n.s.menuHide,
                action: #selector(NSApplication.hide(_:)),
                keyEquivalent: "h")
appMenu.addItem(.separator())
appMenu.addItem(withTitle: L10n.s.menuQuit,
                action: #selector(NSApplication.terminate(_:)),
                keyEquivalent: "q")
appMenuItem.submenu = appMenu

application.mainMenu = mainMenu
application.run()
