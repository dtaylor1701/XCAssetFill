import Foundation
import Testing
@testable import XCAFillLibrary

@Suite("Contents & Asset Catalog Schema Tests")
struct ContentsTests {
  @Test func iosAssetCatalogSchemaEncodingAndDecoding() throws {
    let iosImages: [Image] = [
      Image(size: "20x20", scale: "2x", idiom: "iphone", filename: "icon_20x20@2x.png"),
      Image(size: "20x20", scale: "3x", idiom: "iphone", filename: "icon_20x20@3x.png"),
      Image(size: "29x29", scale: "2x", idiom: "iphone", filename: "icon_29x29@2x.png"),
      Image(size: "29x29", scale: "3x", idiom: "iphone", filename: "icon_29x29@3x.png"),
      Image(size: "40x40", scale: "2x", idiom: "iphone", filename: "icon_40x40@2x.png"),
      Image(size: "40x40", scale: "3x", idiom: "iphone", filename: "icon_40x40@3x.png"),
      Image(size: "60x60", scale: "2x", idiom: "iphone", filename: "icon_60x60@2x.png"),
      Image(size: "60x60", scale: "3x", idiom: "iphone", filename: "icon_60x60@3x.png"),
      Image(size: "76x76", scale: "1x", idiom: "ipad", filename: "icon_76x76@1x.png"),
      Image(size: "76x76", scale: "2x", idiom: "ipad", filename: "icon_76x76@2x.png"),
      Image(size: "83.5x83.5", scale: "2x", idiom: "ipad", filename: "icon_83.5x83.5@2x.png"),
      Image(size: "1024x1024", scale: "1x", idiom: "ios-marketing", filename: "icon_1024x1024.png"),
    ]

    let contents = Contents(images: iosImages, info: ContentsInfo(author: "xcode", version: 1))

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let jsonData = try encoder.encode(contents)

    let jsonString = try #require(String(data: jsonData, encoding: .utf8))
    #expect(jsonString.contains("\"idiom\" : \"iphone\""))
    #expect(jsonString.contains("\"idiom\" : \"ipad\""))
    #expect(jsonString.contains("\"idiom\" : \"ios-marketing\""))
    #expect(jsonString.contains("\"author\" : \"xcode\""))
    #expect(jsonString.contains("\"version\" : 1"))

    let decoded = try JSONDecoder().decode(Contents.self, from: jsonData)
    #expect(decoded.images.count == 12)
    #expect(decoded.info?.author == "xcode")
    #expect(decoded.info?.version == 1)

    // Verify iPad fractional dimensions
    let ipadPro = try #require(decoded.images.first(where: { $0.size == "83.5x83.5" }))
    #expect(ipadPro.widthValue == 83.5)
    #expect(ipadPro.heightValue == 83.5)
    #expect(ipadPro.scaleValue == 2.0)
    #expect(ipadPro.idiomValue == .iPad)
    #expect(ipadPro.paddingRatio == 0.0)
    #expect(ipadPro.cornerRatio == 0.0)

    // Verify iPhone marketing
    let marketing = try #require(decoded.images.first(where: { $0.idiom == "ios-marketing" }))
    #expect(marketing.idiomValue == .iOSMarketing)
    #expect(marketing.widthValue == 1024)
    #expect(marketing.heightValue == 1024)
  }

  @Test func macosAssetCatalogSchemaEncodingAndDecoding() throws {
    let macImages: [Image] = [
      Image(size: "16x16", scale: "1x", idiom: "mac"),
      Image(size: "16x16", scale: "2x", idiom: "mac"),
      Image(size: "32x32", scale: "1x", idiom: "mac"),
      Image(size: "32x32", scale: "2x", idiom: "mac"),
      Image(size: "128x128", scale: "1x", idiom: "mac"),
      Image(size: "128x128", scale: "2x", idiom: "mac"),
      Image(size: "256x256", scale: "1x", idiom: "mac"),
      Image(size: "256x256", scale: "2x", idiom: "mac"),
      Image(size: "512x512", scale: "1x", idiom: "mac"),
      Image(size: "512x512", scale: "2x", idiom: "mac"),
    ]

    let contents = Contents(images: macImages)
    let encodedData = try JSONEncoder().encode(contents)
    let decoded = try JSONDecoder().decode(Contents.self, from: encodedData)

    #expect(decoded.images.count == 10)
    for image in decoded.images {
      #expect(image.idiomValue == .mac)
      #expect(image.paddingRatio == 0.1)
      #expect(image.cornerRatio == 0.2)
      #expect(image.outputName.hasPrefix("mac_"))
    }

    let mac512x2 = try #require(decoded.images.first(where: { $0.size == "512x512" && $0.scale == "2x" }))
    #expect(mac512x2.outputName == "mac_512x512_2x")
    #expect(mac512x2.widthValue == 512)
    #expect(mac512x2.heightValue == 512)
    #expect(mac512x2.scaleValue == 2.0)
  }

