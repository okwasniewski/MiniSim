//
//  LaunchDeviceCommand.swift
//  MiniSim
//
//  Created by Oskar Kwasniewski on 09/07/2023.
//

import Cocoa
import Foundation

class LaunchDeviceCommand: NSScriptCommand {
    override func performDefaultImplementation() -> Any? {
        guard let deviceName = self.property(forKey: "deviceName") as? String else {
            scriptErrorNumber = NSRequiredArgumentsMissingScriptError
            return nil
        }

        guard let devices = try? DeviceDiscovery.devices(platforms: [.ios, .android]),
              let device = devices.first(where: { $0.name == deviceName }) else {
            scriptErrorNumber = NSInternalScriptError
            return nil
        }
        device.launchOrFocus()
        return nil
    }
}
