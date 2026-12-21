# 03 — Project skeleton (the stock pattern)

The skeleton below was verified **identical across six stock apps** (decompiled
with FFDec — from a tiny confirmation popup up to a full multi-screen app). Build
your app in this shape; `examples/vehicle-view/` is a complete working instance. `[V]`

```
VIEW_MODE_X.as                    document class (extends launcher.BaseApplication)
  ctor: super(XApplicationConfig.getInstance(), XContextConfig)
  [SWF(width="1080",height="1192",backgroundColor="#ffffff",frameRate="60")]
context/XContextConfig            implements robotlegs IConfig;
                                  mediatorMap.map(View).toMediator(Presenter)
database/scene/XSceneDatabase     BaseSceneDatabase; SCENE_LIST =
                                  {"VIEW_MODE_X":{"DEFAULT":"X001Scene", ...}}
database/transition/XTransitionDatabase   BaseTransitionDatabase; TRANSITION_LIST
database/layer/XApplicationConfig layer setup (layer1, beep, 800×480 design coords)
view/X001View                     extends framework.screen.BaseScreen
view/X001ViewDesign / DesignOption_MS2    layout coords + ATF assets
presenter/X001Presenter           extends StarlingMediator; [Inject] viewScreen
resource/allWords/VIEW_MODE_X/... XLIFF string catalogs (per tier/language)
resource/design/VIEW_MODE_X/...   ATF atlases (icons)
utils/LogOutput                   app logging (optionally via the DltLog ANE)
```

## Naming conventions (stock)

- Screens: `<MODULE>###` — module prefix + three digits (e.g. `CARINF001`).
- Market/vehicle variants: `*Design_MS2` classes (MS2 = market spec). **Branch in
  the Design, never in the Presenter** (`06`).
- Give your app a unique package/namespace prefix — the host ApplicationDomain is
  **parent-first**, so a colliding class name is silently shadowed by the
  platform's class (`09`, FAQ).

## Document class

```as3
package {
    import launcher.BaseApplication;
    public class VIEW_MODE_X extends BaseApplication {
        public function VIEW_MODE_X() {
            super(XApplicationConfig.getInstance(), new XContextConfig());
        }
    }
}
```

The loader resolves views by mode-ID convention (`URLRequest(modeID + ".swf")`),
so class names inside the SWF are irrelevant at runtime — what matters is the
package structure plus the scene/transition databases.

## Wiring recap

1. `XContextConfig` maps your view class to your presenter class (robotlegs
   mediator map).
2. `XSceneDatabase` declares which screen classes make up each scene of your view.
3. `XTransitionDatabase` declares how the scene is entered (the stock entry is a
   `Global → Start` transition with no animation class).
4. `XApplicationConfig` sets up the layer, the beep service hook and the 800×480
   design coordinate space.

## Read next

- `04-views-and-presenters.md` — lifecycles + graphics/text constraints.
- `05-services-and-data.md` — vehicle data and service patterns.
- `examples/vehicle-view/` — complete compilable skeleton with services + simulator.
