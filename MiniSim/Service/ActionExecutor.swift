import AppKit

final class ActionExecutor {
  private let queue: DispatchQueue

  init(queue: DispatchQueue = DispatchQueue(label: "com.MiniSim.ActionExecutor")) {
    self.queue = queue
  }

  func execute(
    device: Device,
    commandTag: SubMenuItems.Tags,
    itemName: String,
    skipConfirmation: Bool = false
  ) {
    if commandTag == .delete && !skipConfirmation && !NSAlert.showQuestionDialog(
      title: "Are you sure?",
      message: "Are you sure you want to delete this device?",
      primaryButton: "Delete",
      isDestructive: true
    ) {
      return
    }

    queue.async {
      do {
        try Self.perform(commandTag, on: device, itemName: itemName)
      } catch {
        NSAlert.showError(message: error.localizedDescription)
      }
    }
  }

  // swiftlint:disable:next cyclomatic_complexity
  static func perform(_ tag: SubMenuItems.Tags, on device: Device, itemName: String) throws {
    switch (tag, device.platform) {
    case (.copyName, _):
      NSPasteboard.general.copyToPasteboard(text: device.name)
      MiniSim.showSuccessMessage(title: "Device name copied to clipboard!", message: device.name)
    case (.copyID, _):
      guard let identifier = device.identifier else {
        return
      }
      NSPasteboard.general.copyToPasteboard(text: identifier)
      MiniSim.showSuccessMessage(title: "Device ID copied to clipboard!", message: identifier)
    case (.coldBoot, _):
      try device.launch(additionalArgs: ["-no-snapshot"])
    case (.noAudio, .android):
      try device.launch(additionalArgs: ["-no-audio"])
    case (.toggleA11y, .android):
      if let identifier = device.identifier {
        ADB.toggleAccesibility(deviceId: identifier)
      }
    case (.paste, .android):
      if let text = NSPasteboard.general.string(forType: .string) {
        try ADB.sendText(device: device, text: text)
      }
    case (.logcat, .android):
      try ADB.launchLogCat(device: device)
    case (.upload, .android):
      try AndroidFiles.upload(to: device)
    case (.upload, .ios):
      try SimulatorFiles.upload(to: device)
    case (.localFiles, .ios):
      try SimulatorFiles.open(device)
    case (.delete, _):
      try device.delete()
      MiniSim.showSuccessMessage(title: "Device deleted!", message: device.name)
      NotificationCenter.default.post(name: .devicesChanged, object: nil)
    case (.shutdown, _):
      guard device.type == .virtual else {
        throw DeviceError.unsupportedAction
      }
      try device.shutdown()
      MiniSim.showSuccessMessage(title: "Device shut down!", message: device.name)
      NotificationCenter.default.post(name: .devicesChanged, object: nil)
    case (.customCommand, _):
      if let command = CustomCommandService.getCustomCommand(platform: device.platform, commandName: itemName) {
        try CustomCommandService.runCustomCommand(device, command: command)
      }
    case (.noAudio, .ios), (.toggleA11y, .ios), (.paste, .ios), (.logcat, .ios), (.localFiles, .android):
      throw DeviceError.unsupportedAction
    }
  }
}
