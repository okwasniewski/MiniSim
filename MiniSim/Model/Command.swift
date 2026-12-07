//
//  Command.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/05/2023.
//

import Foundation

struct Command: Identifiable, Codable, Hashable {
    var id = UUID()
    /// Name of the command shown in the menu bar.
    let name: String
    /// Command to execute, for example `adb devices`.
    let command: String
    /// SF Symbol shown in the menu bar.
    let icon: String
    let platform: Platform
    var needBootedDevice: Bool
    /// Optional to stay compatible with commands saved before this field existed.
    var bootsDevice: Bool?
    /// Tag used for AppleScript support.
    var tag: Int?
}

extension Command {
    /// Platform encoding used before AppleScript support, still found in saved commands.
    private enum LegacyPlatform: Decodable {
        case ios, android
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        command = try container.decode(String.self, forKey: .command)
        icon = try container.decode(String.self, forKey: .icon)
        if let legacyPlatform = try? container.decode(LegacyPlatform.self, forKey: .platform) {
            platform = legacyPlatform == .android ? .android : .ios
        } else {
            platform = try container.decode(Platform.self, forKey: .platform)
        }
        needBootedDevice = try container.decode(Bool.self, forKey: .needBootedDevice)
        bootsDevice = try container.decodeIfPresent(Bool.self, forKey: .bootsDevice)
        tag = try container.decodeIfPresent(Int.self, forKey: .tag)
    }
}
