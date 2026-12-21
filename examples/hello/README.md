# examples/hello — zero-dependency template

Minimal AIR template for this platform: plain `flash.*` display code only — no
ANE, no framework library, no platform artifacts. Ideal first step: it validates
your toolchain (repo `docs/02-toolchain.md`) and gives you a canvas for layout
experiments.

## Files

- `src/HelloHU.as` — text-rendering smoke test (frame counter).
- `src/SynthViewer.as` — animated synthetic data viewer: gear / speed / RPM at
  10 Hz, using the same data shapes the full views consume. Iterate on gauges
  and layout without a unit.
- `build.sh` — env-var-driven build (`AMXMLC`); outputs SWF v21.

## Build

```sh
AMXMLC=/path/to/airsdk/bin/amxmlc bash build.sh
# or, if amxmlc is on PATH / at the default location:
bash build.sh
```

Outputs: `hello.swf`, `synthviewer.swf` (ZWS v21 — same format as platform views).

## Note on running these on a unit

These templates render with bare Flash display code — they are toolchain and
layout sandboxes. To run inside the head unit, a view must follow the platform
skeleton (repo `docs/03-project-skeleton.md`) and be packaged per
`docs/07-packaging.md`.

## Next steps

- `../vehicle-view/` — the full skeleton with vehicle services + simulator
  fallback.
- Repo docs: `../../docs/02-toolchain.md` (flags, libraries, output format),
  `../../docs/03-project-skeleton.md` (stock structure),
  `../../docs/08-build-and-test.md` (test workflow).
