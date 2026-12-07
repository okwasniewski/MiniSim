//
//  CustomCommandFormViewModel.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/05/2023.
//

import Foundation

extension CustomCommandForm {
    class ViewModel: ObservableObject {
        @Published var commandName = ""
        @Published var command = ""
        @Published var needsBootedDevice = false
        @Published var bootsDevice = false
        @Published var platform = Platform.android
        @Published var icon = "info"
        @Published var iconPickerPresented = false

        private var id = UUID()
        private var takenNames: Set<String> = []

        var availableVariables: [Variables] {
            var variables = Variables.common + (platform == .ios ? Variables.ios : Variables.android)
            if needsBootedDevice && platform == .android {
                variables.append(.adbId)
            }
            return variables
        }

        var disableForm: Bool {
            commandName.isEmpty || command.isEmpty || takenNames.contains(commandName.lowercased())
        }

        var result: Command {
            Command(
                id: id,
                name: commandName,
                command: command,
                icon: icon,
                platform: platform,
                needBootedDevice: needsBootedDevice,
                bootsDevice: bootsDevice
            )
        }

        func load(_ existing: Command?, allCommands: [Command]) {
            takenNames = Set(allCommands.filter { $0.id != existing?.id }.map { $0.name.lowercased() })
            guard let existing else {
                return
            }
            id = existing.id
            commandName = existing.name
            command = existing.command
            needsBootedDevice = existing.needBootedDevice
            bootsDevice = existing.bootsDevice ?? false
            platform = existing.platform
            icon = existing.icon
        }
    }
}
