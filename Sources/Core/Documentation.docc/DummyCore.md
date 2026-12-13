# ``DummyCore``

Models, data contracts, and HTTP transport for DummyApp.

## Overview

The module provides immutable values and `Sendable` contracts. The repository
receives an HTTP client through dependency injection, allowing tests without
network access or a concrete session. The client executes GET requests; the
repository validates status codes and decodes JSON.

## Topics

### Products and pagination

- ``Product``
- ``ProductPage``
- ``ProductsRequest``

### Data access

- ``ProductRepository``
- ``DummyJSONRepository``
- ``APIError``

### Replaceable transport

- ``HTTPClient``
- ``HTTPResult``
- ``URLSessionHTTPClient``

### Pagination controller

- ``PaginationControlling``
- ``PaginationController``
- ``PaginationState``
- ``PaginationRequest``
