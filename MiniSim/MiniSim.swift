//
//  MiniSim.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 26/01/2023.
//

import AppKit
import Settings
import SwiftUI
import UserNotifications

class MiniSim: NSObject {
    @objc let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

    private var menu: Menu?
    private var observers: [NSKeyValueObservation] = []
    private lazy var onboarding = Onboarding()

    private lazy var settingsController = SettingsWindowController(
        panes: [
            Settings.Pane(identifier: .preferences, title: "Preferences", toolbarIcon: .symbol("gear")) {
                Preferences()
            },
            Settings.Pane(identifier: .devices, title: "Devices", toolbarIcon: .symbol("iphone")) {
                Devices()
            },
            Settings.Pane(identifier: .commands, title: "Commands", toolbarIcon: .symbol("command")) {
                CustomCommands()
            },
            Settings.Pane(identifier: .about, title: "About", toolbarIcon: .symbol("info.circle")) {
                About()
            }
        ],
        style: .toolbarItems,
        animated: false
    )

    override init() {
        super.init()

        UserDefaults.standard.register(defaults: [
            UserDefaults.Keys.enableAndroidEmulators: true,
            UserDefaults.Keys.enableiOSSimulators: true,
            UserDefaults.Keys.preferedTerminal: Terminal.terminal.rawValue
        ])
        observers = [
            UserDefaults.standard.observe(\.isOnboardingFinished, options: .new) { _, _ in
                if UserDefaults.standard.isOnboardingFinished {
                    self.setup()
                    self.onboarding.showPopOver(button: self.statusItem.button)
                }
            },
            UserDefaults.standard.observe(\.menuImage, options: .new) { _, _ in
                self.setMenuImage()
            }
        ]
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(showSuccessCheckmark),
            name: .commandDidSucceed,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(refreshDevices),
            name: .devicesChanged,
            object: nil
        )

        setup()
        if UserDefaults.standard.bool(forKey: UserDefaults.Keys.showSettings) {
            showSettings()
        }
    }

    func open() {
        statusItem.button?.performClick(self)
    }

    static func showSuccessMessage(title: String, message: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = message
        UNUserNotificationCenter.current().add(
            UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        )
        NotificationCenter.default.post(name: .commandDidSucceed, object: nil)
    }

    private func showSettings() {
        settingsController.window?.delegate = self
        settingsController.show()
        settingsController.window?.orderFrontRegardless()
    }

    private func setup() {
        guard UserDefaults.standard.isOnboardingFinished else {
            onboarding.show()
            return
        }
        let menu = Menu(footerItems: MainMenuActions.allCases.map(mainMenuItem))
        self.menu = menu
        statusItem.menu = menu
        setMenuImage()
        menu.refreshDevices()
    }

    private func mainMenuItem(_ action: MainMenuActions) -> NSMenuItem {
        let item = NSMenuItem(
            title: action.title,
            action: #selector(menuItemAction),
            keyEquivalent: action.keyEquivalent
        )
        item.target = self
        item.tag = action.rawValue
        item.toolTip = action.title
        return item
    }

    private func setMenuImage() {
        statusItem.button?.toolTip = "MiniSim"
        statusItem.button?.image = MenuImage(rawValue: UserDefaults.standard.menuImage)?.image
    }

    @objc private func showSuccessCheckmark() {
        DispatchQueue.main.async {
            let image = NSImage(named: "success_action")
            image?.size = NSSize(width: 9, height: 15)
            image?.isTemplate = true
            self.statusItem.button?.image = image
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + .seconds(1)) {
            self.setMenuImage()
        }
    }

    @objc private func refreshDevices() {
        DispatchQueue.main.async {
            self.menu?.refreshDevices()
        }
    }

    @objc private func menuItemAction(_ sender: NSMenuItem) {
        switch MainMenuActions(rawValue: sender.tag) {
        case .preferences:
            showSettings()
        case .quit:
            NSApp.terminate(sender)
        case .clearDerivedData:
            clearDerivedData()
        case nil:
            break
        }
    }

    private func clearDerivedData() {
        guard NSAlert.showQuestionDialog(
            title: "Are you sure?",
            message: "This action will delete derived data from your computer."
        ) else {
            return
        }
        AppleUtils.clearDerivedData { amountCleared, error in
            if let error {
                NSAlert.showError(message: error.localizedDescription)
                return
            }
            Self.showSuccessMessage(
                title: "Derived data has been cleared!",
                message: "Removed \(amountCleared) of data"
            )
        }
    }
}

extension MiniSim: NSWindowDelegate {
    func windowDidBecomeKey(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
    }

    func windowWillClose(_ notification: Notification) {
        NSApplication.shared.setActivationPolicy(.accessory)
    }
}

private extension NSImage {
    static func symbol(_ name: String) -> NSImage {
        NSImage(systemSymbolName: name, accessibilityDescription: nil) ?? NSImage()
    }
}
