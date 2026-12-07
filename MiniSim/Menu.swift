//
//  Menu.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 29/01/2023.
//

import AppKit
import KeyboardShortcuts

final class Menu: NSMenu {
    private static let maxKeyEquivalents = 10

    private let actionExecutor = ActionExecutor()
    private let footerItems: [NSMenuItem]
    private var devices: [Device] = []
    private var customCommands: [Command] = []

    init(footerItems: [NSMenuItem]) {
        self.footerItems = footerItems
        super.init(title: "MiniSim")
        delegate = self
        render()
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func refreshDevices() {
        let userDefaults = UserDefaults.standard
        var platforms: [Platform] = []
        if userDefaults.enableiOSSimulators {
            platforms.append(.ios)
        }
        if userDefaults.enableAndroidEmulators && userDefaults.androidHome != nil {
            platforms.append(.android)
        }

        DispatchQueue.global(qos: .userInitiated).async {
            let result = Result { try DeviceDiscovery.devices(platforms: platforms) }
            DispatchQueue.main.async {
                switch result {
                case .success(let devices):
                    self.update(devices: devices, customCommands: UserDefaults.standard.commands)
                case .failure(let error):
                    NSAlert.showError(message: error.localizedDescription)
                }
            }
        }
    }

    private func update(devices: [Device], customCommands: [Command]) {
        // Rebuilding items while the menu is open closes any open submenu, so skip no-op updates.
        guard devices != self.devices || customCommands != self.customCommands else {
            return
        }
        self.devices = devices
        self.customCommands = customCommands
        render()
    }

    private func render() {
        var items: [NSMenuItem] = []
        var keyEquivalentIndex: [Platform: Int] = [:]

        for section in DeviceListSection.allCases {
            let sectionDevices = devices.filter(section.contains).sorted { $0.name < $1.name }
            guard !sectionDevices.isEmpty else {
                continue
            }
            items.append(.header(section.title))
            for device in sectionDevices {
                let index = keyEquivalentIndex[device.platform, default: 0]
                keyEquivalentIndex[device.platform] = index + 1
                items.append(deviceItem(for: device, keyEquivalent: index < Self.maxKeyEquivalents ? "\(index)" : ""))
            }
            items.append(.separator())
        }

        self.items = items + footerItems
    }

    private func deviceItem(for device: Device, keyEquivalent: String) -> NSMenuItem {
        let item = NSMenuItem(
            title: device.displayName,
            action: #selector(deviceItemClick),
            keyEquivalent: keyEquivalent
        )
        item.target = self
        item.keyEquivalentModifierMask = device.platform == .android ? .option : .command
        item.image = NSImage(systemSymbolName: device.iconName, accessibilityDescription: device.displayName)
        item.state = device.booted ? .on : .off
        item.representedObject = device
        item.submenu = submenu(for: device)
        return item
    }

    func submenu(for device: Device) -> NSMenu {
        let customActions = customCommands
            .filter { $0.platform == device.platform }
            .map(SubMenuAction.init(command:))
        let groups = SubMenuItems.groups(platform: device.platform, deviceType: device.type)
            + [SubMenuGroup(actions: customActions)]

        let submenu = NSMenu()
        for group in groups {
            let actions = group.actions.filter { $0.isVisible(deviceBooted: device.booted) }
            guard !actions.isEmpty else {
                continue
            }
            if !submenu.items.isEmpty {
                submenu.addItem(.separator())
            }
            if let title = group.title {
                submenu.addItem(.header(title))
            }
            for action in actions {
                let item = NSMenuItem(title: action.title, action: #selector(subMenuClick), keyEquivalent: "")
                item.target = self
                item.tag = action.tag.rawValue
                item.image = NSImage(systemSymbolName: action.symbol, accessibilityDescription: action.title)
                item.toolTip = action.toolTip ?? action.title
                item.representedObject = device
                if action.isDestructive {
                    item.attributedTitle = NSAttributedString(
                        string: action.title,
                        attributes: [.font: NSFont.menuFont(ofSize: 0), .foregroundColor: NSColor.systemRed]
                    )
                    item.image = item.image?.withSymbolConfiguration(.init(paletteColors: [.systemRed]))
                }
                submenu.addItem(item)
            }
        }
        return submenu
    }

    @objc private func deviceItemClick(_ sender: NSMenuItem) {
        guard let device = sender.representedObject as? Device, device.type == .virtual else {
            return
        }
        device.launchOrFocus()
    }

    @objc private func subMenuClick(_ sender: NSMenuItem) {
        guard let tag = SubMenuItems.Tags(rawValue: sender.tag),
              let device = sender.representedObject as? Device else {
            return
        }
        actionExecutor.execute(
            device: device,
            commandTag: tag,
            itemName: sender.title,
            skipConfirmation: NSEvent.modifierFlags.contains(.shift)
        )
    }
}

extension Menu: NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {
        NotificationCenter.default.post(name: .menuWillOpen, object: nil)
        refreshDevices()
        KeyboardShortcuts.disable(.toggleMiniSim)
    }

    func menuDidClose(_ menu: NSMenu) {
        KeyboardShortcuts.enable(.toggleMiniSim)
    }
}

private extension NSMenuItem {
    static func header(_ title: String) -> NSMenuItem {
        if #available(macOS 14.0, *) {
            return .sectionHeader(title: title)
        }
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
