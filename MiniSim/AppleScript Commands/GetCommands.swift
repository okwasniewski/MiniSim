//
//  GetCommands.swift
//  MiniSim
//
//  Created by Oskar Kwasniewski on 09/07/2023.
//

import Cocoa
import Foundation

class GetCommands: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        guard
            let platformArg = self.property(forKey: "platform") as? String,
            let platform = Platform(rawValue: platformArg),
            let deviceTypeArg = self.property(forKey: "deviceType") as? String,
            let deviceType = DeviceType(rawValue: deviceTypeArg)
        else {
            scriptErrorNumber = NSRequiredArgumentsMissingScriptError
            return nil
        }

        let commands = SubMenuItems.groups(platform: platform, deviceType: deviceType)
            .flatMap(\.actions)
            .map { action in
                Command(
                    name: action.title,
                    command: "",
                    icon: "",
                    platform: platform,
                    needBootedDevice: action.needBootedDevice,
                    bootsDevice: action.bootsDevice,
                    tag: action.tag.rawValue
                )
            }
        let customCommands = CustomCommandService.getCustomCommands(platform: platform).map { command in
            var command = command
            command.tag = SubMenuItems.Tags.customCommand.rawValue
            return command
        }

        do {
            return try self.encode(commands + customCommands)
        } catch {
            scriptErrorNumber = NSInternalScriptError
            return nil
        }
    }
}
