# 09 — FAQ and pitfalls

1. **`-out` / `-swf-library` do not exist.** Use `-output` and
   `-compiler.external-library-path` (stock-mxmlc quirks; error messages are
   cryptic). See `02`.
2. **amxmlc won't index an unpacked ANE directory.** Repack `catalog.xml` +
   `library.swf` as a `.swc` zip (`02`).
3. **"Attempted access of inaccessible property."** Any view field the presenter
   touches must be PUBLIC (or expose a setter).
4. **TextField has no `textWidth`/`textAlign`** (stock fork). Estimate widths
   (`t.length × fontSize × 0.6`); one line per field; no `"\n"`.
5. **Shape/Graphics do not resolve.** Vector drawing is a dead end; compose from
   `starling.display.Quad` (`04`).
6. **Class-name collisions are silent.** The host ApplicationDomain is
   parent-first: a class named like a platform class is shadowed by it. Use a
   unique package prefix per app.
7. **The app stays alive after "unload".** `unloadAndStop(true)` is not a
   guarantee: leftover listeners, timers or statics keep references. Strict
   reverse-order teardown in the presenter's `destroy()`; dispose Design/ATF
   references before unloading.
8. **Crash-loop protection.** The platform HMI supervisor limits restart bursts
   (~5 crashes in 10 s → HMI down until the next power cycle). A view that
   throws on load can take the whole HMI down with it: parse defensively, never
   throw in constructors, validate entry points.
9. **`director_build` mismatch.** After a platform update, apps pinned to the
   old Director build are disabled automatically. Ship an updated package; don't
   fight the check.
10. **Layout clipping.** Keep the stock SWF metadata (1080×1192 @ 60 fps); the
    design coordinate space is 800×480.
11. **Hardcoded UI text.** All user-visible strings go through the allWords
    XLIFF catalogs (`06`) — translations and market tiers depend on it.
12. **Local sounds.** Beeps go through the platform beep service hook (BeepSvc),
    not a local sound API.
13. **Distraction guard.** Respect `lockoutManager.functionEnabled` when the view
    loses focus; stock apps gate controls on it.
14. **No direct RPM property.** The vehicle-service ANE exposes RevProperty =
    reverse-gear indication, not engine RPM. Gauges that need RPM must derive it
    (gear + speed + ratios) or use a simulator (example).
15. **Grepping strings ≠ a compilable API.** Probe-compile before designing
    around an API (`02`, golden rule).
