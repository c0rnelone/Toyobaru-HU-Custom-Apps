# 07 — Packaging: what the installer consumes

Apps ship as **signed package archives** (USB stick or another supported
transfer). The unit's installer verifies the contents and requires on-screen
user consent before committing an app. This document covers the format only —
installer internals are out of scope for this guide.

## Layout

```
<pkg-id>/
  view.swf          the view (ZWS or FWS, SWF v21)
  install.json      manifest
  install.json.sig  signature over install.json (canonical bytes)
```

## install.json

```json
{
  "id": "my-app",
  "name": "My App",
  "version": "1.0.0",
  "entry": "view.swf",
  "files": [
    { "path": "view.swf", "sha256": "<hex>" }
  ],
  "director_build": "<platform director build id>"
}
```

Rules: `[V]` (design contract)

- `id`: `^[a-z0-9][a-z0-9_-]{1,31}$` — lowercase, stable, unique per app.
- `entry` must be one of `files[].path`.
- Paths: relative only — no `..`, no absolute paths, no symlinks.
- `sha256` is computed over the packaged file bytes.
- `director_build` pins the platform Director build the view was compiled and
  tested against; on mismatch the installer disables the app until a reconciled
  package exists (protects both sides — FAQ 9).

## Signing

Signature over the `install.json` bytes: ECDSA P-256 or RSA with standard
tooling:

```sh
openssl dgst -sha256 -sign key.pem -out install.json.sig install.json
```

- The public key ships with the unit's installer; keep the private key **out of
  the package and out of version control**.
- Releases are immutable: a version + short hash identifies a release; changes
  ship as a new version.
