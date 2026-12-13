import DummyPresentation
import Testing

@Test @MainActor func coordinatorPushBackAndRoot() {
  let coordinator: any ProductsCoordinating = ProductsCoordinator()
  coordinator.showProduct(id: 1)
  coordinator.showProduct(id: 2)
  #expect(coordinator.path == [.detail(productID: 1), .detail(productID: 2)])
  coordinator.path.removeLast()  // Same binding mutation as the system Back gesture.
  #expect(coordinator.path == [.detail(productID: 1)])
  coordinator.popToRoot()
  #expect(coordinator.path.isEmpty)
}
