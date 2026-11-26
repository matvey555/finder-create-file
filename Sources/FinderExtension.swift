import AppKit
import FinderSync
import OSLog

@objc(FinderCreateFileExtension)
final class FinderCreateFileExtension: FIFinderSync {
    private let logger = Logger(subsystem: "local.codex.finder-create-file", category: "Finder")

    override init() {
        super.init()
        let homeFolder = URL(fileURLWithPath: String(cString: getpwuid(getuid()).pointee.pw_dir), isDirectory: true)
        FIFinderSyncController.default().directoryURLs = [
            URL(fileURLWithPath: "/", isDirectory: true),
            URL(fileURLWithPath: "/System/Volumes/Data", isDirectory: true),
            homeFolder,
            homeFolder.appendingPathComponent("Desktop", isDirectory: true)
        ]
        logger.info("Finder extension initialized")
    }

    override func menu(for menuKind: FIMenuKind) -> NSMenu? {
        let controller = FIFinderSyncController.default()
        guard let target = controller.targetedURL(), target.isFileURL else { return nil }
        if menuKind != .contextualMenuForContainer {
            guard menuKind == .contextualMenuForItems || menuKind == .contextualMenuForSidebar,
                  (controller.selectedItemURLs()?.count ?? 0) <= 1,
                  let values = try? target.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey]),
                  values.isDirectory == true, values.isPackage != true else { return nil }
        }

        let menu = NSMenu()
        let parent = NSMenuItem()
        parent.title = "Создать файл"
        let submenu = NSMenu()
        for kind in FileKind.allCases {
            let item = NSMenuItem(title: kind.title, action: #selector(createFile(_:)), keyEquivalent: "")
            item.target = self
            item.tag = kind.rawValue
            submenu.addItem(item)
        }
        parent.submenu = submenu
        menu.addItem(parent)
        return menu
    }

    @objc private func createFile(_ sender: NSMenuItem) {
        logger.info("Create file action received")
        do {
            guard let kind = FileKind(rawValue: sender.tag),
                  let folder = FIFinderSyncController.default().targetedURL(),
                  folder.isFileURL,
                  let templates = Bundle(for: Self.self).resourceURL else {
                throw CocoaError(.fileWriteInvalidFileName, userInfo: [
                    NSLocalizedDescriptionKey: "Finder не передал папку или тип файла."
                ])
            }
            _ = try kind.create(in: folder, templates: templates)
            logger.info("File created: \(kind.fileExtension, privacy: .public)")
        } catch {
            logger.error("File creation failed: \(error.localizedDescription, privacy: .public)")
            let alert = NSAlert(error: error)
            alert.messageText = "Не удалось создать файл"
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }
}
