import Foundation

/// 一套文案。新增语言时补一个 `Strings` 实例即可，
/// 漏字段会在编译期报错，不会静默回退到中文。
struct Strings {

    let appName: String

    // 启动窗口
    let launcherSubtitle: String
    let launcherButton: String
    let launcherHint: String

    // 权限引导
    let guideIntro: String
    let guideNeed: String
    let guideSteps: String
    /// 含一个 %@ 占位符，用于插入 app 路径
    let guideHint: String
    let buttonOpenSettings: String
    let buttonReset: String
    let buttonQuit: String
    let statusWaiting: String
    let statusSettingsOpened: String

    // 重置权限确认
    let resetTitle: String
    let resetBody: String
    let resetConfirm: String
    let resetCancel: String

    // 黑屏提示
    let overlayStatusActive: String
    let overlayHint: String

    // 失败提示
    let failureTitle: String
    let failureBody: String

    // 菜单
    let menuAbout: String
    let menuHide: String
    let menuQuit: String
}

enum L10n {

    /// 按系统语言列表的顺序取第一个能匹配上的。
    /// 读 `AppleLanguages` 是为了让 `-AppleLanguages` 启动参数能覆盖，方便本地验证。
    static let s: Strings = resolve()

    static func resolve() -> Strings {
        // 读 AppleLanguages 而不是只用 Locale.preferredLanguages，
        // 这样 -AppleLanguages 启动参数也能覆盖，方便逐语言验证。
        let stored = UserDefaults.standard.stringArray(forKey: "AppleLanguages")
        let tags = (stored?.isEmpty == false ? stored : nil) ?? Locale.preferredLanguages
        return resolve(tags: tags)
    }

    /// 取第一套能匹配上的文案。独立成函数便于穷举验证。
    static func resolve(tags: [String]) -> Strings {
        for tag in tags {
            if let matched = match(tag) { return matched }
        }
        return .en
    }

    /// 按 BCP-47 拆标签：语言-文字-地区-变体。
    ///
    /// 中文用哪种字形只由「文字」子标签决定。地区不能当判据：
    /// 系统语言是简体中文、区域选台湾时，标签是 zh-Hans-TW，
    /// 早期版本看到 -TW 就返回繁体，这是错的。
    private static func match(_ tag: String) -> Strings? {
        let parts = tag.lowercased()
            .replacingOccurrences(of: "_", with: "-")
            .split(separator: "-")
            .map(String.init)

        guard let language = parts.first, !language.isEmpty else { return nil }

        switch language {
        case "zh": return chinese(parts)
        case "en": return .en
        case "ja": return .ja
        case "ko": return .ko
        case "fr": return .fr
        case "de": return .de
        case "es": return .es
        case "pt": return .pt
        case "ru": return .ru
        case "it": return .it
        case "nl": return .nl
        default: return nil
        }
    }

    private static func chinese(_ parts: [String]) -> Strings {
        let subtags = parts.dropFirst()

        // 4 个字母的子标签是文字：Hans / Hant。它优先于地区。
        if let script = subtags.first(where: { $0.count == 4 }) {
            return script == "hant" ? .zhHant : .zhHans
        }

        // 没有文字子标签时，用地区推断：台港澳习惯繁体，其余简体。
        if let region = subtags.first(where: { $0.count == 2 || $0.count == 3 }) {
            return ["tw", "hk", "mo"].contains(region) ? .zhHant : .zhHans
        }

        // 只有 "zh" 时按简体处理，这是使用人数最多的字形。
        return .zhHans
    }
}

// MARK: - 简体中文

