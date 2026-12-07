//  MiniSim
//
//  Created by Oskar Kwaśniewski on 28/01/2023.
//

import KeyboardShortcuts
import LaunchAtLogin
import Settings
import SwiftUI

struct Preferences: View {
    @AppStorage(UserDefaults.Keys.menuImage) private var menuImage = MenuImage.iphone.rawValue
    @State private var preferredTerminal = Terminal.preferred

    var body: some View {
        Settings.Container(contentWidth: 400) {
            Settings.Section(title: "Icon:") {
                Picker("", selection: $menuImage) {
                    ForEach(MenuImage.allCases, id: \.self) { menuImage in
                        Image(nsImage: menuImage.image ?? NSImage())
                           .tag(menuImage.rawValue)
                    }
                }
                .fixedSize(horizontal: true, vertical: false)
                Text("The icon displayed in the Menu Bar.")
                    .descriptionText()
            }
            Settings.Section(title: "Preferred Terminal:") {
                  Picker("", selection: $preferredTerminal) {
                    ForEach(Terminal.allCases.filter(\.isAvailable), id: \.self) { terminal in
                      HStack {
                        Image(nsImage: terminal.appIcon)
                        Text(terminal.rawValue)
                      }
                      .tag(terminal)
                    }
                  }
                  .onChange(of: preferredTerminal) { terminal in
                      UserDefaults.standard.preferedTerminal = terminal.rawValue
                  }
                  Text("Users can choose their preferred terminal from the above supported terminal list")
                      .descriptionText()
            }
            Settings.Section(title: "Hotkey:") {
                KeyboardShortcuts.Recorder("", name: .toggleMiniSim)
                Text("Global shortcut to open the application \nDefault: ⌥⇧E")
                    .descriptionText()
            }
            Settings.Section(title: "Cache:") {
                Button("Clear cache") {
                    resetDefaults()
                }
                Text("This clears data saved in cache. \nFor example: developer tool paths.")
                    .descriptionText()
            }
            Settings.Section(title: "") {
                Divider()
                LaunchAtLogin.Toggle("Launch at login")
            }
        }
        .frame(minWidth: 650, minHeight: 450)
    }

    func resetDefaults() {
        let shouldReset = NSAlert.showQuestionDialog(
            title: "Are you sure?",
            message: "This will reset cache and quit the app."
        )
        if shouldReset {
            if let bundleIdentifier = Bundle.main.bundleIdentifier {
                UserDefaults.standard.removePersistentDomain(forName: bundleIdentifier)
            }
            NSApp.terminate(nil)
        }
    }
}
