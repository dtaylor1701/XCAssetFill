import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import XCAFillLibrary

@Suite("ImageConverter Tests")
struct ImageConverterTests {
  @Test func scaleFactorsProduceExactPixelDimensions() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 200, height: 100)

    let baseWidth: Double = 40
    let baseHeight: Double = 20
    let scales: [Double] = [1.0, 2.0, 3.0]

    for scale in scales {
      let destURL = tempDir.appendingPathComponent("out_\(Int(scale))x.png")
      try ImageConverter.convertImage(
        at: sourceURL,
        to: destURL,
        fileType: .png,
        width: baseWidth,
        height: baseHeight,
        scale: scale,
        paddingRatio: 0,
        cornerRatio: 0
      )

      #expect(FileManager.default.fileExists(atPath: destURL.path))
      let dimensions = try #require(TestImageHelper.imagePixelDimensions(at: destURL))
      let expectedWidth = Int(baseWidth * scale)
      let expectedHeight = Int(baseHeight * scale)
      #expect(dimensions.width == expectedWidth)
      #expect(dimensions.height == expectedHeight)
    }
  }

  @Test func aspectRatioIsPreservedAcrossScales() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source_wide.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 300, height: 100)

    // Test cases: (baseWidth, baseHeight, expectedAspectRatio)
    let testCases: [(width: Double, height: Double)] = [
      (60, 60),    // 1:1 Square
      (120, 60),   // 2:1 Landscape
      (50, 100),   // 1:2 Portrait
      (90, 50),    // 1.8 Aspect Ratio
    ]

    for testCase in testCases {
      let expectedRatio = testCase.width / testCase.height

      for scale in [1.0, 2.0, 3.0] {
        let destURL = tempDir.appendingPathComponent("ratio_\(testCase.width)x\(testCase.height)_\(scale).png")
        try ImageConverter.convertImage(
          at: sourceURL,
          to: destURL,
          fileType: .png,
          width: testCase.width,
          height: testCase.height,
          scale: scale,
          paddingRatio: 0,
          cornerRatio: 0
        )

        let dimensions = try #require(TestImageHelper.imagePixelDimensions(at: destURL))
        let actualRatio = Double(dimensions.width) / Double(dimensions.height)
        #expect(abs(actualRatio - expectedRatio) < 0.001)
      }
    }
  }

  @Test func paddingAndCornerClippingPreserveCanvasDimensions() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 256, height: 256)

    let destURL = tempDir.appendingPathComponent("mac_rounded.png")
    // Use macOS standard padding (0.1) and corner ratio (0.2)
    try ImageConverter.convertImage(
      at: sourceURL,
      to: destURL,
      fileType: .png,
      width: 128,
      height: 128,
      scale: 2.0,
      paddingRatio: 0.1,
      cornerRatio: 0.2
    )

    let dimensions = try #require(TestImageHelper.imagePixelDimensions(at: destURL))
    #expect(dimensions.width == 256)
    #expect(dimensions.height == 256)
  }

  @Test func invalidImageDataThrowsSourceNotAnImage() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let corruptURL = tempDir.appendingPathComponent("corrupted.png")
    try Data("This is definitely not an image file content!".utf8).write(to: corruptURL)

    let destURL = tempDir.appendingPathComponent("output.png")

    #expect(throws: ImageConverterError.sourceNotAnImage) {
      try ImageConverter.convertImage(
        at: corruptURL,
        to: destURL,
        fileType: .png,
        width: 32,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }
  }

  @Test func nonExistentSourceThrowsSourceNotAnImage() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let missingURL = tempDir.appendingPathComponent("does_not_exist.png")
    let destURL = tempDir.appendingPathComponent("output.png")

    #expect(throws: ImageConverterError.sourceNotAnImage) {
      try ImageConverter.convertImage(
        at: missingURL,
        to: destURL,
        fileType: .png,
        width: 32,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }
  }

  @Test func zeroOrNegativeDimensionsThrowGraphicsContextError() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 64, height: 64)
    let destURL = tempDir.appendingPathComponent("out.png")

    #expect(throws: ImageConverterError.graphicsContextError) {
      try ImageConverter.convertImage(
        at: sourceURL,
        to: destURL,
        fileType: .png,
        width: 0,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }

    #expect(throws: ImageConverterError.graphicsContextError) {
      try ImageConverter.convertImage(
        at: sourceURL,
        to: destURL,
        fileType: .png,
        width: 32,
        height: -10,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }
  }

  @Test func convertPDFScalesCorrectlyAcrossScaleFactors() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let pdfURL = tempDir.appendingPathComponent("vector.pdf")
    try TestImageHelper.createTestPDF(at: pdfURL, width: 100, height: 100)

    for scale in [1.0, 2.0, 3.0] {
      let destURL = tempDir.appendingPathComponent("pdf_out_\(Int(scale))x.png")
      try ImageConverter.convertPDF(
        at: pdfURL,
        to: destURL,
        fileType: .png,
        width: 48,
        height: 48,
        scale: scale,
        paddingRatio: 0.1,
        cornerRatio: 0.2
      )

      #expect(FileManager.default.fileExists(atPath: destURL.path))
      let dimensions = try #require(TestImageHelper.imagePixelDimensions(at: destURL))
      let expectedDim = Int(48.0 * scale)
      #expect(dimensions.width == expectedDim)
      #expect(dimensions.height == expectedDim)
    }
  }

  @Test func convertPDFErrorHandling() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let missingURL = tempDir.appendingPathComponent("missing.pdf")
    let corruptURL = tempDir.appendingPathComponent("corrupt.pdf")
    try Data("Not a valid PDF document".utf8).write(to: corruptURL)
    let destURL = tempDir.appendingPathComponent("out.png")

    #expect(throws: ImageConverterError.pdfNotFound) {
      try ImageConverter.convertPDF(
        at: missingURL,
        to: destURL,
        fileType: .png,
        width: 32,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }

    #expect(throws: ImageConverterError.pdfNotFound) {
      try ImageConverter.convertPDF(
        at: corruptURL,
        to: destURL,
        fileType: .png,
        width: 32,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
    }
  }

  @Test func imageConverterErrorPropertiesAndDescriptions() {
    let sourceErrors: [ImageConverterError] = [.pdfNotFound, .pdfEmpty, .sourceNotAnImage]
    for error in sourceErrors {
      #expect(error.isSourceProblem)
      #expect(error.errorDescription != nil && !error.errorDescription!.isEmpty)
    }

    let nonSourceErrors: [ImageConverterError] = [.graphicsContextError, .imageCreationError, .imageDestinationError]
    for error in nonSourceErrors {
      #expect(!error.isSourceProblem)
      #expect(error.errorDescription != nil && !error.errorDescription!.isEmpty)
    }
  }

  @Test func supportedImageFileTypes() throws {
    let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tempDir) }

    let sourceURL = tempDir.appendingPathComponent("source.png")
    try TestImageHelper.createTestPNG(at: sourceURL, width: 64, height: 64)

    let fileTypes: [ImageFileType] = [.png, .jpg, .tiff, .bmp, .gif]

    for type in fileTypes {
      let destURL = tempDir.appendingPathComponent("dest.\(type.fileExtension)")
      try ImageConverter.convertImage(
        at: sourceURL,
        to: destURL,
        fileType: type,
        width: 32,
        height: 32,
        scale: 1.0,
        paddingRatio: 0,
        cornerRatio: 0
      )
      #expect(FileManager.default.fileExists(atPath: destURL.path))
      let dimensions = try #require(TestImageHelper.imagePixelDimensions(at: destURL))
      #expect(dimensions.width == 32)
      #expect(dimensions.height == 32)
    }
  }
}
