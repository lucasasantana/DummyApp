import DummyCore
import Testing

@Test @MainActor func requestsSequentialOffsetsWithoutSkippingPages() throws {
  let controller = PaginationController(pageSize: 20)
  let firstRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(firstRequest.offset == 0)
  #expect(firstRequest.pageSize == 20)
  #expect(
    controller.completeLoadingPage(
      firstRequest, receivedItemsCount: 20, totalItems: 60, responseOffset: 0))
  let secondRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(secondRequest.offset == 20)
  #expect(
    controller.completeLoadingPage(
      secondRequest, receivedItemsCount: 20, totalItems: 60, responseOffset: 20))
  let thirdRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(thirdRequest.offset == 40)
  #expect(
    controller.completeLoadingPage(
      thirdRequest, receivedItemsCount: 20, totalItems: 60, responseOffset: 40))
  #expect(!controller.state.canLoadMorePages)
  #expect(controller.beginLoadingNextPageIfAvailable() == nil)
}

@Test @MainActor func failedOrCancelledAttemptKeepsOffsetAndAllowsRetry() throws {
  let controller = PaginationController(pageSize: 20)
  let firstRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  controller.finishLoadingPageWithoutAdvancing(firstRequest)
  let retryRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(retryRequest.offset == firstRequest.offset)
  #expect(retryRequest.id != firstRequest.id)
  #expect(controller.state.isLoadingPage)
}

@Test @MainActor func preventsConcurrentRequestsAndIgnoresRepeatedCompletion() throws {
  let controller = PaginationController()
  let request = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(controller.beginLoadingNextPageIfAvailable() == nil)
  #expect(
    controller.completeLoadingPage(
      request, receivedItemsCount: 20, totalItems: 40, responseOffset: 0))
  #expect(
    !controller.completeLoadingPage(
      request, receivedItemsCount: 20, totalItems: 40, responseOffset: 0))
  #expect(controller.state.nextOffset == 20)
}

@Test @MainActor func emptyPageEndsPaginationEvenWhenServerReportsMoreResults() throws {
  let controller = PaginationController()
  let request = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(
    controller.completeLoadingPage(
      request, receivedItemsCount: 0, totalItems: 100, responseOffset: 0))
  #expect(controller.state.hasLoadedPage)
  #expect(!controller.state.canLoadMorePages)
  #expect(!controller.state.isLoadingPage)
}

@Test @MainActor func advancesByReceivedCountInsteadOfConfiguredPageSize() throws {
  let controller = PaginationController(pageSize: 20)
  let request = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(
    controller.completeLoadingPage(
      request, receivedItemsCount: 7, totalItems: 100, responseOffset: 0))
  #expect(controller.beginLoadingNextPageIfAvailable()?.offset == 7)
}

@Test @MainActor func resettingInvalidatesOldAttemptWithoutReleasingNewAttempt() throws {
  let controller = PaginationController()
  let oldRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  controller.resetPagination()
  let newRequest = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(newRequest.offset == 0)
  #expect(
    !controller.completeLoadingPage(
      oldRequest, receivedItemsCount: 20, totalItems: 100, responseOffset: 0))
  controller.finishLoadingPageWithoutAdvancing(oldRequest)
  #expect(controller.state.isLoadingPage)
  #expect(controller.beginLoadingNextPageIfAvailable() == nil)
  #expect(
    controller.completeLoadingPage(
      newRequest, receivedItemsCount: 3, totalItems: 3, responseOffset: 0))
  #expect(controller.state.totalItems == 3)
}

@Test @MainActor func prefetchUsesConfiguredDistanceAndValidItemIndices() throws {
  let controller = PaginationController(prefetchItemCount: 5)
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: 0, loadedItemsCount: 0))
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: -1, loadedItemsCount: 20))
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: 14, loadedItemsCount: 20))
  #expect(controller.shouldPrefetchNextPage(visibleItemIndex: 15, loadedItemsCount: 20))
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: 20, loadedItemsCount: 20))
  let request = try #require(controller.beginLoadingNextPageIfAvailable())
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: 19, loadedItemsCount: 20))
  #expect(
    controller.completeLoadingPage(
      request, receivedItemsCount: 20, totalItems: 20, responseOffset: 0))
  #expect(!controller.shouldPrefetchNextPage(visibleItemIndex: 19, loadedItemsCount: 20))
}
