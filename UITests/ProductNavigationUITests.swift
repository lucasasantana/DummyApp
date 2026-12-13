import XCTest

@MainActor
final class ProductNavigationUITests: XCTestCase {
  func testSelectingProductLoadsItsDetailsAndReturnsToCatalog() {
    let app = launchApp()
    let firstProduct = app.buttons["product-row-101"]
    XCTAssertTrue(firstProduct.waitForExistence(timeout: 10))
    XCTAssertTrue(firstProduct.label.contains("Câmera do catálogo"))
    firstProduct.tap()

    XCTAssertTrue(
      app.descendants(matching: .any)["product-detail-loading"].waitForExistence(timeout: 5))
    let title = app.staticTexts["product-detail-title"]
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    XCTAssertEqual(title.label, "Câmera detalhada")
    XCTAssertEqual(
      app.staticTexts["product-detail-description"].label,
      "Descrição completa do produto 101, recebida do mock de detalhes.")
    XCTAssertFalse(app.descendants(matching: .any)["product-detail-loading"].exists)

    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(firstProduct.waitForExistence(timeout: 5))
    XCTAssertTrue(app.navigationBars["Explorar"].exists)
    XCTAssertFalse(title.exists)

    // A second ID proves that destination state is not reused from the first product.
    let secondProduct = app.buttons["product-row-202"]
    XCTAssertTrue(secondProduct.exists)
    secondProduct.tap()
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    XCTAssertEqual(title.label, "Fone detalhado")
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(firstProduct.waitForExistence(timeout: 5))
  }

  func testFailedDetailCanRetryAndReturnToCatalog() {
    let app = launchApp(failFirstDetail: true)
    let product = app.buttons["product-row-101"]
    XCTAssertTrue(product.waitForExistence(timeout: 10))
    product.tap()

    let retry = app.buttons["product-detail-retry"]
    XCTAssertTrue(retry.waitForExistence(timeout: 10))
    XCTAssertFalse(app.staticTexts["product-detail-title"].exists)
    retry.tap()

    let title = app.staticTexts["product-detail-title"]
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    XCTAssertEqual(title.label, "Câmera detalhada")
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(product.waitForExistence(timeout: 5))
  }

  func testRemoteSearchCanOpenDetailsPreserveResultsAndReturnToFullCatalog() {
    let app = launchApp()
    let camera = app.buttons["product-row-101"]
    let headphones = app.buttons["product-row-202"]
    XCTAssertTrue(camera.waitForExistence(timeout: 10))
    let searchField = app.searchFields.firstMatch
    XCTAssertTrue(searchField.waitForExistence(timeout: 5))
    searchField.tap()
    searchField.typeText(" Fone ")
    XCTAssertTrue(camera.waitForNonExistence(timeout: 10))
    XCTAssertTrue(headphones.waitForExistence(timeout: 5))
    headphones.tap()
    let title = app.staticTexts["product-detail-title"]
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    XCTAssertEqual(title.label, "Fone detalhado")
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(headphones.waitForExistence(timeout: 5))
    XCTAssertFalse(camera.exists)
    searchField.tap()
    searchField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 6))
    XCTAssertTrue(camera.waitForExistence(timeout: 10))
    XCTAssertTrue(headphones.exists)
  }

  private func launchApp(failFirstDetail: Bool = false) -> XCUIApplication {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["--ui-testing"]
    if failFirstDetail { app.launchArguments.append("--detail-fails-once") }
    app.launch()
    return app
  }
}
