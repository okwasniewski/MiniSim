//
//  Terminal.swift
//  MiniSim
//
//  Created by Gokulakrishnan Subramaniyan on 26/11/23.
//

import AppKit

enum Terminal: String, CaseIterable {
    case terminal = "Terminal"
    case iterm = "iTerm"
    case wezterm = "WezTerm"

    static var preferred: Terminal {
        UserDefaults.standard.preferedTerminal.flatMap(Terminal.init(rawValue:)) ?? .terminal
    }

    var bundleIdentifier: String {
        switch self {
        case .terminal:
            return "com.apple.Terminal"
        case .iterm:
            return "com.googlecode.iterm2"
        case .wezterm:
            return "com.github.wez.wezterm"
        }
    }

    var isAvailable: Bool {
        applicationURL != nil
    }

    var appIcon: NSImage {
        let appIcon = NSWorkspace.shared.icon(forFile: applicationURL?.path ?? "")
        appIcon.size = NSSize(width: 18, height: 18)
        return appIcon
    }

    private var applicationURL: URL? {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier)
    }

    func launch(command: String) throws {
        try Shell().execute(command: "/usr/bin/osascript", arguments: ["-e", launchScript(command: command)])
    }

    private func launchScript(command: String) -> String {
        switch self {
        case .terminal:
            return """
                tell app "Terminal"
                    activate
                    do script "\(command)"
                end tell
                """
        case .iterm:
            return """
                tell app "iTerm"
                    set newWindow to (create window with default profile)
                    tell current session of newWindow
                        write text "\(command)"
                    end tell
                end tell
                """
        case .wezterm:
            return """
                tell application "wezterm" to activate
                do shell script "/Applications/WezTerm.app/Contents/MacOS/wezterm cli spawn \(command)"
                """
        }
    }
}
