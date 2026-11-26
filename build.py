import plistlib
import subprocess
import tempfile
from pathlib import Path

from docx import Document
from openpyxl import Workbook
from pptx import Presentation

ROOT = Path(__file__).resolve().parent
VERSION = "1.2"


def run(*args):
    subprocess.run(args, cwd=ROOT, check=True)


def bundle(path, executable, identifier, kind, **settings):
    contents = path / "Contents"
    (contents / "MacOS").mkdir(parents=True, exist_ok=True)
    plist = dict(
        CFBundleExecutable=executable,
        CFBundleIdentifier=identifier,
        CFBundleName="Создать файл",
        CFBundleDisplayName="Создать файл",
        CFBundleVersion="3",
        CFBundleShortVersionString=VERSION,
        CFBundlePackageType=kind,
        CFBundleDevelopmentRegion="ru",
        LSMinimumSystemVersion="14.0",
        NSDesktopFolderUsageDescription="Чтобы создавать выбранные файлы на рабочем столе.",
        NSDocumentsFolderUsageDescription="Чтобы создавать выбранные файлы в папке «Документы».",
        NSDownloadsFolderUsageDescription="Чтобы создавать выбранные файлы в папке «Загрузки».",
        **settings,
    )
    (contents / "Info.plist").write_bytes(plistlib.dumps(plist))
    return contents / "MacOS" / executable


def compile_universal(output, scratch, *sources_and_flags):
    slices = []
    for arch in ("arm64", "x86_64"):
        binary = scratch / f"{output.name}-{arch}"
        run("xcrun", "swiftc", "-target", f"{arch}-apple-macosx14.0", "-O",
            *sources_and_flags, "-o", binary)
        slices.append(binary)
    run("xcrun", "lipo", "-create", *slices, "-output", output)


def build(scratch):
    stage = scratch / "image"
    app = stage / "Создать файл.app"
    extension = app / "Contents/PlugIns/FinderCreateFile.appex"
    resources = extension / "Contents/Resources"
    app_binary = bundle(app, "FinderCreateFile", "local.codex.finder-create-file",
                        "APPL", LSUIElement=True)
    extension_binary = bundle(
        extension, "FinderCreateFileExtension", "local.codex.finder-create-file.extension",
        "XPC!", NSExtension={
            "NSExtensionPointIdentifier": "com.apple.FinderSync",
            "NSExtensionPrincipalClass": "FinderCreateFileExtension",
        },
    )

    resources.mkdir(parents=True)
    Document().save(resources / "Blank.docx")
    Workbook().save(resources / "Blank.xlsx")
    presentation = Presentation()
    presentation.slides.add_slide(presentation.slide_layouts[6])
    presentation.save(resources / "Blank.pptx")

    compile_universal(app_binary, scratch, "Sources/main.swift")
    compile_universal(extension_binary, scratch, "-parse-as-library",
                      "-Xlinker", "-e", "-Xlinker", "_NSExtensionMain",
                      "Sources/FileCreator.swift", "Sources/FinderExtension.swift")
    run("codesign", "--force", "--sign", "-", "--entitlements", "FinderExtension.entitlements", extension)
    run("codesign", "--force", "--sign", "-", app)
    run("codesign", "--verify", "--deep", "--strict", "--all-architectures", app)

    test_binary = scratch / "test-file-creation"
    run("xcrun", "swiftc", "Sources/FileCreator.swift", "Tests/main.swift", "-o", test_binary)
    run(test_binary, scratch / "test-files", resources)

    (stage / "Applications").symlink_to("/Applications")
    (ROOT / "build").mkdir(exist_ok=True)
    image = ROOT / "build" / f"FinderCreateFile-{VERSION}.dmg"
    run("hdiutil", "create", "-volname", "Создать файл для Finder",
        "-srcfolder", stage, "-format", "UDZO", "-ov", image)
    run("hdiutil", "verify", image)


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="finder-create-file-") as directory:
        build(Path(directory))
