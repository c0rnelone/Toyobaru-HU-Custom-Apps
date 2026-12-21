# 01 — Platform architecture: what an "app" is

The GR86/BRZ head unit (2nd generation, Denso CP1 family) runs its HMI as a
**single AIR runtime process**:

- A bespoke AIRPlayer 3.8 build (x86-64, Linux guest under the Weston compositor)
  launches the platform **Director** application (`Director20FHI-app.xml`) as a
  non-privileged user.
- The Director is one large SWF (robotlegs + Feathers + Starling MVVM stack,
  ~155 MB) that hosts the UI shell: home screen, apps menu, popups, transitions.
- Individual screens are **views**: standalone SWF v21 files (`VIEW_MODE_*.swf`)
  that the Director loads at runtime through `Loader` / `ApplicationDomain`.
  One view = one app.
- **There is no declarative app registry.** Views are resolved by naming
  convention: a mode ID such as `VIEW_MODE_X` maps to `VIEW_MODE_X.swf` (loaded as
  `URLRequest(modeID + ".swf")`). The apps menu itself is compiled AS3 with fixed
  buttons.
- Consequence for developers: a custom app is a view SWF plus its resources,
  following the skeleton in `03-project-skeleton.md`. How a view becomes reachable
  on a given unit depends on that unit's configuration; `07-packaging.md` describes
  the package format the unit's installer consumes.

## Screen geometry

- Design coordinates: **800×480** design space (stock layout convention).
- SWF metadata convention (stock views):
  `[SWF(width="1080", height="1192", backgroundColor="#ffffff", frameRate="60")]`.
- Font: **Verdana**.

## SWF format

- **SWF version 21** — the runtime accepts both `FWS` (uncompressed) and `ZWS`
  (LZMA) variants; stock views are mixed (45 FWS + 21 ZWS in the v14 image).
  The compiler emits ZWS v21 by default. `[V]`
- Compiled bytecode (ABC) must match the platform's: the DoABC2 payload prefix is
  `01 00 00 00 "merged\0" 10 00 2e 00` = **major 46 / minor 16** — identical in
  stock views, the Director, and SDK-32-compiled output (byte-level verified). `[V]`

## External resources (editable without recompiling)

- **Text**: XLIFF catalogs (`resource/allWords/<VIEW>/...`) loaded at runtime per
  view. Stock apps keep essentially all user-visible text external.
- **Icons/graphics**: ATF texture atlases (`resource/design/<VIEW>/...`).

## Native bridge (ANE)

Vehicle data and platform services arrive through **Adobe AIR Native Extensions
(ANE)** — the runtime accepts unsigned ANEs. The important ones for apps:
`ServiceContainer` (vehicle/service proxies, ~5,000 classes), `CommandExecution`,
`SystemdAdapter`, `DltLog` (platform logging), `Backup`, `ClockGetTime`. See
`05-services-and-data.md`. `[V]`

## Lifecycle (summary)

One view is active at a time. Screens go through
`create() → show() → hide() → destroy()`. Strict teardown is mandatory: leftover
listeners, timers or statics keep an unloaded app alive (`04`, `09`).
