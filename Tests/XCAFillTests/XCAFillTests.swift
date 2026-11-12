import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import XCAFillLibrary

@Suite("XCAssetFill Orchestration Tests")
struct XCAFillTests {
  @Test func fillReturnsTheNumberOfImagesWrittenForMacCatalog() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
    try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 64, height: 64)

    let contents = """
    {"images":[{"idiom":"mac","scale":"1x","size":"16x16"},{"idiom":"mac","scale":"2x","size":"16x16"}],"info":{"author":"xcode","version":1}}
    """
    try Data(contents.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))

    let written = try XCAssetFill.fill(assetsFolderURL: iconSet, sourceIconURL: sourceURL)

    #expect(written == 2)
    let pngs = try FileManager.default.contentsOfDirectory(atPath: iconSet.path).filter { $0.hasSuffix(".png") }
    #expect(pngs.count == 2)

    // Verify Contents.json was updated with filenames
    let updatedData = try Data(contentsOf: iconSet.appendingPathComponent("Contents.json"))
    let updatedContents = try JSONDecoder().decode(Contents.self, from: updatedData)
    #expect(updatedContents.images[0].filename == "mac_16x16_1x.png")
    #expect(updatedContents.images[1].filename == "mac_16x16_2x.png")
  }

  @Test func fillGeneratesImagesFromPDFMaster() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
    try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let pdfSourceURL = tempDir.appendingPathComponent("source.pdf")
    try TestImageHelper.createTestPDF(at: pdfSourceURL, width: 512, height: 512)

    let contents = """
    {
      "images": [
        {"idiom": "iphone", "scale": "2x", "size": "20x20"},
        {"idiom": "iphone", "scale": "3x", "size": "20x20"},
        {"idiom": "watch", "platform": "watchos", "scale": "2x", "size": "24x24"},
        {"idiom": "universal", "platform": "ios", "size": "1024x1024"}
      ],
      "info": {"author": "xcode", "version": 1}
    }
    """
    try Data(contents.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))

    let written = try XCAssetFill.fill(assetsFolderURL: iconSet, sourceIconURL: pdfSourceURL)
    #expect(written == 4)

    // Verify 4 PNGs generated with proper dimensions
    let updatedData = try Data(contentsOf: iconSet.appendingPathComponent("Contents.json"))
    let updatedContents = try JSONDecoder().decode(Contents.self, from: updatedData)

    for image in updatedContents.images {
      let filename = try #require(image.filename)
      let fileURL = iconSet.appendingPathComponent(filename)
      #expect(FileManager.default.fileExists(atPath: fileURL.path))

      let dims = try #require(TestImageHelper.imagePixelDimensions(at: fileURL))
      let expectedW = Int(image.widthValue! * (image.scaleValue ?? 1.0))
      let expectedH = Int(image.heightValue! * (image.scaleValue ?? 1.0))
      #expect(dims.width == expectedW)
      #expect(dims.height == expectedH)
    }
  }

  @Test func unreadableSourceIsReportedAsASourceProblem() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }
    let sourceURL = tempDir.appendingPathComponent("icon.png")
    try Data("not an image".utf8).write(to: sourceURL)

    #expect(throws: ImageConverterError.sourceNotAnImage) {
      try ImageConverter.convertImage(
        at: sourceURL,
        to: tempDir.appendingPathComponent("out.png"),
        fileType: .png,
        width: 16,
        height: 16,
        scale: 1,
        paddingRatio: 0,
        cornerRatio: 0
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
    try Data(#"{"images":[],"info":{"author":"xcode","version":1}}"#.utf8)
      .write(to: iconSet.appendingPathComponent("Contents.json"))

    let written = try XCAssetFill.fill(
      assetsFolderURL: iconSet,
      sourceIconURL: tempDir.appendingPathComponent("missing.png")
    )

    #expect(written == 0)
  }

  @Test func fillPrunesDisallowedIdiomsDeletesOrphanPNGsAndPreservesXcode16Appearances() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
    try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let pdfSourceURL = tempDir.appendingPathComponent("source.pdf")
    try TestImageHelper.createTestPDF(at: pdfSourceURL, width: 512, height: 512)

    // Pre-populate stale macOS PNGs on disk
    try Data("stale".utf8).write(to: iconSet.appendingPathComponent("mac_16x16_1x.png"))
    try Data("stale".utf8).write(to: iconSet.appendingPathComponent("mac_512x512_2x.png"))

    let contents = """
    {
      "images" : [
        {
          "filename" : "mac_512x512_2x.png",
          "idiom" : "universal",
          "platform" : "ios",
          "size" : "1024x1024"
        },
        {
          "appearances" : [
            {
              "appearance" : "luminosity",
              "value" : "dark"
            }
          ],
          "idiom" : "universal",
          "platform" : "ios",
          "size" : "1024x1024"
        },
        {
          "appearances" : [
            {
              "appearance" : "luminosity",
              "value" : "tinted"
            }
          ],
          "idiom" : "universal",
          "platform" : "ios",
          "size" : "1024x1024"
        },
        {
          "filename" : "mac_16x16_1x.png",
          "idiom" : "mac",
          "scale" : "1x",
          "size" : "16x16"
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """
    try Data(contents.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))

    let written = try XCAssetFill.fill(
      assetsFolderURL: iconSet,
      sourceIconURL: pdfSourceURL,
      allowedIdioms: [.iPhone, .iPad, .iOSMarketing, .universal]
    )

    #expect(written == 1)

    let updatedData = try Data(contentsOf: iconSet.appendingPathComponent("Contents.json"))
    let updatedContents = try JSONDecoder().decode(Contents.self, from: updatedData)
    #expect(updatedContents.images.count == 3)
    #expect(updatedContents.images[0].idiom == "universal")
    #expect(updatedContents.images[0].filename == "universal_1024x1024_ios.png")
    #expect(updatedContents.images[1].appearances == [ImageAppearance(appearance: "luminosity", value: "dark")])
    #expect(updatedContents.images[1].filename == nil)
    #expect(updatedContents.images[2].appearances == [ImageAppearance(appearance: "luminosity", value: "tinted")])
    #expect(updatedContents.images[2].filename == nil)

    let pngs = try FileManager.default.contentsOfDirectory(atPath: iconSet.path).filter { $0.hasSuffix(".png") }
    #expect(pngs == ["universal_1024x1024_ios.png"])
  }

  @Test func fillPrunesUnknownIdiomsAndHandlesEmptyAppearancesArray() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let iconSet = tempDir.appendingPathComponent("AppIcon.appiconset")
    try FileManager.default.createDirectory(at: iconSet, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 64, height: 64)

    let contents = """
    {
      "images" : [
        {
          "appearances" : [],
          "idiom" : "universal",
          "platform" : "ios",
          "size" : "64x64"
        },
        {
          "filename" : "car_60x60.png",
          "idiom" : "car",
          "scale" : "2x",
          "size" : "60x60"
        }
      ],
      "info" : {"author" : "xcode", "version" : 1}
    }
    """
    try Data(contents.utf8).write(to: iconSet.appendingPathComponent("Contents.json"))
    try Data("stale".utf8).write(to: iconSet.appendingPathComponent("car_60x60.png"))

    let written = try XCAssetFill.fill(
      assetsFolderURL: iconSet,
      sourceIconURL: sourceURL,
      allowedIdioms: [.universal]
    )

    #expect(written == 1)
    let updatedData = try Data(contentsOf: iconSet.appendingPathComponent("Contents.json"))
    let updatedContents = try JSONDecoder().decode(Contents.self, from: updatedData)
    #expect(updatedContents.images.count == 1)
    #expect(updatedContents.images[0].filename == "universal_64x64_ios.png")
    #expect(!FileManager.default.fileExists(atPath: iconSet.appendingPathComponent("car_60x60.png").path))
  }
}
