//
//  UserDefaults+Configuration.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 05/02/2023.
//

import Foundation

extension UserDefaults {
    public enum Keys {
        static let parameters = "parameters"
        static let commands = "commands"
        static let androidHome = "androidHome"
        static let isOnboardingFinished = "isOnboardingFinished"
        static let enableiOSSimulators = "enableiOSSimulators"
        static let enableAndroidEmulators = "enableAndroidEmulators"
        static let preferedTerminal = "preferedTerminal"
        static let menuImage = "menuImage"
        // Never stored: passed as `-showSettings YES` to open Settings at launch.
        static let showSettings = "showSettings"
    }

    @objc public dynamic var androidHome: String? {
        get { string(forKey: Keys.androidHome) }
        set { set(newValue, forKey: Keys.androidHome) }
    }

    @objc public dynamic var isOnboardingFinished: Bool {
        get { bool(forKey: Keys.isOnboardingFinished) }
        set { set(newValue, forKey: Keys.isOnboardingFinished) }
    }

    @objc public dynamic var menuImage: String {
        get { string(forKey: Keys.menuImage) ?? "iphone" }
        set { set(newValue, forKey: Keys.menuImage) }
    }

    var parameters: [Parameter] {
        get { decoded(forKey: Keys.parameters) ?? [] }
        set { set(try? JSONEncoder().encode(newValue), forKey: Keys.parameters) }
    }

    var commands: [Command] {
        get { decoded(forKey: Keys.commands) ?? [] }
        set { set(try? JSONEncoder().encode(newValue), forKey: Keys.commands) }
    }

    public var enableiOSSimulators: Bool {
        get { bool(forKey: Keys.enableiOSSimulators) }
        set { set(newValue, forKey: Keys.enableiOSSimulators) }
    }

    public var enableAndroidEmulators: Bool {
        get { bool(forKey: Keys.enableAndroidEmulators) }
        set { set(newValue, forKey: Keys.enableAndroidEmulators) }
    }

    @objc public dynamic var preferedTerminal: String? {
        get { string(forKey: Keys.preferedTerminal) }
        set { set(newValue, forKey: Keys.preferedTerminal) }
    }

    private func decoded<T: Decodable>(forKey key: String) -> T? {
        data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
}
