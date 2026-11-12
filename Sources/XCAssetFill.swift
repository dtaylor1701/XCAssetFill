import Foundation

/// Renders master icon assets (PDF or raster) into Xcode `.appiconset` folders and updates `Contents.json`.
public final class XCAssetFill: Sendable {
  /// Renders every sized image listed in the asset folder's `Contents.json` from the source icon, and records the
  /// filenames in `Contents.json`.
  ///
  /// When `allowedIdioms` is provided, slots whose idiom is not in `allowedIdioms` are pruned from `Contents.json`
  /// and any orphaned PNG files from removed or renamed slots are deleted from `assetsFolderURL`.
  ///
  /// - Returns: The number of images written.
  @discardableResult
  public static func fill(
    assetsFolderURL: URL,
    sourceIconURL: URL,
    allowedIdioms: Set<Idiom>? = nil
  ) throws -> Int {

    let contentsURL = assetsFolderURL.appending(component: "Contents.json")
    let data = try Data(contentsOf: contentsURL)
    var contents = try JSONDecoder().decode(Contents.self, from: data)
    var orphanedFilenames = Set<String>()

    if let allowedIdioms {
      let disallowedPrefixes = Idiom.allCases
        .filter { !allowedIdioms.contains($0) }
        .map { "\($0.rawValue)_" }

      var keptImages: [Image] = []
      for var image in contents.images {
        guard let idiom = image.idiomValue, allowedIdioms.contains(idiom) else {
          if let filename = image.filename {
            orphanedFilenames.insert(filename)
          }
          continue
        }
        // If a kept slot had a filename prefixed by a disallowed idiom (e.g. "mac_" on a universal iOS slot), reset it.
        if let filename = image.filename,
          disallowedPrefixes.contains(where: { filename.hasPrefix($0) })
        {
          orphanedFilenames.insert(filename)
          image.filename = nil
        }
        keptImages.append(image)
      }
      contents.images = keptImages

      // Also mark any existing PNGs on disk that start with a disallowed idiom prefix as orphaned.
      if let files = try? FileManager.default.contentsOfDirectory(atPath: assetsFolderURL.path) {
        for file in files where file.hasSuffix(".png") {
          if disallowedPrefixes.contains(where: { file.hasPrefix($0) }) {
            orphanedFilenames.insert(file)
          }
        }
      }
    }

    var imagesWritten = 0

    for i in 0..<contents.images.count {
      let image = contents.images[i]
      // Unfilled appearance variant slots (e.g. Xcode 16 dark/tinted without an explicit filename) are left for Xcode to derive.
      if image.hasAppearances && image.filename == nil {
        continue
      }
      if let width = image.widthValue,
        let height = image.heightValue,
        let scale = image.scaleValue
      {
        let filename = image.filename ?? "\(image.outputName).png"
        contents.images[i].filename = filename

        let destinationURL = assetsFolderURL.appending(component: filename)

        let ext = sourceIconURL.pathExtension.lowercased()
        if ext == "pdf" {
          try ImageConverter.convertPDF(
            at: sourceIconURL,
            to: destinationURL,
            fileType: .png,
            width: width,
            height: height,
            scale: scale,
            paddingRatio: image.paddingRatio,
            cornerRatio: image.cornerRatio)
        } else {
          try ImageConverter.convertImage(
            at: sourceIconURL,
            to: destinationURL,
            fileType: .png,
            width: width,
            height: height,
            scale: scale,
            paddingRatio: image.paddingRatio,
            cornerRatio: image.cornerRatio)
        }
        imagesWritten += 1
      }
    }

    let activeFilenames = Set(contents.images.compactMap(\.filename))
    for orphan in orphanedFilenames.subtracting(activeFilenames) {
      try? FileManager.default.removeItem(at: assetsFolderURL.appending(component: orphan))
    }

    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let updatedData = try encoder.encode(contents)
    try updatedData.write(to: contentsURL, options: .atomic)
    return imagesWritten
  }
}
