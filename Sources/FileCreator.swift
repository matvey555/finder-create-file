import Foundation

enum FileKind: Int, CaseIterable {
    case text, word, excel, powerPoint

    var title: String {
        switch self {
        case .text: return "Текстовый файл (.txt)"
        case .word: return "Документ Word (.docx)"
        case .excel: return "Книга Excel (.xlsx)"
        case .powerPoint: return "Презентация PowerPoint (.pptx)"
        }
    }

    var fileExtension: String {
        switch self {
        case .text: return "txt"
        case .word: return "docx"
        case .excel: return "xlsx"
        case .powerPoint: return "pptx"
        }
    }

    var baseName: String {
        switch self {
        case .text: return "Новый текстовый файл"
        case .word: return "Новый документ Word"
        case .excel: return "Новая книга Excel"
        case .powerPoint: return "Новая презентация PowerPoint"
        }
    }

    func create(in folder: URL, templates: URL) throws -> URL {
        let data = self == .text ? Data() : try Data(
            contentsOf: templates.appendingPathComponent("Blank").appendingPathExtension(fileExtension)
        )

        for index in 1... {
            let name = index == 1 ? baseName : "\(baseName) \(index)"
            let destination = folder.appendingPathComponent(name).appendingPathExtension(fileExtension)
            do {
                try data.write(to: destination, options: .withoutOverwriting)
                return destination
            } catch let error as NSError where
                error.domain == NSCocoaErrorDomain && error.code == NSFileWriteFileExistsError {
                continue
            }
        }
        throw CocoaError(.fileWriteUnknown)
    }
}
