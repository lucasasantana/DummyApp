import Foundation

/// Identifies a loading attempt and the parameters reserved by the controller.
public struct PaginationRequest: Equatable, Sendable {
  /// Unique attempt identity used to reject stale completions.
  public let id: UUID
  /// Number of requested items.
  public let pageSize: Int
  /// Offset reserved for this attempt.
  public let offset: Int

  /// Creates an attempt with a new identity.
  /// - Parameters:
  ///   - pageSize: Positive page size.
  ///   - offset: Nonnegative request offset.
  /// - Precondition: `pageSize > 0` and `offset >= 0`.
  public init(pageSize: Int, offset: Int) {
    precondition(pageSize > 0 && offset >= 0)
    id = UUID()
    self.pageSize = pageSize
    self.offset = offset
  }
}
