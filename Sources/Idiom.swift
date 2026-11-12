import Foundation

/// Target device idiom in an Xcode `.appiconset` asset catalog.
public enum Idiom: String, Sendable, CaseIterable {
  case mac
  case iPhone = "iphone"
  case iPad = "ipad"
  case iOSMarketing = "ios-marketing"
  case watch
  case watchMarketing = "watch-marketing"
  case tv
  case universal
}
