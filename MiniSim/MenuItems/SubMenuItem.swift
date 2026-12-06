//
//  SubMenuItem.swift
//  MiniSim
//
//  Created by Anton Kolchunov on 11.10.23.
//

import Foundation

struct SubMenuAction {
    let tag: SubMenuItems.Tags
    let title: String
    let symbol: String
    var needBootedDevice = false
    var bootsDevice = false
    var isDestructive = false
    var toolTip: String?

    func isVisible(deviceBooted: Bool) -> Bool {
        deviceBooted ? !bootsDevice : !needBootedDevice
    }
}

extension SubMenuAction {
    init(command: Command) {
        self.init(
            tag: .customCommand,
            title: command.name,
            symbol: command.icon,
            needBootedDevice: command.needBootedDevice,
            bootsDevice: command.bootsDevice ?? false
        )
    }
}

/// Actions shown together in a device submenu, separated from other groups.
struct SubMenuGroup {
    var title: String?
    let actions: [SubMenuAction]
}

enum SubMenuItems {
    enum Tags: Int, CaseIterable {
        case copyName = 100
        case copyID
        case coldBoot
        case noAudio
        case toggleA11y
        case paste
        case delete
        case logcat
        case upload
        case localFiles
        case shutdown
        case customCommand = 200
    }

    static let copyName = SubMenuAction(
        tag: .copyName,
        title: NSLocalizedString("Copy name", comment: ""),
        symbol: "square.and.arrow.up"
    )
    static let copyID = SubMenuAction(
        tag: .copyID,
        title: NSLocalizedString("Copy ID", comment: ""),
        symbol: "doc.on.doc",
        needBootedDevice: true
    )
    static let copyUDID = SubMenuAction(
        tag: .copyID,
        title: NSLocalizedString("Copy UDID", comment: ""),
        symbol: "doc.on.doc"
    )
    static let coldBoot = SubMenuAction(
        tag: .coldBoot,
        title: NSLocalizedString("Cold boot", comment: ""),
        symbol: "sunrise.fill",
        bootsDevice: true
    )
    static let noAudio = SubMenuAction(
        tag: .noAudio,
        title: NSLocalizedString("Run without audio", comment: ""),
        symbol: "speaker.slash.fill",
        bootsDevice: true
    )
    static let toggleA11y = SubMenuAction(
        tag: .toggleA11y,
        title: NSLocalizedString("Toggle accessibility", comment: ""),
        symbol: "figure.walk.circle.fill",
        needBootedDevice: true
    )
    static let paste = SubMenuAction(
        tag: .paste,
        title: NSLocalizedString("Paste clipboard to device", comment: ""),
        symbol: "keyboard",
        needBootedDevice: true
    )
    static let logcat = SubMenuAction(
        tag: .logcat,
        title: NSLocalizedString("Launch logcat", comment: ""),
        symbol: "terminal",
        needBootedDevice: true
    )
    static let uploadToDownloads = SubMenuAction(
        tag: .upload,
        title: NSLocalizedString("Upload...", comment: ""),
        symbol: "tray.and.arrow.up",
        needBootedDevice: true,
        toolTip: NSLocalizedString("Upload file/folder to internal storage Downloads folder", comment: "")
    )
    static let uploadToFiles = SubMenuAction(
        tag: .upload,
        title: NSLocalizedString("Upload...", comment: ""),
        symbol: "tray.and.arrow.up",
        needBootedDevice: true
    )
    static let openInFinder = SubMenuAction(
        tag: .localFiles,
        title: NSLocalizedString("Open in Finder", comment: ""),
        symbol: "folder",
        needBootedDevice: true
    )
    static let shutdown = SubMenuAction(
        tag: .shutdown,
        title: NSLocalizedString("Shutdown", comment: ""),
        symbol: "power",
        needBootedDevice: true
    )
    static let delete = SubMenuAction(
        tag: .delete,
        title: NSLocalizedString("Delete", comment: ""),
        symbol: "trash",
        isDestructive: true
    )

    static func groups(platform: Platform, deviceType: DeviceType) -> [SubMenuGroup] {
        let localFiles = NSLocalizedString("Local Files", comment: "")
        switch (platform, deviceType) {
        case (.ios, .physical):
            return [SubMenuGroup(actions: [copyName, copyUDID])]
        case (.ios, .virtual):
            return [
                SubMenuGroup(actions: [copyName, copyUDID]),
                SubMenuGroup(title: localFiles, actions: [uploadToFiles, openInFinder]),
                SubMenuGroup(actions: [shutdown, delete])
            ]
        case (.android, .physical):
            return [
                SubMenuGroup(actions: [copyName, copyID]),
                SubMenuGroup(actions: [toggleA11y, paste, logcat]),
                SubMenuGroup(title: localFiles, actions: [uploadToDownloads])
            ]
        case (.android, .virtual):
            return [
                SubMenuGroup(actions: [copyName, copyID]),
                SubMenuGroup(actions: [coldBoot, noAudio, toggleA11y, paste, logcat]),
                SubMenuGroup(title: localFiles, actions: [uploadToDownloads]),
                SubMenuGroup(actions: [shutdown, delete])
            ]
        }
    }
}
