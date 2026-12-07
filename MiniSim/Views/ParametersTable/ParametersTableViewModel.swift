//
//  ParametersTableViewModel.swift
//  MiniSim
//
//  Created by Jan Jaworski on 27/10/2023.
//

import Foundation

extension ParametersTable {
    class ViewModel: ObservableObject {
        @Published var parameters = UserDefaults.standard.parameters {
            didSet { UserDefaults.standard.parameters = parameters }
        }
        @Published var showForm = false
        @Published var selection: Parameter.ID?

        var selectedParameter: Parameter? {
            parameters.first { $0.id == selection }
        }

        func deleteParameter(item: Parameter.ID?) {
            parameters.removeAll { $0.id == item }
        }

        func toggleEnabled(item: Parameter.ID?) {
            if let index = parameters.firstIndex(where: { $0.id == item }) {
                parameters[index].enabled.toggle()
            }
        }

        func handleForm(parameter: Parameter) {
            if let index = parameters.firstIndex(where: { $0.id == parameter.id }) {
                parameters[index] = parameter
            } else {
                parameters.append(parameter)
            }
            showForm = false
        }
    }
}