extension Strings {
    static let zhHans = Strings(
        appName: "CleanTime",

        launcherSubtitle: "锁定所有键盘、触控板和鼠标的输入，避免误触。\n屏幕显示纯黑，方便检查灰尘与污渍。",
        launcherButton: "进入CleanTime",
        launcherHint: "退出：同时按住 ⌃ ⌥ ⌘ ⇧ Q 两秒",

        guideIntro: "把键盘、触控板、鼠标全部锁住，屏幕显示纯黑。",
        guideNeed: "这需要「辅助功能」权限，才能在系统层面接管输入。",
        guideSteps: """
        1.  点下面的按钮，打开「系统设置」
        2.  在「隐私与安全性 → 辅助功能」里打开「CleanTime」
        3.  成功授权后，会自动进入CleanTime
        """,
        guideHint: """
        已经授权，但程序还停在这里？
        点「重置权限并重试」，它会清除旧授权并重新启动。
        仍然不行请尝试手动处理：在列表里选中「CleanTime」，按「−」删掉，再按「+」添加这个文件：
        %@
        """,
        buttonOpenSettings: "打开系统设置",
        buttonReset: "重置权限并重试",
        buttonQuit: "退出",
        statusWaiting: "正在等待授权…",
        statusSettingsOpened: "已打开系统设置，等待你打开开关…",

        resetTitle: "清除授权记录并重启？",
        resetBody: """
        这会把「CleanTime」从辅助功能的授权列表里移除，然后重新启动程序，重新进行一次授权。

        这将清除之前的授权记录。
        """,
        resetConfirm: "清除并重启",
        resetCancel: "取消",

        overlayStatusActive: "继续按住即可退出",
        overlayHint: "同时按住 ⌃ ⌥ ⌘ ⇧ Q 两秒退出",

        failureTitle: "无法接管输入",
        failureBody: """
        事件拦截器创建失败。请确认「CleanTime」已经在
        「系统设置 → 隐私与安全性 → 辅助功能」中打开。
        """,

        menuAbout: "关于CleanTime",
        menuHide: "隐藏CleanTime",
        menuQuit: "退出CleanTime"
    )
}

// MARK: - 繁體中文
extension Strings {
    static let zhHant = Strings(
        appName: "CleanTime",

        launcherSubtitle: "鎖定所有鍵盤、觸控板和滑鼠的輸入，避免誤觸。\n螢幕顯示純黑，方便檢查灰塵與汙漬。",
        launcherButton: "進入CleanTime",
        launcherHint: "退出：同時按住 ⌃ ⌥ ⌘ ⇧ Q 兩秒",

        guideIntro: "把鍵盤、觸控板、滑鼠全部鎖住，螢幕顯示純黑。",
        guideNeed: "這需要「輔助使用」權限，才能在系統層面接管輸入。",
        guideSteps: """
        1.  點下面的按鈕，開啟「系統設定」
        2.  在「隱私權與安全性 → 輔助使用」裡開啟「CleanTime」
        3.  成功授權後，會自動進入CleanTime
        """,
        guideHint: """
        已經授權，但程式還停在這裡？
        點「重置權限並重試」，它會清除舊授權並重新啟動。
        仍然不行請嘗試手動處理：在列表裡選取「CleanTime」，按「−」刪除，再按「+」加入這個檔案：
        %@
        """,
        buttonOpenSettings: "開啟系統設定",
        buttonReset: "重置權限並重試",
        buttonQuit: "結束",
        statusWaiting: "正在等待授權…",
        statusSettingsOpened: "已開啟系統設定，等待你開啟開關…",

        resetTitle: "清除授權紀錄並重新啟動？",
        resetBody: """
        這會把「CleanTime」從輔助使用的授權列表裡移除，然後重新啟動程式，重新進行一次授權。

        這將清除之前的授權紀錄。
        """,
        resetConfirm: "清除並重新啟動",
        resetCancel: "取消",

        overlayStatusActive: "繼續按住即可退出",
        overlayHint: "同時按住 ⌃ ⌥ ⌘ ⇧ Q 兩秒退出",

        failureTitle: "無法接管輸入",
        failureBody: """
        事件攔截器建立失敗。請確認「CleanTime」已經在
        「系統設定 → 隱私權與安全性 → 輔助使用」中開啟。
        """,

        menuAbout: "關於CleanTime",
        menuHide: "隱藏CleanTime",
        menuQuit: "結束CleanTime"
    )
}

// MARK: - English
extension Strings {
    static let en = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Locks all keyboard, trackpad and mouse input to prevent accidental touches.\nThe screen turns black so dust and smudges are easy to spot.",
        launcherButton: "Start CleanTime",
        launcherHint: "To exit: hold ⌃ ⌥ ⌘ ⇧ Q together for two seconds",

