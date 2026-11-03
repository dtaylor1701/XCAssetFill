import Foundation

public struct ContentsInfo: Codable, Sendable {
  public var author: String
  public var version: Int

  public init(author: String = "xcode", version: Int = 1) {
    self.author = author
    self.version = version
  }
}

public struct Contents: Codable, Sendable {
  public var images: [Image]
  public var info: ContentsInfo?

  public init(images: [Image], info: ContentsInfo? = ContentsInfo()) {
    self.images = images
    self.info = info
  }
}
