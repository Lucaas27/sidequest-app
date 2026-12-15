# Web photos use the plain image fallback

Recorded 1970-01-01 by the software factory, job `f2d3bc50-6b95-4643-99a3-ac2a1790920a`.

## Context

On the web, Image.network fetches bytes, and the browser blocks photos whose host sends no CORS header (the Skiddle CloudFront host does this for many photos). The preview then showed only placeholders.

## Decision

ActivityImage passes webHtmlElementStrategy: WebHtmlElementStrategy.fallback, and treats blank or non-http(s) URLs as no photo. No image proxy.

## Consequences

Any new Image.network of a provider photo should use the same fallback. A failed or missing photo shows the local placeholder.
