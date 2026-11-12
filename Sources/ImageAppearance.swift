import Foundation

/// An appearance qualifier on an asset catalog image slot, such as Xcode 16's `luminosity` (`dark` or `tinted`).
public struct ImageAppearance: Codable, Sendable, Equatable {
  /// The appearance axis name (for example, `"luminosity"`).
  public var appearance: String
  /// The appearance value on that axis (for example, `"dark"` or `"tinted"`).
  public var value: String

  /// Creates an asset catalog image appearance qualifier.
  public init(appearance: String, value: String) {
    self.appearance = appearance
    self.value = value
  }
}
