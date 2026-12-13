# DummyApp — SwiftUI Pagination Lab

A hands-on iOS development exercise using **SwiftUI, Swift 6, and strict concurrency**, powered by [DummyJSON](https://dummyjson.com/docs) sample data.

The app provides a product catalog with remote search, pagination, and navigation to product details. It explores how these behaviors fit together in an architecture organized by scene, with isolated responsibilities and dependencies that can be replaced in tests.

## Exercise goals

Build and evolve an application small enough to understand its complete flow while handling situations common to apps that consume APIs:

- Load data in pages and prefetch the next page while scrolling.
- Search the server without issuing a request for every keystroke.
- Handle cancellation, out-of-order responses, errors, and retries.
- Preserve the catalog when navigating to a product and back.
- Separate state, actions, data access, and navigation.
- Validate business rules and UI flows without relying on API availability.

Architectural decisions are part of the exercise. The code prioritizes descriptive methods, named private operations, and contracts at behavioral boundaries.

## What to explore

| Feature | Behavior |
| --- | --- |
| Catalog | Lists products with an image, category, price, and rating. |
| Infinite scroll | Requests the next page when the last five loaded items appear. |
| Manual loading | Provides a load-more button as an alternative to infinite scroll. |
| Search | Queries the search endpoint with a 350 ms debounce. |
| Refresh | Pull to refresh restarts the current query. |
| Details | Loads the product by ID in an independent request. |
| UI states | Presents loading, empty results, errors, and retry actions. |
| Inspector | Displays the last requested URL, total, page size, and next offset. |

The interface uses Portuguese text. Product content comes from the API in English, and prices are displayed in USD without currency conversion.

## Technologies and requirements

- **iOS 26 or later** to run the app on iPhone or iPad.
- **Xcode with the iOS 26 SDK or later**.
- **Swift 6**, with complete concurrency checking.
- **SwiftUI** and **Observation** for the interface and observable state.
- **Swift Concurrency** and **URLSession** for asynchronous operations and networking.
- **Swift Package Manager** for local modules.
- **Swift Testing** for unit tests and **XCTest/XCUITest** for UI tests.
- **DocC** for API documentation.

The project uses platform frameworks only and has no external package dependencies. Module unit tests can also run on macOS; the project's SwiftUI screens are specific to iOS.

## Running the app

1. Download or clone this repository.
2. Open [`DummyApp.xcodeproj`](DummyApp.xcodeproj) in Xcode.
3. Select the **DummyApp** scheme.
4. Choose a simulator running iOS 26 or later.
5. Run with **Product → Run**.

Normal execution queries the public DummyJSON API and requires an internet connection. No API key is required for the endpoints used. To run on a physical device, configure your signing team in the app target.

To build from the terminal:

```sh
xcodebuild build \
  -project DummyApp.xcodeproj \
  -scheme DummyApp \
  -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath DerivedData \
  CODE_SIGNING_ALLOWED=NO
```

The `xcodebuild` commands require the active developer directory to point to a complete Xcode installation. If necessary, set `DEVELOPER_DIR` to your installation's `Contents/Developer` directory when running these commands.

## Project structure

There are two local modules: **DummyCore** and **DummyPresentation**, configured in [`Package.swift`](Package.swift). Presentation folders are grouped by scene, keeping each feature's View, Store, Interactor, and dedicated components together.

```text
DummyApp/
├── App/
│   ├── DummyApp.swift                 # App entry point and dependency composition
│   └── UITesting/                     # Mock repository, available in Debug
├── Sources/
│   ├── Core/
│   │   ├── Models/                    # Products and paginated responses
│   │   ├── Networking/                # HTTP client and request construction
│   │   ├── Pagination/                # Controller, contract, state, and page attempts
│   │   ├── Repositories/              # Data contract and DummyJSON implementation
│   │   └── Documentation.docc/
│   └── Presentation/
│       ├── Scenes/
│       │   ├── Products/              # Catalog, search, and list components
│       │   ├── ProductDetail/         # Detail loading and presentation
│       │   └── RequestInspector/      # Request and pagination inspection
│       ├── Navigation/                # Routes, coordinator, flow, and factory
│       ├── Shared/                    # Components, presentation models, and styles
│       └── Documentation.docc/
├── Tests/
│   ├── DummyCoreTests/
│   └── DummyPresentationTests/        # Tests grouped by scene and navigation
├── UITests/                           # End-to-end interface flows
├── DummyApp.xcodeproj/
└── Package.swift
```

A scene can keep its dedicated components in `Components`. Elements used by several scenes belong in `Presentation/Shared`. The inspector only presents received data, so it does not need its own Store and Interactor.

### Responsibilities and data flow

```text
View ── actions ──> Interactor ── query ──> Repository ──> HTTPClient
 ↑                    │
 └── observes ── Store ←┘
                      │
                      └── Interactor consults the PaginationController
```

| Component | Responsibility |
| --- | --- |
| **View** | Presents state and forwards user actions. |
| **Store** | Holds the scene's observable state on the `MainActor`. |
| **Interactor** | Coordinates search, tasks, data access, and state publication. |
| **PaginationController** | Controls offsets, prefetching, the end of pagination, and concurrent attempts. |
| **Repository** | Queries products and decodes responses using an injected HTTP client. |
| **HTTPClient** | Executes GET requests and returns the response body and HTTP status. |
| **Coordinator** | Maintains the flow's stack of typed routes. |
| **Feature factory** | Creates and connects the dependencies for each scene. |

Stores use `@Observable` and `@MainActor`. Interactors are also isolated to the main actor. Models and snapshots that cross concurrency boundaries are `Sendable`.

Views receive read-only Store interfaces, while Interactors receive interfaces that allow state updates. Concrete composition happens in [`App/DummyApp.swift`](App/DummyApp.swift), using initializer injection. Each window maintains its own coordinator, and each detail destination receives an independent Store.

Suggested starting points for reading the code:

- [`ProductsInteractor`](Sources/Presentation/Scenes/Products/ProductsInteractor.swift): search and loading flow.
- [`PaginationController`](Sources/Core/Pagination/PaginationController.swift): independent pagination rules.
- [`ProductsStore`](Sources/Presentation/Scenes/Products/ProductsStore.swift): observable state storage.
- [`ProductsFeatureFactory`](Sources/Presentation/Navigation/ProductsFeatureFactory.swift): scene assembly.
- [`ProductsFlowView`](Sources/Presentation/Navigation/ProductsFlowView.swift): connects routes to destinations.

### Pagination

The catalog requests **20 products per page** using `limit` and `skip`. The controller reserves an attempt before a query starts, preventing concurrent loads within the same pagination session.

The offset advances by the **raw number of received items**, even when the Interactor discards products with duplicate IDs. An empty page or reaching the server-reported total ends loading. Failures and cancellations preserve the offset for retry.

Each attempt has an identity. Resetting pagination invalidates previous attempts, preventing an old completion from advancing the current page or releasing a new request in progress. The Store publishes a controller snapshot to present this metadata.

### Search and cancellation

Queries are normalized by trimming leading and trailing whitespace and newlines. The flow combines:

- **A cancellable 350 ms debounce** before searching for nonempty text.
- **Deduplication** of equivalent queries that are waiting, loading, already loaded, or in an error state.
- **Explicit cancellation** of search and page tasks when a new query starts.
- **Caller cancellation propagation**, using task handles and `withTaskCancellationHandler`.
- **Cancellation checks** before network access and after receiving the response.
- **Generation validation** before publishing data, errors, or completions from an earlier search.

Clearing the search loads the catalog without debounce. After a failure, retry is an explicit action. Cancellation does not appear as a UI error, and a cancelled query can be started again.

These protections reduce unnecessary requests and prevent stale responses from being displayed. Cancelling an already-sent request does not guarantee that processing stops on the server.

### Navigation and details

The coordinator maintains routes such as `.detail(productID:)`, carrying only the product identifier. `ProductsFlowView` connects this stack to `NavigationStack` and registers destinations with `navigationDestination(for:)`.

Details query their own endpoint and present independent loading, success, and failure states. When navigating back, the catalog keeps its Store, loaded results, and active query.

## API endpoints

| Operation | Endpoint |
| --- | --- |
| Paginated catalog | `GET /products?limit=20&skip=0` |
| Paginated search | `GET /products/search?q=phone&limit=20&skip=0` |
| Details | `GET /products/{id}` |

Base URL: `https://dummyjson.com`. See the [product documentation](https://dummyjson.com/docs/products) for available resources and response formats.

## Tests

### Unit tests

Run from the repository root:

```sh
swift test
```

Module tests use public interfaces, fakes, spies, and controlled responses without depending on the internet. They cover transport, pagination, deduplication, retries, prefetching, navigation, state isolation, debounce, and cancellation. Concurrency scenarios also exercise responses that arrive after a task has been cancelled.

The `SearchDelaying` interface allows tests to control the search delay without waiting for the actual 350 ms interval.

### UI tests

The shared **DummyApp** scheme includes the **DummyAppUITests** target. In Xcode, select a simulator and run **Product → Test**.

The flows validate:

- Selecting a product, loading its details, navigating back, and opening a different ID.
- Receiving a detail error, retrying, and returning to the catalog.
- Searching, opening details, returning with the filter preserved, and clearing the search.

The `--ui-testing` launch argument injects a mock Repository while keeping real Stores, Interactors, the pagination controller, and the coordinator. `--detail-fails-once` simulates an initial detail failure. This composition exists only in Debug and does not execute HTTP requests.

Assertions wait for elements by accessibility identifier, without `sleep` in the tests. The detail mock uses a two-second asynchronous delay to make loading observable and returns different content from the catalog to prove that the product was queried by ID.

To run from the terminal, list available simulators and replace `YOUR_SIMULATOR_ID` with your chosen identifier:

```sh
xcrun simctl list devices available

xcodebuild test \
  -project DummyApp.xcodeproj \
  -scheme DummyApp \
  -destination 'platform=iOS Simulator,id=YOUR_SIMULATOR_ID' \
  -derivedDataPath DerivedData \
  -parallel-testing-enabled NO \
  CODE_SIGNING_ALLOWED=NO
```

## DocC documentation

Core and Presentation APIs include documentation for Xcode's Quick Help, covering parameters, return values, errors, and preconditions where applicable. Views and style extensions are outside the scope of this API documentation.

The catalogs are located at:

- [`Sources/Core/Documentation.docc`](Sources/Core/Documentation.docc/DummyCore.md)
- [`Sources/Presentation/Documentation.docc`](Sources/Presentation/Documentation.docc/DummyPresentation.md)

Use **Product → Build Documentation** in Xcode to build and browse the module documentation.
