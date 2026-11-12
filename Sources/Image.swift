import CoreGraphics
import Foundation

/// A single image slot entry in an `.appiconset/Contents.json` manifest.
public struct Image: Codable, Sendable {
  /// Point size string in `"WxH"` format (for example, `"1024x1024"` or `"83.5x83.5"`).
  public var size: String
  /// Optional scale factor string (for example, `"1x"`, `"2x"`, `"3x"`).
  public var scale: String?
  /// Raw target device idiom string (for example, `"universal"`, `"mac"`, `"iphone"`).
  public var idiom: String
  /// Optional platform qualifier string (for example, `"ios"`, `"watchos"`).
  public var platform: String?
  /// Optional generated or assigned PNG filename inside the `.appiconset`.
  public var filename: String?
  /// Optional appearance qualifiers (such as Xcode 16 `"dark"` or `"tinted"` luminosity variants).
  public var appearances: [ImageAppearance]?

  /// Creates an asset catalog image slot definition.
  public init(
    size: String,
    scale: String? = nil,
    idiom: String,
    platform: String? = nil,
    filename: String? = nil,
    appearances: [ImageAppearance]? = nil
  ) {
    self.size = size
    self.scale = scale
    self.idiom = idiom
    self.platform = platform
    self.filename = filename
    self.appearances = appearances
  }

  /// Whether this slot represents an appearance variant (e.g. Xcode 16 `dark` or `tinted`).
  public var hasAppearances: Bool {
    guard let appearances else { return false }
    return !appearances.isEmpty
  }

  /// Canonical base filename (without extension) derived from idiom, size, scale, platform, and appearances.
  public var outputName: String {
    var nameComponents = [idiom, size]

    if let scale {
      nameComponents.append(scale)
    }

    if let platform {
      nameComponents.append(platform)
    }

    if let appearances, !appearances.isEmpty {
      for appearance in appearances {
        nameComponents.append(appearance.value)
      }
    }

    return nameComponents.joined(separator: "_")
  }

  /// Inset padding ratio applied when rendering the icon for this slot's idiom.
  public var paddingRatio: Double {
    guard let idiomValue else { return 0 }

    switch idiomValue {
    case .mac:
      return 0.1
    default:
      return 0
    }
  }

  /// Corner radius ratio applied when rendering the icon for this slot's idiom.
  public var cornerRatio: Double {
    guard let idiomValue else { return 0 }

    switch idiomValue {
    case .mac:
      return 0.2
    default:
      return 0
    }
  }

  /// Point width parsed from `size`, or `nil` if malformed.
  public var widthValue: Double? {
    guard let dimensionString = size.split(separator: "x").first else { return nil }

    return Double(dimensionString)
  }

  /// Point height parsed from `size`, or `nil` if malformed.
  public var heightValue: Double? {
    let dimensionStrings = size.split(separator: "x")
    guard dimensionStrings.count > 1 else { return nil }

    return Double(dimensionStrings[1])
  }

  /// Numeric scale factor parsed from `scale` (defaults to `1` when `scale` is `nil`).
  public var scaleValue: Double? {
    guard let scale else { return 1 }

    let scaleString = scale.filter({ $0 != "x" })

    return Double(scaleString)
  }

  /// Strongly typed `Idiom` corresponding to `idiom`, or `nil` if unrecognized.
  public var idiomValue: Idiom? {
    Idiom(rawValue: idiom)
  }
}
