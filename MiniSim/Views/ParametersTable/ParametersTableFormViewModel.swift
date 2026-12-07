//
//  ParametersTableFormViewModel.swift
//  MiniSim
//
//  Created by Jan Jaworski on 27/10/2023.
//

import Foundation

extension ParametersTableForm {
    class ViewModel: ObservableObject {
        @Published var title = ""
        @Published var command = ""
        @Published var enabled = true

        private var id = UUID()
        private var takenTitles: Set<String> = []

        var disableForm: Bool {
            title.isEmpty || command.isEmpty || takenTitles.contains(title.lowercased())
        }

        var result: Parameter {
            Parameter(id: id, title: title, command: command, enabled: enabled)
        }

        func load(_ existing: Parameter?, allParameters: [Parameter]) {
            takenTitles = Set(allParameters.filter { $0.id != existing?.id }.map { $0.title.lowercased() })
            guard let existing else {
                return
            }
            id = existing.id
            title = existing.title
            command = existing.command
            enabled = existing.enabled
        }
    }
}