        guideIntro: "Locks the keyboard, trackpad and mouse, and turns the screen black.",
        guideNeed: "This needs Accessibility permission so input can be intercepted at the system level.",
        guideSteps: """
        1.  Click the button below to open System Settings
        2.  Turn on CleanTime under Privacy & Security → Accessibility
        3.  CleanTime starts automatically once access is granted
        """,
        guideHint: """
        Already authorized but this window keeps waiting?
        Click "Reset permission and retry" — it clears the old grant and relaunches the app.
        Still stuck? Try it by hand: select CleanTime in the list, press "−" to remove it, then "+" to add this file:
        %@
        """,
        buttonOpenSettings: "Open System Settings",
        buttonReset: "Reset permission and retry",
        buttonQuit: "Quit",
        statusWaiting: "Waiting for permission…",
        statusSettingsOpened: "System Settings opened. Turn on the switch…",

        resetTitle: "Clear the permission record and relaunch?",
        resetBody: """
        This removes CleanTime from the Accessibility list, relaunches the app, and asks for permission again.

        This clears any previous grant.
        """,
        resetConfirm: "Clear and relaunch",
        resetCancel: "Cancel",

        overlayStatusActive: "Keep holding to exit",
        overlayHint: "Hold ⌃ ⌥ ⌘ ⇧ Q together for two seconds to exit",

        failureTitle: "Could not take over input",
        failureBody: """
        The event tap could not be created. Check that CleanTime is enabled in
        System Settings → Privacy & Security → Accessibility.
        """,

        menuAbout: "About CleanTime",
        menuHide: "Hide CleanTime",
        menuQuit: "Quit CleanTime"
    )
}

// MARK: - 日本語
extension Strings {
    static let ja = Strings(
        appName: "CleanTime",

        launcherSubtitle: "キーボード、トラックパッド、マウスの入力をすべてロックし、誤操作を防ぎます。\n画面を真っ黒にして、ホコリや汚れを確認しやすくします。",
        launcherButton: "CleanTime を開始",
        launcherHint: "終了：⌃ ⌥ ⌘ ⇧ Q を同時に 2 秒間押し続ける",

        guideIntro: "キーボード、トラックパッド、マウスをすべてロックし、画面を真っ黒にします。",
        guideNeed: "システムレベルで入力を横取りするには「アクセシビリティ」権限が必要です。",
        guideSteps: """
        1.  下のボタンを押して「システム設定」を開きます
        2.  「プライバシーとセキュリティ → アクセシビリティ」で「CleanTime」をオンにします
        3.  許可されると CleanTime が自動的に起動します
        """,
        guideHint: """
        すでに許可しているのに、この画面のままですか？
        「権限をリセットして再試行」を押してください。古い許可を消して再起動します。
        それでもだめなら手動で：リストで「CleanTime」を選び、「−」で削除してから「+」でこのファイルを追加してください：
        %@
        """,
        buttonOpenSettings: "システム設定を開く",
        buttonReset: "権限をリセットして再試行",
        buttonQuit: "終了",
        statusWaiting: "権限を待っています…",
        statusSettingsOpened: "システム設定を開きました。スイッチをオンにしてください…",

        resetTitle: "権限の記録を消して再起動しますか？",
        resetBody: """
        「CleanTime」をアクセシビリティのリストから削除し、アプリを再起動して、もう一度許可を求めます。

        以前の許可も削除されます。
        """,
        resetConfirm: "削除して再起動",
        resetCancel: "キャンセル",

        overlayStatusActive: "押し続けると終了します",
        overlayHint: "⌃ ⌥ ⌘ ⇧ Q を同時に 2 秒間押し続けて終了",

        failureTitle: "入力を横取りできません",
        failureBody: """
        イベントタップを作成できませんでした。「システム設定 → プライバシーとセキュリティ → アクセシビリティ」で
        「CleanTime」がオンになっているか確認してください。
        """,

        menuAbout: "CleanTime について",
        menuHide: "CleanTime を隠す",
        menuQuit: "CleanTime を終了"
    )
}

