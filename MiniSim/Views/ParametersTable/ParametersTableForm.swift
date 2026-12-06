//
//  ParametersTableForm.swift
//  MiniSim
//
//  Created by Jan Jaworski on 27/10/2023.
//

import CodeEditor
import SwiftUI

struct ParametersTableForm: View {
    var parameter: Parameter?
    var allParameters: [Parameter]
    var onSubmit: (Parameter) -> Void

    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme

    @StateObject private var viewModel = ViewModel()

    var body: some View {
        Form {
            TextField("Title", text: $viewModel.title)
            HStack(alignment: .top) {
                CodeEditor(
                    source: $viewModel.command,
                    language: .bash,
                    theme: colorScheme == .dark ? .atelierSavannaDark : .atelierSavannaLight,
                    flags: [.selectable, .editable, .smartIndent]
                )
                .cornerRadius(6)
            }
            Toggle("Enabled", isOn: $viewModel.enabled)
            .help("Determines if command is enabled.")
            .toggleStyle(.switch)

            HStack {
                Button("Cancel") {
                    dismiss()
                }
                Spacer()
                Button(parameter != nil ? "Update" : "Add") {
                    onSubmit(viewModel.result)
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.disableForm)
                .keyboardShortcut("s", modifiers: .command)
            }
            .padding(.top)
        }
        .padding()
        .frame(minWidth: 550, minHeight: 250)
        .onAppear {
            viewModel.load(parameter, allParameters: allParameters)
        }
    }
}
