import CoreGraphics
import Foundation
import ImageIO

enum TestImageHelper {
  /// Creates a test PNG image at the given URL with specified width and height.
  static func createTestPNG(at destinationURL: URL, width: Int, height: Int) throws {
    guard
      let context = CGContext(
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
      let destination = CGImageDestinationCreateWithURL(destinationURL as CFURL, "public.png" as CFString, 1, nil)
    else {
      throw CocoaError(.fileWriteUnknown)
    }

    // Draw a non-uniform background (e.g. half red, half blue) so transformations are real
    context.setFillColor(CGColor(red: 1, green: 0.2, blue: 0.2, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.8, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height / 2))

    guard let drawnImage = context.makeImage() else {
      throw CocoaError(.fileWriteUnknown)
    }

    CGImageDestinationAddImage(destination, drawnImage, nil)
    guard CGImageDestinationFinalize(destination) else {
      throw CocoaError(.fileWriteUnknown)
    }
  }

  /// Creates a valid single-page vector PDF at the given URL with specified dimensions.
  static func createTestPDF(at destinationURL: URL, width: CGFloat = 100, height: CGFloat = 100) throws {
    var mediaBox = CGRect(x: 0, y: 0, width: width, height: height)
    guard
      let consumer = CGDataConsumer(url: destinationURL as CFURL),
      let context = CGContext(consumer: consumer, mediaBox: &mediaBox, nil)
    else {
      throw CocoaError(.fileWriteUnknown)
    }

    context.beginPage(mediaBox: &mediaBox)
    context.setFillColor(CGColor(red: 0.1, green: 0.6, blue: 0.3, alpha: 1))
    context.fill(mediaBox)
    context.endPage()
    context.closePDF()
  }

  /// Inspects the pixel dimensions of an image file at the given URL without loading full bitmap data into memory.
  static func imagePixelDimensions(at fileURL: URL) -> (width: Int, height: Int)? {
    guard
      let source = CGImageSourceCreateWithURL(fileURL as CFURL, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return nil
    }
    return (width, height)
  }
}