// MARK: - 한국어
extension Strings {
    static let ko = Strings(
        appName: "CleanTime",

        launcherSubtitle: "키보드, 트랙패드, 마우스 입력을 모두 잠가 실수로 누르는 것을 막습니다.\n화면을 검게 표시해 먼지와 얼룩을 확인하기 쉽게 합니다.",
        launcherButton: "CleanTime 시작",
        launcherHint: "종료: ⌃ ⌥ ⌘ ⇧ Q를 동시에 2초간 누르세요",

        guideIntro: "키보드, 트랙패드, 마우스를 모두 잠그고 화면을 검게 표시합니다.",
        guideNeed: "시스템 수준에서 입력을 가로채려면 '손쉬운 사용' 권한이 필요합니다.",
        guideSteps: """
        1.  아래 버튼을 눌러 '시스템 설정'을 엽니다
        2.  '개인정보 보호 및 보안 → 손쉬운 사용'에서 'CleanTime'을 켭니다
        3.  권한이 허용되면 CleanTime이 자동으로 시작됩니다
        """,
        guideHint: """
        이미 허용했는데 이 창이 그대로인가요?
        '권한 재설정 후 재시도'를 누르세요. 이전 권한을 지우고 다시 시작합니다.
        그래도 안 되면 직접: 목록에서 'CleanTime'을 선택하고 '−'로 삭제한 뒤 '+'로 이 파일을 다시 추가하세요:
        %@
        """,
        buttonOpenSettings: "시스템 설정 열기",
        buttonReset: "권한 재설정 후 재시도",
        buttonQuit: "종료",
        statusWaiting: "권한을 기다리는 중…",
        statusSettingsOpened: "시스템 설정을 열었습니다. 스위치를 켜 주세요…",

        resetTitle: "권한 기록을 지우고 다시 시작할까요?",
        resetBody: """
        'CleanTime'을 손쉬운 사용 목록에서 제거하고, 앱을 다시 시작해 권한을 다시 요청합니다.

        이전 권한 기록도 삭제됩니다.
        """,
        resetConfirm: "지우고 다시 시작",
        resetCancel: "취소",

        overlayStatusActive: "계속 누르면 종료됩니다",
        overlayHint: "⌃ ⌥ ⌘ ⇧ Q를 동시에 2초간 누르면 종료",

        failureTitle: "입력을 가로챌 수 없습니다",
        failureBody: """
        이벤트 탭을 만들지 못했습니다. '시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용'에서
        'CleanTime'이 켜져 있는지 확인하세요.
        """,

        menuAbout: "CleanTime 정보",
        menuHide: "CleanTime 가리기",
        menuQuit: "CleanTime 종료"
    )
}

// MARK: - Français
extension Strings {
    static let fr = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Verrouille toutes les entrées du clavier, du trackpad et de la souris pour éviter les touches accidentelles.\nL'écran devient noir pour repérer facilement la poussière et les traces.",
        launcherButton: "Lancer CleanTime",
        launcherHint: "Pour quitter : maintenir ⌃ ⌥ ⌘ ⇧ Q simultanément pendant deux secondes",

        guideIntro: "Verrouille le clavier, le trackpad et la souris, et affiche un écran noir.",
        guideNeed: "Cela nécessite l'autorisation « Accessibilité » pour intercepter les entrées au niveau système.",
        guideSteps: """
        1.  Cliquez sur le bouton ci-dessous pour ouvrir Réglages Système
        2.  Dans « Confidentialité et sécurité → Accessibilité », activez CleanTime
        3.  CleanTime démarre automatiquement une fois l'autorisation accordée
        """,
        guideHint: """
        Autorisation déjà accordée, mais cette fenêtre attend toujours ?
        Cliquez sur « Réinitialiser l'autorisation et réessayer » : cela efface l'ancienne autorisation et relance l'app.
        Toujours bloqué ? À la main : sélectionnez CleanTime dans la liste, cliquez sur « − » pour le retirer, puis sur « + » pour ajouter ce fichier :
        %@
        """,
        buttonOpenSettings: "Ouvrir Réglages Système",
        buttonReset: "Réinitialiser et réessayer",
        buttonQuit: "Quitter",
        statusWaiting: "En attente de l'autorisation…",
        statusSettingsOpened: "Réglages Système ouverts — activez l'interrupteur…",

