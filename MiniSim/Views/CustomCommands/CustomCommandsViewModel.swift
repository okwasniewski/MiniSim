//
//  CustomCommandsViewModel.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 15/05/2023.
//

import Foundation

extension CustomCommands {
    class ViewModel: ObservableObject {
        @Published var commands = UserDefaults.standard.commands {
            didSet { UserDefaults.standard.commands = commands }
        }
        @Published var selectedPlatform = Platform.android
        @Published var showForm = false
        @Published var selection: Command.ID?

        var selectedCommand: Command? {
            commands.first { $0.id == selection }
        }

        var filteredCommands: [Command] {
            commands.filter { $0.platform == selectedPlatform }
        }

        func deleteCommands(item: Command.ID?) {
            commands.removeAll { $0.id == item }
        }

        func handleForm(command: Command) {
            if let index = commands.firstIndex(where: { $0.id == command.id }) {
                commands[index] = command
            } else {
                commands.append(command)
            }
            showForm = false
        }
    }
}
