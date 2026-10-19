import Testing
import Foundation
import CoreGraphics
import ImageIO
@testable import XCAFillLibrary

@Suite("XCAFill Tests")
struct XCAFillTests {
    @Test func example() {
        // Basic test to verify it builds and runs
        #expect(true)
    }

    @Test func testConvertImage() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let sourceURL = tempDir.appendingPathComponent("source.png")
        let destURL = tempDir.appendingPathComponent("dest.png")

        // Create a simple test PNG image
        let width = 100
        let height = 100
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let cgImage = context.makeImage(),
            let destination = CGImageDestinationCreateWithURL(sourceURL as CFURL, "public.png" as CFString, 1, nil)
        else {
            #expect(Bool(false), "Failed to create source image")
            return
        }
        CGImageDestinationAddImage(destination, cgImage, nil)
        CGImageDestinationFinalize(destination)

        #expect(FileManager.default.fileExists(atPath: sourceURL.path))

        try ImageConverter.convertImage(
            at: sourceURL,
            to: destURL,
            fileType: .png,
            width: 50,
            height: 50,
            scale: 2.0,
            paddingRatio: 0.0,
            cornerRatio: 0.0
        )

        #expect(FileManager.default.fileExists(atPath: destURL.path))
    }

    @Test func fillReturnsTheNumberOfImagesWritten() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
        try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let sourceURL = tempDir.appendingPathComponent("source.png")
        guard let context = CGContext(
            data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
            let cgImage = context.makeImage(),
            let destination = CGImageDestinationCreateWithURL(sourceURL as CFURL, "public.png" as CFString, 1, nil)
        else {
            Issue.record("Failed to create source image")
            return
        }
        CGImageDestinationAddImage(destination, cgImage, nil)
        #expect(CGImageDestinationFinalize(destination))

        let contents = """
        {"images":[{"idiom":"mac","scale":"1x","size":"16x16"},{"idiom":"mac","scale":"2x","size":"16x16"}],"info":{"author":"xcode","version":1}}
        """
        try Data(contents.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))

        let written = try XCAssetFill.fill(assetsFolderURL: iconSet, sourceIconURL: sourceURL)

        #expect(written == 2)
        let pngs = try FileManager.default.contentsOfDirectory(atPath: iconSet.path).filter { $0.hasSuffix(".png") }
        #expect(pngs.count == 2)
    }

    @Test func unreadableSourceIsReportedAsASourceProblem() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        let sourceURL = tempDir.appendingPathComponent("icon.png")
        try Data("not an image".utf8).write(to: sourceURL)

        #expect(throws: ImageConverterError.sourceNotAnImage) {
            try ImageConverter.convertImage(
                at: sourceURL, to: tempDir.appendingPathComponent("out.png"), fileType: .png,
                width: 16, height: 16, scale: 1, paddingRatio: 0, cornerRatio: 0
            )
        }
        #expect(ImageConverterError.sourceNotAnImage.isSourceProblem)
        #expect(!ImageConverterError.imageDestinationError.isSourceProblem)
    }

    @Test func fillReturnsZeroWhenContentsListsNoImages() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
        try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }
        try Data(#"{"images":[],"info":{"author":"xcode","version":1}}"#.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))

        let written = try XCAssetFill.fill(assetsFolderURL: iconSet, sourceIconURL: tempDir.appendingPathComponent("missing.png"))

        #expect(written == 0)
    }
}
