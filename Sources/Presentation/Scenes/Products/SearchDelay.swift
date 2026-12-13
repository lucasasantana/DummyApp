import Foundation

/// Debounce wait that can be replaced with a controlled delay in tests.
public protocol SearchDelaying: Sendable {
  /// Waits for the debounce interval.
  ///
  /// - Throws: `CancellationError` if the wait is cancelled, or an error from the injected implementation.
  func wait() async throws
}

/// Production debounce strategy that suspends the task for 350 milliseconds.
public struct SearchDelay: SearchDelaying {
  /// Creates the default search delay.
  public init() {}
  /// Waits for the debounce interval.
  ///
  /// - Throws: `CancellationError` if the wait is cancelled, or an error from the injected implementation.
  public func wait() async throws { try await Task.sleep(for: .milliseconds(350)) }
}
