import AppKit
import FinderSync

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
app.activate(ignoringOtherApps: true)

let alert = NSAlert()
alert.messageText = "Создать файл в Finder"
if FIFinderSyncController.isExtensionEnabled {
    alert.informativeText = "Щёлкните правой кнопкой по свободному месту в папке или на рабочем столе и выберите «Создать файл»."
    alert.addButton(withTitle: "Готово")
} else {
    alert.informativeText = "Включите «Создать файл» в расширениях Finder, чтобы добавить меню на рабочий стол и в папки."
    alert.addButton(withTitle: "Открыть настройки")
    alert.addButton(withTitle: "Закрыть")
    if alert.runModal() == .alertFirstButtonReturn {
        FIFinderSyncController.showExtensionManagementInterface()
    }
    exit(0)
}
alert.runModal()
