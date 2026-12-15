# Decision (2026-12-15): Tests that load photos use FakeImageHttp

Recorded 1970-01-01 by the software factory, job `0f9ada62-235f-4164-b8ab-ee264ba031bd`.

## Context

Flutter keeps one HttpClient for network photos for the whole test run and answers 400 by default, so a featured photo always failed in tests.

## Decision

test/support/fake_image_http.dart serves a 1x1 PNG, records requested URLs and can fail chosen URLs. Create a new FakeImageHttp in each test; the request list is shared and reset by the constructor.

## Consequences

Use it for any test that counts photo requests or needs a photo to load. first_view_images_test.dart prints the request counts used as evidence.
