# ``DummyPresentation``

State, actions, and scene composition for the product flow.

## Overview

The Store holds observable state, while the Interactor executes actions, queries
the repository, and publishes transitions. Both are isolated to the main actor.
Contracts distinguish state reading from state updates, allowing implementations
to be replaced with fakes and spies in tests.

The catalog controls pagination, debounce, and stale responses through query
generations. Details maintain independent state for each destination. The
coordinator stores routes, and the factory connects each scene's dependencies.

This documentation describes behavior and state APIs. Views do not receive
documentation comments and are not included in the topics below.

## Topics

### Catalog scene

- ``ProductsInteracting``
- ``ProductsInteractor``
- ``ProductsStateReading``
- ``ProductsStateStoring``
- ``ProductsStore``
- ``ProductsViewState``
- ``ProductsFeature``
- ``LoadingMode``

### Testable debounce

- ``SearchDelaying``
- ``SearchDelay``

### Detail scene

- ``ProductDetailInteracting``
- ``ProductDetailInteractor``
- ``ProductDetailStateReading``
- ``ProductDetailStateStoring``
- ``ProductDetailStore``
- ``ProductDetailState``
- ``ProductDetailFeature``

### Navigation and composition

- ``ProductsRoute``
- ``ProductsCoordinating``
- ``ProductsCoordinator``
- ``ProductsFeatureBuilding``
- ``ProductsFeatureFactory``

### Presentation data

- ``ProductViewData``
