import AppKit
import OSLog

enum UploadMissingScope {
  case singleSelection
  case multipleSelection
  case directoryContents
}

enum UploadMissingDecision {
  case cancel
  case ignore
}

struct UploadMissingContext {
  let url: URL
  let scope: UploadMissingScope
  let destinationLabel: String
}

struct UploadFileReference {
  let sourceURL: URL
  /// Name of the selected folder the file was found in, nil for directly selected files.
  var rootDirectoryName: String?
  var relativeDirectoryComponents: [String] = []

  /// Path of the file relative to the upload destination.
  var destinationComponents: [String] {
    [rootDirectoryName].compactMap { $0 } + relativeDirectoryComponents + [sourceURL.lastPathComponent]
  }
}

struct UploadProcessingResult {
  var uploadedCount = 0
  var firstUploadedItemName: String?
  var canceled = false

  /// What was uploaded, for the success message. Nil when nothing was or the user canceled.
  var summary: String? {
    guard !canceled, uploadedCount > 0 else {
      return nil
    }
    return uploadedCount == 1 ? firstUploadedItemName : "\(uploadedCount) items"
  }
}

enum UploadHelpers {
  private static let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "MiniSim", category: "Upload")

  static func pickUploadItems(destinationLabel: String) -> [URL] {
    Thread.runOnMain {
      let panel = NSOpenPanel()
      NSApp.activate(ignoringOtherApps: true)
      panel.allowsMultipleSelection = true
      panel.canChooseFiles = true
      panel.canChooseDirectories = true
      panel.prompt = "Upload"
      panel.message = "Choose files or folders to upload to \(destinationLabel)."
      return panel.runModal() == .OK ? panel.urls : []
    }
  }

  static func processUploadItems(
    selectedUrls: [URL],
    destinationLabel: String,
    missingItemHandler: (UploadMissingContext) -> UploadMissingDecision = promptForMissingItem,
    directoryStartHandler: ((URL) throws -> Void)? = nil,
    fileHandler: (UploadFileReference) throws -> Void
  ) throws -> UploadProcessingResult {
    let urls = selectedUrls.filter { $0.lastPathComponent != ".DS_Store" }
    var result = UploadProcessingResult()
    var ignoreAllMissing = false

    func shouldSkipMissing(_ url: URL, scope: UploadMissingScope) -> Bool {
      logger.warning("Upload source missing: \(url.path, privacy: .public)")
      if ignoreAllMissing {
        return true
      }
      let context = UploadMissingContext(url: url, scope: scope, destinationLabel: destinationLabel)
      let decision = missingItemHandler(context)
      ignoreAllMissing = decision == .ignore && scope != .singleSelection
      return decision == .ignore
    }

    func upload(_ file: UploadFileReference) throws {
      try fileHandler(file)
      result.uploadedCount += 1
      result.firstUploadedItemName = result.firstUploadedItemName ?? file.sourceURL.lastPathComponent
    }

    for url in urls {
      var isDirectory: ObjCBool = false
      if !FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) {
        result.canceled = !shouldSkipMissing(url, scope: urls.count == 1 ? .singleSelection : .multipleSelection)
      } else if isDirectory.boolValue {
        try directoryStartHandler?(url)
        result.canceled = try uploadDirectory(url, shouldSkipMissing: shouldSkipMissing, upload: upload)
      } else {
        try upload(UploadFileReference(sourceURL: url))
      }
      if result.canceled {
        break
      }
    }
    return result
  }

  static func promptForMissingItem(_ context: UploadMissingContext) -> UploadMissingDecision {
    let path = context.url.path
    if context.scope == .singleSelection {
      _ = NSAlert.showWarningDialog(
        title: "File not found",
        message: "Selected item could not be found:\n\(path)\nUpload canceled.",
        primaryButton: "Cancel",
        secondaryButton: nil
      )
      return .cancel
    }
    let response = NSAlert.showWarningDialog(
      title: "File not found",
      message: """
        Missing item while uploading to \(context.destinationLabel):
        \(path)
        Ignore and Continue will skip this item.
        """,
      primaryButton: "Cancel",
      secondaryButton: "Ignore and Continue"
    )
    return response == .alertSecondButtonReturn ? .ignore : .cancel
  }

  /// Uploads every regular file under `directoryURL`. Returns true when the user canceled.
  private static func uploadDirectory(
    _ directoryURL: URL,
    shouldSkipMissing: (URL, UploadMissingScope) -> Bool,
    upload: (UploadFileReference) throws -> Void
  ) throws -> Bool {
    let rootPath = directoryURL.standardizedFileURL.path
    let rootPrefix = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
    guard let enumerator = FileManager.default.enumerator(
      at: directoryURL,
      includingPropertiesForKeys: [.isRegularFileKey],
      errorHandler: { url, error in
        logger.error(
          "Upload enumeration error at \(url.path, privacy: .public): \(error.localizedDescription, privacy: .public)"
        )
        return true
      }
    ) else {
      logger.warning("Upload directory enumerator missing for \(directoryURL.path, privacy: .public)")
      return false
    }

    for case let fileURL as URL in enumerator where fileURL.lastPathComponent != ".DS_Store" {
      let isRegularFile: Bool
      do {
        isRegularFile = try fileURL.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true
      } catch {
        logger.warning(
          "Upload source unreadable: \(fileURL.path, privacy: .public) \(error.localizedDescription, privacy: .public)"
        )
        if shouldSkipMissing(fileURL, .directoryContents) {
          continue
        }
        return true
      }

      let filePath = fileURL.standardizedFileURL.path
      guard isRegularFile, filePath.hasPrefix(rootPrefix) else {
        continue
      }
      let relativeComponents = filePath.dropFirst(rootPrefix.count).split(separator: "/").map(String.init)
      try upload(UploadFileReference(
        sourceURL: fileURL,
        rootDirectoryName: directoryURL.lastPathComponent,
        relativeDirectoryComponents: Array(relativeComponents.dropLast())
      ))
    }
    return false
  }
}
