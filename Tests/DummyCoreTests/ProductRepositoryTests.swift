import DummyCore
import Foundation
import Testing

private actor HTTPSpy: HTTPClient {
  let response: HTTPResult
  var urls: [URL] = []
  init(data: Data, status: Int = 200) { response = HTTPResult(data: data, statusCode: status) }
  func get(_ url: URL) async throws -> HTTPResult {
    urls.append(url)
    return response
  }
}

@Test func repositoryLoadsDetailByID() async throws {
  let data = Data(
    """
    {"id":42,"title":"Remote detail","description":"Example","category":"test","price":10,"rating":4,"stock":1,"thumbnail":"https://example.com/image.png"}
    """.utf8)
  let client = HTTPSpy(data: data)
  let product = try await DummyJSONRepository(client: client).product(id: 42)
  #expect(product.id == 42)
  #expect(product.title == "Remote detail")
  #expect(await client.urls.map(\.path) == ["/products/42"])
}

@Test func repositoryRejectsHTTPErrorBeforeDecoding() async {
  let repository = DummyJSONRepository(client: HTTPSpy(data: Data(), status: 404))
  do {
    _ = try await repository.product(id: 1)
    Issue.record("Expected HTTP failure")
  } catch APIError.httpStatus(let status) { #expect(status == 404) } catch {
    Issue.record("Unexpected error: \(error)")
  }
}
