# 02 — Toolchain: compiling views

Everything in this document was verified end-to-end (compilation, output format,
bytecode compatibility with the runtime). `[V]`

## Compiler

- **Adobe AIR SDK 32 compiler** (free): `AIRSDK_Compiler.zip` from
  `https://airdownload.adobe.com/air/win/download/32.0/` (~465 MB) + **JDK ≥ 11**
  (verified working up to Java 25 — a benign Guava `inheritableThreadLocals`
  warning is fine). After unzipping: `chmod +x bin/*`.
- Driver binary: `bin/amxmlc` (build 354209). **No certificates needed.**

## Flags that actually work (stock-mxmlc quirks)

| You want | Use | NOT this |
|---|---|---|
| output file | `-output foo.swf` | `-out` (does not exist) |
| library for type-checking | `-compiler.external-library-path lib.swc` | `-swf-library` (does not exist) |
| target format | `-swf-version=21` | — |

(The `-o` shorthand for `-output` also works — the example templates use it.)

Example:

```sh
amxmlc -swf-version=21 -output MyView.swf \
  -compiler.external-library-path director_fw.swc \
  -compiler.external-library-path ServiceContainer.swc \
  src/VIEW_MODE_MYVIEW.as
```

## Platform libraries needed for type-checking

Feathers/Starling/robotlegs/`BaseScreen` are **not shipped as SWC or ANE** — they
live inside the Director SWF. Two community-shared artifacts cover this (both are
derivable from platform HMI resources with FFDec; if you own the unit you can
produce them yourself, otherwise ask the project community for a copy):

1. **`director_fw.swc`** — framework library export (~7 MB, 864 definitions):
   `java -jar ffdec.jar -swf2swc director_fw.swc /path/to/Director20FHI.swf`
   (FFDec 26.6.0; seconds). Pass it with `-compiler.external-library-path` so types
   resolve **without embedding** — the runtime's ApplicationDomain supplies them at
   load time, which is why stock views are only ~17 KB. `[V]`
2. **`ServiceContainer.swc`** — ANE repack trick: amxmlc does not index an
   *unpacked* ANE directory, and pointing at its `library.swf` resolves only part
   of the classes. Zip `catalog.xml` + `library.swf` together as
   `ServiceContainer.swc` and all ~5,075 classes resolve. `[V]`

The zero-dependency `examples/hello` template needs neither (plain `flash.*`
only).

## Output format

- Default output: **ZWS v21 (LZMA)**, header properties `5d 00 00 20`. FWS
  (uncompressed v21) is equally valid — do not fight the compression. `[V]`
- ABC compatibility: SDK-32 output carries the identical DoABC2 prefix as stock
  (major 46 / minor 16) — the runtime accepts it. `[V]`

## Inspecting stock apps (learning patterns)

FFDec also decompiles: `java -jar ffdec.jar -export script <outdir> <some stock swf>`
(it creates its own `scripts/` subdirectory). Community practice for learning the
patterns: pick the *smallest* app in your domain as a minimal mold, and grep its
service imports (`model.service.*`) before reading any code.

## Golden rule: probe-compile, don't grep strings

Class/method names appearing in the Director's ABC **strings** do not guarantee
they *resolve* at compile time (reconstructed libraries can miss types). Before
designing around an API, probe-compile a minimal `.as` that imports it against
your SWCs. Known probe results (verified 2026-12): `[V]`

- ✅ `starling.display.Quad`, `Sprite`, `DisplayObject`, `starling.text.TextField`,
  `starling.events.Event`
- ❌ `starling.display.Shape`, `starling.graphics.Graphics` — vector drawing is a
  dead end (see `04`).
