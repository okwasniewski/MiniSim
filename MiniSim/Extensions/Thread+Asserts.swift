import Foundation

extension Thread {
  static func assertBackgroundThread() {
#if DEBUG
    precondition(!Thread.isMainThread, "On main thread")
#endif
  }

  /// Runs `work` synchronously on the main thread without deadlocking when already on it.
  static func runOnMain<T>(_ work: () throws -> T) rethrows -> T {
    if isMainThread {
      return try work()
    }
    return try DispatchQueue.main.sync(execute: work)
  }
}
