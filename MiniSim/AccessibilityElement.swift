//
//  AccessibilityElement.swift
//  MiniSim
//
//  Created by Oskar Kwaśniewski on 03/03/2023.
//

import AppKit

class AccessibilityElement {
    static var shell: ShellProtocol = Shell()

    private let underlyingElement: AXUIElement

    init(_ axUIElement: AXUIElement) {
        self.underlyingElement = axUIElement
    }

    @discardableResult func performAction(key: String) -> AXError {
        AXUIElementPerformAction(underlyingElement, key as CFString)
    }

    func attribute<T>(key: NSAccessibility.Attribute, type: T.Type) -> T? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(underlyingElement, key as CFString, &value) == .success else {
            return nil
        }
        return value as? T
    }

    static func forceFocus(pid: pid_t) {
        DispatchQueue.global(qos: .userInitiated).async {
            let script = """
                    osascript -e 'tell application "System Events"
                        set frontmost of every process whose unix id is \(pid) to true
                    end tell'
                    """
            _ = try? shell.execute(command: script)
        }
    }

    static func hasA11yAccess(prompt: Bool = true) -> Bool {
        let checkOptPrompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue()
        let options = [checkOptPrompt: prompt]
        return AXIsProcessTrustedWithOptions(options as CFDictionary?)
    }

    static func allWindowsForPID(_ pid: pid_t) -> [AccessibilityElement] {
        let app = AccessibilityElement(AXUIElementCreateApplication(pid))
        return app.attribute(key: .windows, type: [AXUIElement].self)?.map(AccessibilityElement.init) ?? []
    }
}