  @Test func watchosAssetCatalogSchemaEncodingAndDecoding() throws {
    let watchImages: [Image] = [
      Image(size: "24x24", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "27.5x27.5", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "29x29", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "29x29", scale: "3x", idiom: "watch", platform: "watchos"),
      Image(size: "40x40", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "44x44", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "86x86", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "98x98", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "108x108", scale: "2x", idiom: "watch", platform: "watchos"),
      Image(size: "1024x1024", scale: "1x", idiom: "watch-marketing"),
    ]

    let contents = Contents(images: watchImages, info: ContentsInfo())
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let jsonData = try encoder.encode(contents)

    let jsonString = try #require(String(data: jsonData, encoding: .utf8))
    #expect(jsonString.contains("\"idiom\" : \"watch\""))
    #expect(jsonString.contains("\"platform\" : \"watchos\""))
    #expect(jsonString.contains("\"idiom\" : \"watch-marketing\""))

    let decoded = try JSONDecoder().decode(Contents.self, from: jsonData)
    #expect(decoded.images.count == 10)

    // Verify watch notification center fractional size
    let notif = try #require(decoded.images.first(where: { $0.size == "27.5x27.5" }))
    #expect(notif.widthValue == 27.5)
    #expect(notif.heightValue == 27.5)
    #expect(notif.scaleValue == 2.0)
    #expect(notif.idiomValue == .watch)
    #expect(notif.platform == "watchos")
    #expect(notif.outputName == "watch_27.5x27.5_2x_watchos")
    #expect(notif.paddingRatio == 0.0)
    #expect(notif.cornerRatio == 0.0)

    let watchMarketing = try #require(decoded.images.first(where: { $0.idiom == "watch-marketing" }))
    #expect(watchMarketing.idiomValue == .watchMarketing)
    #expect(watchMarketing.widthValue == 1024)
    #expect(watchMarketing.heightValue == 1024)
  }

  @Test func universalAssetCatalogSchemaEncodingAndDecoding() throws {
    // Single 1024x1024 universal image (Xcode 14+ standard single-size format)
    let universalImages: [Image] = [
      Image(size: "1024x1024", scale: nil, idiom: "universal", platform: "ios", filename: "AppIcon.png"),
    ]

    let contents = Contents(images: universalImages)
    let jsonData = try JSONEncoder().encode(contents)

    let decoded = try JSONDecoder().decode(Contents.self, from: jsonData)
    let singleIcon = try #require(decoded.images.first)
    #expect(singleIcon.idiomValue == .universal)
    #expect(singleIcon.size == "1024x1024")
    #expect(singleIcon.scale == nil)
    #expect(singleIcon.scaleValue == 1.0)
    #expect(singleIcon.widthValue == 1024)
    #expect(singleIcon.heightValue == 1024)
    #expect(singleIcon.platform == "ios")
    #expect(singleIcon.filename == "AppIcon.png")
    #expect(singleIcon.outputName == "universal_1024x1024_ios")
    #expect(singleIcon.paddingRatio == 0.0)
    #expect(singleIcon.cornerRatio == 0.0)
  }

