//
//  Pasteboard+utils.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 07/02/2023.
//

import AppKit

extension NSPasteboard {
    func copyToPasteboard(text: String) {
        clearContents()
        setString(text, forType: .string)
    }
}