        resetTitle: "Effacer l'autorisation et relancer ?",
        resetBody: """
        Cela retire CleanTime de la liste Accessibilité, relance l'application et redemande l'autorisation.

        L'autorisation précédente sera également effacée.
        """,
        resetConfirm: "Effacer et relancer",
        resetCancel: "Annuler",

        overlayStatusActive: "Continuez à maintenir pour quitter",
        overlayHint: "Maintenir ⌃ ⌥ ⌘ ⇧ Q simultanément pendant deux secondes pour quitter",

        failureTitle: "Prise de contrôle impossible",
        failureBody: """
        L'interception des événements a échoué. Vérifiez que CleanTime est activé dans
        Réglages Système → Confidentialité et sécurité → Accessibilité.
        """,

        menuAbout: "À propos de CleanTime",
        menuHide: "Masquer CleanTime",
        menuQuit: "Quitter CleanTime"
    )
}

// MARK: - Deutsch
extension Strings {
    static let de = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Sperrt alle Eingaben von Tastatur, Trackpad und Maus, damit nichts versehentlich ausgelöst wird.\nDer Bildschirm wird schwarz, sodass Staub und Flecken leicht zu sehen sind.",
        launcherButton: "CleanTime starten",
        launcherHint: "Beenden: ⌃ ⌥ ⌘ ⇧ Q gleichzeitig zwei Sekunden halten",

        guideIntro: "Sperrt Tastatur, Trackpad und Maus und zeigt einen schwarzen Bildschirm.",
        guideNeed: "Dafür wird die Berechtigung „Bedienungshilfen“ benötigt, um Eingaben auf Systemebene abzufangen.",
        guideSteps: """
        1.  Klicken Sie unten, um die Systemeinstellungen zu öffnen
        2.  Unter „Datenschutz & Sicherheit → Bedienungshilfen“ CleanTime einschalten
        3.  CleanTime startet automatisch, sobald die Berechtigung erteilt ist
        """,
        guideHint: """
        Bereits erlaubt, aber dieses Fenster wartet weiter?
        Klicken Sie auf „Berechtigung zurücksetzen und erneut versuchen“ — damit wird die alte Berechtigung gelöscht und die App neu gestartet.
        Immer noch blockiert? Von Hand: CleanTime in der Liste auswählen, mit „−“ entfernen und mit „+“ diese Datei hinzufügen:
        %@
        """,
        buttonOpenSettings: "Systemeinstellungen öffnen",
        buttonReset: "Zurücksetzen und erneut versuchen",
        buttonQuit: "Beenden",
        statusWaiting: "Warte auf Berechtigung…",
        statusSettingsOpened: "Systemeinstellungen geöffnet — Schalter einschalten…",

        resetTitle: "Berechtigung löschen und neu starten?",
        resetBody: """
        CleanTime wird aus der Liste der Bedienungshilfen entfernt, die App neu gestartet und die Berechtigung erneut angefordert.

        Die bisherige Berechtigung wird dabei gelöscht.
        """,
        resetConfirm: "Löschen und neu starten",
        resetCancel: "Abbrechen",

        overlayStatusActive: "Weiter halten zum Beenden",
        overlayHint: "⌃ ⌥ ⌘ ⇧ Q gleichzeitig zwei Sekunden halten zum Beenden",

        failureTitle: "Eingabeübernahme fehlgeschlagen",
        failureBody: """
        Der Event-Tap konnte nicht erstellt werden. Prüfen Sie, ob CleanTime unter
        Systemeinstellungen → Datenschutz & Sicherheit → Bedienungshilfen aktiviert ist.
        """,

        menuAbout: "Über CleanTime",
        menuHide: "CleanTime ausblenden",
        menuQuit: "CleanTime beenden"
    )
}

// MARK: - Español
extension Strings {
    static let es = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Bloquea toda la entrada del teclado, el trackpad y el ratón para evitar pulsaciones accidentales.\nLa pantalla se pone negra para ver mejor el polvo y las manchas.",
        launcherButton: "Iniciar CleanTime",
        launcherHint: "Para salir: mantén ⌃ ⌥ ⌘ ⇧ Q a la vez durante dos segundos",

