//
//  DeviceListSection.swift
//  MiniSim
//
//  Created by Anton Kolchunov on 11.10.23.
//

import Foundation

enum DeviceListSection: CaseIterable {
    case iOSPhysical
    case iOSVirtual
    case androidPhysical
    case androidVirtual

    var title: String {
        switch self {
        case .iOSPhysical:
            return NSLocalizedString("iOS Devices", comment: "")
        case .iOSVirtual:
            return NSLocalizedString("iOS Simulators", comment: "")
        case .androidVirtual:
            return NSLocalizedString("Android Emulators", comment: "")
        case .androidPhysical:
            return NSLocalizedString("Android Devices", comment: "")
        }
    }

    func contains(_ device: Device) -> Bool {
        switch self {
        case .iOSPhysical:
            return device.platform == .ios && device.type == .physical
        case .iOSVirtual:
            return device.platform == .ios && device.type == .virtual
        case .androidPhysical:
            return device.platform == .android && device.type == .physical
        case .androidVirtual:
            return device.platform == .android && device.type == .virtual
        }
    }
}
