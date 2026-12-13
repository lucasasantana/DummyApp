import DummyCore
import Foundation
import Testing

@Test func requestEncodesSearchAndPagination() throws {
  let url = DummyJSONRepository.requestURL(query: "phone & case", limit: 20, skip: 40)
  let components = try #require(URLComponents(url: url, resolvingAgainstBaseURL: false))
  #expect(components.path == "/products/search")
  #expect(components.queryItems?.first(where: { $0.name == "q" })?.value == "phone & case")
  #expect(components.queryItems?.first(where: { $0.name == "skip" })?.value == "40")
  #expect(DummyJSONRepository.requestURL(query: "", limit: 20, skip: 0).path == "/products")
}

@Test func requestNormalizesWhitespaceBeforeChoosingEndpoint() {
  let request = ProductsRequest(query: " \n ", limit: 20, skip: 0)
  #expect(request.query.isEmpty)
  #expect(request.url.path == "/products")
}
