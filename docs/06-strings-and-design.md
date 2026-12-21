# 06 — Strings and design: allWords, ATF, market variants

## allWords (XLIFF catalogs)

- All user-visible text lives in external XLIFF catalogs under
  `resource/allWords/<VIEW_MODE_X>/`, loaded at runtime. Stock apps keep
  essentially zero hardcoded UI strings. `[V]`
- IDs are catalog-style numbers (e.g. `"220-00041"` = "Yes") — never loose
  literal strings in code; look up by ID.
- Tiers per market spec: **BASE / HIGH_MID / MS2_TMC** — the same view ships
  text variants per tier.
- Language variants ship as separate catalogs (en, es, …).
- A new app = its own allWords package; the framework loads it per view
  automatically.

## ATF (design atlases)

- Icons/graphics live in ATF texture atlases under
  `resource/design/<VIEW_MODE_X>/`.
- ViewDesign classes reference atlas frames and layout coordinates; they expose
  `setProperty(...)`, `addDisplayList(...)` and `dispose()`.
- Market variants: `DesignOption_MS2` branch — swap coordinates/assets per market
  spec **inside the Design class, never in the Presenter**. `[V]`

## SWF metadata convention

```
[SWF(width="1080", height="1192", backgroundColor="#ffffff", frameRate="60")]
```

Keep the stock values — the layout design space is 800×480 and deviating clips
the view (FAQ 10).
