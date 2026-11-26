import Foundation

let root = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let templates = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
for kind in FileKind.allCases {
    let first = try kind.create(in: root, templates: templates)
    let second = try kind.create(in: root, templates: templates)
    precondition(first != second)
    let firstData = try Data(contentsOf: first)
    let secondData = try Data(contentsOf: second)
    precondition(firstData == secondData)
    if kind == .text {
        precondition(firstData.isEmpty)
    } else {
        precondition(firstData.starts(with: [0x50, 0x4b, 0x03, 0x04]))
    }
    print(second.lastPathComponent)
}
