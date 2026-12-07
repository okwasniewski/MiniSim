import Foundation

struct Device: Hashable, Encodable {
  var name: String
  var version: String?
  var identifier: String?
  var booted = false
  var platform: Platform
  var type: DeviceType
  var deviceFamily: DeviceFamily?

  var displayName: String {
    guard platform == .ios, let version else { return name }
    return "\(name) - (\(version))"
  }

  var iconName: String {
    if let deviceFamily {
      return deviceFamily.iconName
    }
    if name.contains("Apple TV") {
      return "appletv.fill"
    }
    if name.contains("iPad") || name.contains("Tablet") {
      return "ipad.landscape"
    }
    if name.contains("Apple Watch") {
      return "applewatch"
    }
    return name.contains("TV") ? "tv" : "iphone"
  }

  private enum CodingKeys: String, CodingKey {
    case name, version, identifier, booted, platform, displayName, type, deviceFamily
  }

  func encode(to encoder: Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(name, forKey: .name)
    try container.encode(version, forKey: .version)
    try container.encode(identifier, forKey: .identifier)
    try container.encode(booted, forKey: .booted)
    try container.encode(platform, forKey: .platform)
    try container.encode(displayName, forKey: .displayName)
    try container.encode(type, forKey: .type)
    try container.encodeIfPresent(deviceFamily, forKey: .deviceFamily)
  }
}