        guideIntro: "Bloquea el teclado, el trackpad y el ratón, y muestra la pantalla en negro.",
        guideNeed: "Esto requiere el permiso «Accesibilidad» para interceptar la entrada a nivel del sistema.",
        guideSteps: """
        1.  Pulsa el botón de abajo para abrir Ajustes del Sistema
        2.  En «Privacidad y seguridad → Accesibilidad», activa CleanTime
        3.  CleanTime se inicia automáticamente cuando concedes el permiso
        """,
        guideHint: """
        ¿Ya lo has autorizado pero esta ventana sigue esperando?
        Pulsa «Restablecer permiso y reintentar»: borra el permiso anterior y reinicia la app.
        ¿Sigue igual? A mano: selecciona CleanTime en la lista, pulsa «−» para quitarlo y «+» para añadir este archivo:
        %@
        """,
        buttonOpenSettings: "Abrir Ajustes del Sistema",
        buttonReset: "Restablecer y reintentar",
        buttonQuit: "Salir",
        statusWaiting: "Esperando el permiso…",
        statusSettingsOpened: "Ajustes del Sistema abiertos: activa el interruptor…",

        resetTitle: "¿Borrar el permiso y reiniciar?",
        resetBody: """
        Esto quita CleanTime de la lista de Accesibilidad, reinicia la app y vuelve a pedir el permiso.

        También se borrará el permiso anterior.
        """,
        resetConfirm: "Borrar y reiniciar",
        resetCancel: "Cancelar",

        overlayStatusActive: "Sigue manteniendo para salir",
        overlayHint: "Mantén ⌃ ⌥ ⌘ ⇧ Q a la vez durante dos segundos para salir",

        failureTitle: "No se pudo tomar el control",
        failureBody: """
        No se pudo crear el interceptor de eventos. Comprueba que CleanTime esté activado en
        Ajustes del Sistema → Privacidad y seguridad → Accesibilidad.
        """,

        menuAbout: "Acerca de CleanTime",
        menuHide: "Ocultar CleanTime",
        menuQuit: "Salir de CleanTime"
    )
}

// MARK: - Português
extension Strings {
    static let pt = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Bloqueia toda a entrada do teclado, do trackpad e do mouse para evitar toques acidentais.\nA tela fica preta para facilitar a visualização de poeira e manchas.",
        launcherButton: "Iniciar CleanTime",
        launcherHint: "Para sair: mantenha ⌃ ⌥ ⌘ ⇧ Q pressionadas ao mesmo tempo por dois segundos",

        guideIntro: "Bloqueia o teclado, o trackpad e o mouse e deixa a tela preta.",
        guideNeed: "Isso requer a permissão «Acessibilidade» para interceptar a entrada no nível do sistema.",
        guideSteps: """
        1.  Clique no botão abaixo para abrir os Ajustes do Sistema
        2.  Em «Privacidade e Segurança → Acessibilidade», ative o CleanTime
        3.  O CleanTime inicia automaticamente quando a permissão é concedida
        """,
        guideHint: """
        Já autorizou, mas esta janela continua esperando?
        Clique em «Redefinir permissão e tentar novamente»: apaga a autorização antiga e reinicia o app.
        Ainda travado? Manualmente: selecione CleanTime na lista, pressione «−» para remover e «+» para adicionar este arquivo:
        %@
        """,
        buttonOpenSettings: "Abrir Ajustes do Sistema",
        buttonReset: "Redefinir e tentar novamente",
        buttonQuit: "Sair",
        statusWaiting: "Aguardando permissão…",
        statusSettingsOpened: "Ajustes do Sistema abertos — ative a chave…",

        resetTitle: "Apagar a permissão e reiniciar?",
        resetBody: """
        Isso remove o CleanTime da lista de Acessibilidade, reinicia o app e pede a permissão de novo.

        A autorização anterior também será apagada.
        """,
        resetConfirm: "Apagar e reiniciar",
        resetCancel: "Cancelar",

        overlayStatusActive: "Continue mantendo para sair",
        overlayHint: "Mantenha ⌃ ⌥ ⌘ ⇧ Q pressionadas ao mesmo tempo por dois segundos para sair",

