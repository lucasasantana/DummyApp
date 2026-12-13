#if DEBUG
  import DummyCore
  import Foundation

  /// Repository exclusively for UI tests, without HTTP transport or remote images.
  ///
  /// Detail data differs from the catalog to prove that the destination queried its ID.
  actor UITestProductRepository: ProductRepository {
    private let failFirstDetail: Bool
    private var detailAttempts = 0

    /// Configures the initial detail response for the retry scenario.
    /// - Parameter failFirstDetail: Whether the first detail request should fail.
    init(failFirstDetail: Bool) { self.failFirstDetail = failFirstDetail }

    func products(query: String, limit: Int, skip: Int) async throws -> ProductPage {
      let items = try [Self.product(id: 101, detail: false), Self.product(id: 202, detail: false)]
      let filtered =
        query.isEmpty ? items : items.filter { $0.title.localizedCaseInsensitiveContains(query) }
      return ProductPage(
        products: Array(filtered.dropFirst(skip).prefix(limit)), total: filtered.count, skip: skip,
        limit: limit)
    }

    func product(id: Int) async throws -> Product {
      detailAttempts += 1
      // Gives the UI an observable loading transition. Tests wait on elements, not sleeps.
      try await Task.sleep(for: .seconds(2))
      if failFirstDetail && detailAttempts == 1 { throw APIError.httpStatus(503) }
      guard [101, 202].contains(id) else { throw APIError.httpStatus(404) }
      return try Self.product(id: id, detail: true)
    }

    private static func product(id: Int, detail: Bool) throws -> Product {
      let name = id == 101 ? "Câmera" : "Fone"
      let object: [String: Any] = [
        "id": id,
        "title": detail
          ? (id == 101 ? "Câmera detalhada" : "Fone detalhado") : "\(name) do catálogo",
        "description": "Descrição completa do produto \(id), recebida do mock de detalhes.",
        "category": "electronics", "price": 199.90, "rating": 4.5, "stock": 7,
        "brand": "Dummy Lab",
        "thumbnail": URL(fileURLWithPath: "/ui-test-product.png").absoluteString,
      ]
      return try JSONDecoder().decode(
        Product.self, from: JSONSerialization.data(withJSONObject: object))
    }
  }
#endif
