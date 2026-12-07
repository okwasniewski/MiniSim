//
//  NSAlert+showError.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 29/01/2023.
//

import AppKit

extension NSAlert {
    static func showError(message: String) {
        DispatchQueue.main.async {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = "MiniSim - " + String(message.prefix(300))
            alert.icon = NSImage(named: NSImage.cautionName)
            alert.runModal()
        }
    }

    static func showQuestionDialog(
        title: String,
        message: String,
        primaryButton: String = "OK",
        isDestructive: Bool = false
    ) -> Bool {
        showWarningDialog(
            title: title,
            message: message,
            primaryButton: primaryButton,
            secondaryButton: "Cancel",
            isDestructive: isDestructive
        ) == .alertFirstButtonReturn
    }

    static func showWarningDialog(
        title: String,
        message: String,
        primaryButton: String,
        secondaryButton: String?,
        isDestructive: Bool = false
    ) -> NSApplication.ModalResponse {
        Thread.runOnMain {
            let alert = NSAlert()
            alert.messageText = title
            alert.informativeText = message
            alert.alertStyle = .warning
            alert.addButton(withTitle: primaryButton).hasDestructiveAction = isDestructive
            if let secondaryButton {
                alert.addButton(withTitle: secondaryButton)
            }
            return alert.runModal()
        }
    }
}