        failureTitle: "Falha ao assumir o controle",
        failureBody: """
        Não foi possível criar o interceptor de eventos. Verifique se o CleanTime está ativado em
        Ajustes do Sistema → Privacidade e Segurança → Acessibilidade.
        """,

        menuAbout: "Sobre CleanTime",
        menuHide: "Ocultar CleanTime",
        menuQuit: "Sair do CleanTime"
    )
}

// MARK: - Русский
extension Strings {
    static let ru = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Блокирует весь ввод с клавиатуры, трекпада и мыши, чтобы избежать случайных нажатий.\nЭкран становится чёрным, чтобы было легче заметить пыль и пятна.",
        launcherButton: "Запустить CleanTime",
        launcherHint: "Выход: удерживайте ⌃ ⌥ ⌘ ⇧ Q одновременно две секунды",

        guideIntro: "Блокирует клавиатуру, трекпад и мышь, а экран делает чёрным.",
        guideNeed: "Для перехвата ввода на уровне системы нужно разрешение «Универсальный доступ».",
        guideSteps: """
        1.  Нажмите кнопку ниже, чтобы открыть «Системные настройки»
        2.  В разделе «Конфиденциальность и безопасность → Универсальный доступ» включите CleanTime
        3.  После выдачи разрешения CleanTime запустится автоматически
        """,
        guideHint: """
        Разрешение уже выдано, но окно всё ещё ждёт?
        Нажмите «Сбросить разрешение и повторить» — старая запись будет удалена, а приложение перезапустится.
        Не помогло? Вручную: выберите CleanTime в списке, нажмите «−», чтобы удалить, затем «+», чтобы добавить этот файл:
        %@
        """,
        buttonOpenSettings: "Открыть Системные настройки",
        buttonReset: "Сбросить и повторить",
        buttonQuit: "Выйти",
        statusWaiting: "Ожидание разрешения…",
        statusSettingsOpened: "Системные настройки открыты — включите переключатель…",

        resetTitle: "Удалить разрешение и перезапустить?",
        resetBody: """
        CleanTime будет удалён из списка «Универсальный доступ», приложение перезапустится и снова запросит разрешение.

        Текущее разрешение также будет удалено.
        """,
        resetConfirm: "Удалить и перезапустить",
        resetCancel: "Отмена",

        overlayStatusActive: "Продолжайте удерживать для выхода",
        overlayHint: "Удерживайте ⌃ ⌥ ⌘ ⇧ Q одновременно две секунды для выхода",

        failureTitle: "Не удалось перехватить ввод",
        failureBody: """
        Не удалось создать перехватчик событий. Проверьте, что CleanTime включён в
        «Системные настройки → Конфиденциальность и безопасность → Универсальный доступ».
        """,

        menuAbout: "О программе CleanTime",
        menuHide: "Скрыть CleanTime",
        menuQuit: "Завершить CleanTime"
    )
}

// MARK: - Italiano
extension Strings {
    static let it = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Blocca tutti gli input di tastiera, trackpad e mouse per evitare tocchi accidentali.\nLo schermo diventa nero per individuare facilmente polvere e macchie.",
        launcherButton: "Avvia CleanTime",
        launcherHint: "Per uscire: tieni premuti ⌃ ⌥ ⌘ ⇧ Q insieme per due secondi",

        guideIntro: "Blocca tastiera, trackpad e mouse e rende lo schermo nero.",
        guideNeed: "Serve l'autorizzazione «Accessibilità» per intercettare l'input a livello di sistema.",
        guideSteps: """
        1.  Fai clic sul pulsante qui sotto per aprire Impostazioni di Sistema
        2.  In «Privacy e sicurezza → Accessibilità», attiva CleanTime
        3.  CleanTime si avvia automaticamente quando l'autorizzazione viene concessa
        """,
        guideHint: """
        Autorizzazione già concessa ma questa finestra aspetta ancora?
        Premi «Reimposta autorizzazione e riprova»: cancella la vecchia autorizzazione e riavvia l'app.
        Ancora bloccato? A mano: seleziona CleanTime nell'elenco, premi «−» per rimuoverlo e «+» per aggiungere questo file:
        %@
        """,
        buttonOpenSettings: "Apri Impostazioni di Sistema",
        buttonReset: "Reimposta e riprova",
        buttonQuit: "Esci",
        statusWaiting: "In attesa dell'autorizzazione…",
        statusSettingsOpened: "Impostazioni di Sistema aperte — attiva l'interruttore…",