  @Test func roundTripRawXcodeContentsJSON() throws {
    let rawJSON = """
    {
      "images" : [
        {
          "filename" : "icon-20@2x.png",
          "idiom" : "iphone",
          "scale" : "2x",
          "size" : "20x20"
        },
        {
          "filename" : "icon-512@2x.png",
          "idiom" : "mac",
          "scale" : "2x",
          "size" : "512x512"
        },
        {
          "filename" : "icon-watch-44@2x.png",
          "idiom" : "watch",
          "platform" : "watchos",
          "scale" : "2x",
          "size" : "44x44"
        },
        {
          "idiom" : "universal",
          "platform" : "ios",
          "size" : "1024x1024"
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """

    let decoded = try JSONDecoder().decode(Contents.self, from: Data(rawJSON.utf8))
    #expect(decoded.images.count == 4)
    #expect(decoded.info?.author == "xcode")
    #expect(decoded.info?.version == 1)

    #expect(decoded.images[0].idiomValue == .iPhone)
    #expect(decoded.images[1].idiomValue == .mac)
    #expect(decoded.images[2].idiomValue == .watch)
    #expect(decoded.images[3].idiomValue == .universal)

    let reEncoded = try JSONEncoder().encode(decoded)
    let reDecoded = try JSONDecoder().decode(Contents.self, from: reEncoded)

    #expect(reDecoded.images.count == 4)
    #expect(reDecoded.images[0].filename == "icon-20@2x.png")
    #expect(reDecoded.images[1].filename == "icon-512@2x.png")
    #expect(reDecoded.images[2].filename == "icon-watch-44@2x.png")
    #expect(reDecoded.images[3].filename == nil)
  }

  @Test func imageDimensionAndScaleParsingEdgeCases() {
    // Malformed size strings
    let invalidSize = Image(size: "invalid", scale: "1x", idiom: "universal")
    #expect(invalidSize.widthValue == nil)
    #expect(invalidSize.heightValue == nil)

    let emptySize = Image(size: "", scale: "1x", idiom: "universal")
    #expect(emptySize.widthValue == nil)
    #expect(emptySize.heightValue == nil)

    let partialSize = Image(size: "1024", scale: "1x", idiom: "universal")
    #expect(partialSize.widthValue == 1024.0)
    #expect(partialSize.heightValue == nil)

    // Scale parsing
    let noXScale = Image(size: "20x20", scale: "3", idiom: "iphone")
    #expect(noXScale.scaleValue == 3.0)

    let invalidScale = Image(size: "20x20", scale: "abc", idiom: "iphone")
    #expect(invalidScale.scaleValue == nil)

    let missingScale = Image(size: "20x20", scale: nil, idiom: "iphone")
    #expect(missingScale.scaleValue == 1.0)

    // Unrecognized idiom
    let unknownIdiom = Image(size: "20x20", scale: "1x", idiom: "visionos")
    #expect(unknownIdiom.idiomValue == nil)
    #expect(unknownIdiom.paddingRatio == 0.0)
    #expect(unknownIdiom.cornerRatio == 0.0)
  }

  @Test func contentsInfoDefaultAndCustomValues() throws {
    let defaultInfo = ContentsInfo()
    #expect(defaultInfo.author == "xcode")
    #expect(defaultInfo.version == 1)

    let customInfo = ContentsInfo(author: "custom-builder", version: 2)
    #expect(customInfo.author == "custom-builder")
    #expect(customInfo.version == 2)

    let contentsWithoutInfo = Contents(images: [], info: nil)
    let encoded = try JSONEncoder().encode(contentsWithoutInfo)
    let decoded = try JSONDecoder().decode(Contents.self, from: encoded)
    #expect(decoded.images.isEmpty)
    #expect(decoded.info == nil)
  }

  @Test func xcode16AppearancesArePreservedOnRoundTrip() throws {
    let rawJSON = """
    {
      "images" : [
        {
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
        }
      ],
      "info" : {
        "author" : "xcode",
        "version" : 1
      }
    }
    """

    let decoded = try JSONDecoder().decode(Contents.self, from: Data(rawJSON.utf8))
    #expect(decoded.images.count == 3)
    #expect(decoded.images[0].appearances == nil)
    #expect(decoded.images[1].appearances == [ImageAppearance(appearance: "luminosity", value: "dark")])
    #expect(decoded.images[2].appearances == [ImageAppearance(appearance: "luminosity", value: "tinted")])
    #expect(decoded.images[1].outputName == "universal_1024x1024_ios_dark")
    #expect(decoded.images[2].outputName == "universal_1024x1024_ios_tinted")

    let reEncoded = try JSONEncoder().encode(decoded)
    let reDecoded = try JSONDecoder().decode(Contents.self, from: reEncoded)
    #expect(reDecoded.images[1].appearances == [ImageAppearance(appearance: "luminosity", value: "dark")])
    #expect(reDecoded.images[2].appearances == [ImageAppearance(appearance: "luminosity", value: "tinted")])
  }
}
