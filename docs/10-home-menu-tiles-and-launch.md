# 10 — Home menu tiles, icons, and launch

How a custom app's presence on the home screen works: the tiles the home shows,
where their icons come from, how their labels are chosen, and what happens when
one is tapped. This is platform/UI context for app developers — it does not
cover the installer or any access mechanics.

## The home grid

- The home screen shows app tiles in a paginated grid: **8 tiles per page**
  (2 rows × 4 columns) on the GR86/BRZ layout, with a dot indicator per page. [V]
- Whole-menu capacity is 18–24 tiles depending on the layout branch; stock tiles
  already occupy slots, so a custom app's tile has to fit in what is left. [V]

## A tile carries a type, an icon index, and a name

Each home tile is backed by a small record with:

- a **type** (integer) that selects the label behaviour and, for stock tiles,
  the icon,
- an **icon index** (`iconKind`) into the factory icon atlas,
- a **name** string (up to 32 bytes) used for custom labels. [V]

## Icons come from a fixed factory atlas — no custom logos

- A tile's icon is resolved by switching on the icon index and pulling a
  **bundled factory texture** (`Home_SwIcon_<Name>_nml` normal, `_exe` pressed,
  `_dis` disabled). [V]
- Known indices: `1` Radio, `2` Media, `3` Phone, `4` Map, `5` Apps, plus
  Setting / Star / CarPlay / Android; stock tiles use indices 1–33 and
  shortcut/app tiles use **100–146** (e.g. Parking=121, Fuel=122, Sports=123,
  Stocks=124, Weather=125). [V]
- **There is no custom-bitmap path.** The record carries only an integer icon
  index, never image data, and the render switch only knows factory textures.
  Your app's home tile will use one of the factory icons — you cannot ship a
  bespoke logo for it through this mechanism. [V for the texture-only switch;
  I for the "no custom path" conclusion]

## Labels: a custom name needs a type outside the factory range

- Tile types 103, 115, 116, 120 — and any type above the factory shortcut range
  (e.g. 200+) — display the record's **custom name** string. [V]
- Shortcut types 100–146 display fixed factory strings instead. [V]
- So if you want your app's tile to show your own name, it has to be published
  with a custom-label type and the name set on the record. [V]

## Launching the app

- Tapping a tile asks the platform to open the app's view. A Director view is
  requested by its mode ID (`requestMode` → loads `VIEW_MODE_X.swf`); see
  `01-platform-architecture.md` and `04-views-and-presenters.md`. [V]
- A short synthesized tap triggers a tile; a long hold only focuses it. [V]

## Notes for app developers

- Plan for a factory icon: pick an icon index that fits your app, since a custom
  logo is not supported for the home tile.
- The tile's name and type are set by the platform integration that places your
  app on the home screen, not by the view SWF itself — coordinate the tile
  metadata with that integration.
- [GAP] The exact publish plumbing is platform-internal; this doc covers only
  what an app developer needs to expect on the home screen.