        resetTitle: "Cancellare l'autorizzazione e riavviare?",
        resetBody: """
        CleanTime verrà rimosso dall'elenco Accessibilità, l'app si riavvierà e richiederà di nuovo l'autorizzazione.

        Anche l'autorizzazione precedente verrà cancellata.
        """,
        resetConfirm: "Cancella e riavvia",
        resetCancel: "Annulla",

        overlayStatusActive: "Continua a tenere premuto per uscire",
        overlayHint: "Tieni premuti ⌃ ⌥ ⌘ ⇧ Q insieme per due secondi per uscire",

        failureTitle: "Impossibile assumere il controllo",
        failureBody: """
        Non è stato possibile creare l'intercettore di eventi. Verifica che CleanTime sia attivo in
        Impostazioni di Sistema → Privacy e sicurezza → Accessibilità.
        """,

        menuAbout: "Informazioni su CleanTime",
        menuHide: "Nascondi CleanTime",
        menuQuit: "Esci da CleanTime"
    )
}

// MARK: - Nederlands
extension Strings {
    static let nl = Strings(
        appName: "CleanTime",

        launcherSubtitle: "Vergrendelt alle invoer van toetsenbord, trackpad en muis om per ongeluk aanraken te voorkomen.\nHet scherm wordt zwart zodat stof en vlekken goed te zien zijn.",
        launcherButton: "CleanTime starten",
        launcherHint: "Stoppen: houd ⌃ ⌥ ⌘ ⇧ Q tegelijk twee seconden ingedrukt",

        guideIntro: "Vergrendelt toetsenbord, trackpad en muis en maakt het scherm zwart.",
        guideNeed: "Hiervoor is de machtiging 'Toegankelijkheid' nodig om invoer op systeemniveau te onderscheppen.",
        guideSteps: """
        1.  Klik hieronder om Systeeminstellingen te openen
        2.  Zet onder 'Privacy en beveiliging → Toegankelijkheid' CleanTime aan
        3.  CleanTime start automatisch zodra de machtiging is gegeven
        """,
        guideHint: """
        Al gemachtigd, maar dit venster blijft wachten?
        Klik op 'Machtiging herstellen en opnieuw proberen': de oude machtiging wordt gewist en de app wordt herstart.
        Nog steeds vast? Handmatig: selecteer CleanTime in de lijst, druk op '−' om te verwijderen en op '+' om dit bestand toe te voegen:
        %@
        """,
        buttonOpenSettings: "Systeeminstellingen openen",
        buttonReset: "Herstellen en opnieuw proberen",
        buttonQuit: "Stop",
        statusWaiting: "Wachten op machtiging…",
        statusSettingsOpened: "Systeeminstellingen geopend — zet de schakelaar aan…",

        resetTitle: "Machtiging wissen en opnieuw starten?",
        resetBody: """
        CleanTime wordt uit de lijst Toegankelijkheid verwijderd, de app start opnieuw en vraagt de machtiging opnieuw aan.

        De eerdere machtiging wordt ook gewist.
        """,
        resetConfirm: "Wissen en herstarten",
        resetCancel: "Annuleer",

        overlayStatusActive: "Blijf ingedrukt houden om te stoppen",
        overlayHint: "Houd ⌃ ⌥ ⌘ ⇧ Q tegelijk twee seconden ingedrukt om te stoppen",

        failureTitle: "Kan invoer niet overnemen",
        failureBody: """
        De event-tap kon niet worden gemaakt. Controleer of CleanTime aan staat onder
        Systeeminstellingen → Privacy en beveiliging → Toegankelijkheid.
        """,

        menuAbout: "Over CleanTime",
        menuHide: "CleanTime verbergen",
        menuQuit: "CleanTime stoppen"
    )
}

