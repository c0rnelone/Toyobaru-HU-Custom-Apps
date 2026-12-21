# 05 — Services and data: the ServiceContainer pattern

Vehicle and platform data arrive through the **ServiceContainer ANE**
(~5,075 classes `[V]`): typed service proxies organized by domain under
`model.service.<domain>`. The full API surface = decompile the ANE with FFDec
(`-export script`); 58 domains appear across stock apps.

The canonical pattern below is taken from a working example —
`examples/vehicle-view/src/presenter/EngineDataPresenter.as` — and was verified
against the ANE bytecode and stock apps. `[V]`

## Lifecycle: create → initialize → listeners → start

```as3
import model.service.vehicleinformation.vehicleinformationservice.VehicleInformationService;
import model.service.basic.ServiceStatusEvent;
import model.service.basic.ServiceContainerEvent;
import model.service.basic.ServiceState;
import model.service.basic.BaseOperation;

// 1 — create an owned instance with a unique client name (null => unavailable)
var client:String = "MyApp1";
_vi = VehicleInformationService.createInstance(client);
if (_vi == null) { /* fallback: simulator — docs/08 */ }

// 2 — initialize() must return 0
_viInitialized = _vi.initialize() == 0;

// 3 — service status listener
_vi.addEventListener(ServiceStatusEvent.SERVICE_STATUS, onServiceStatus);

// 4 — per-property STATUS_UPDATE listeners, registered BEFORE start
_vi.ShiftPos.addEventListener(ServiceContainerEvent.STATUS_UPDATE, onShiftPosUpdate);
_vi.VehicleSpeed.addEventListener(ServiceContainerEvent.STATUS_UPDATE, onSpeedUpdate);
// ... Odometer, Ig, Acc, LowFuelWarning, SteeringAngle ...

// 5 — start() must return 0
_viStarted = _vi.start() == 0;
```

## Subscribe when ACTIVE, gate on isValid()

```as3
private function onServiceStatus(e:ServiceStatusEvent):void {
    if (e.serviceStatus != ServiceState.SERVICESTATUS_ACTIVE) {
        _view.setSpeed(NaN);
        return;
    }
    _vi.ShiftPos.subscribe(BaseOperation.OVERWRITEKIND_OVERWRITE);
    _vi.VehicleSpeed.subscribe(BaseOperation.OVERWRITEKIND_OVERWRITE);
    // ... one subscribe per property ...
}

private function onShiftPosUpdate(e:Event):void {
    var p:* = _vi.ShiftPos;
    if (!p.isValid()) { _view.setGear("--"); return; }   // invalid => placeholder, never zeros
    _view.setGear(gearName(p.value));
}
```

Rules:

- Always gate on `isValid()` before reading `.value` — invalid means stale or
  unavailable; show a placeholder, not a zero.
- Some properties expose typed fields (e.g. `VehicleSpeed.speed`) — coerce with
  `Number(...)` / `Boolean(...)`.
- The speed unit is `[GAP]` (km/h vs 0.1 km/h) — confirm on your unit before
  calibrating any gauge.

## Strict teardown (reverse order)

```as3
private function releaseServices():void {
    if (_vi != null) {
        if (_viInitialized) {
            _vi.removeEventListener(ServiceStatusEvent.SERVICE_STATUS, onServiceStatus);
            _vi.ShiftPos.removeEventListener(ServiceContainerEvent.STATUS_UPDATE, onShiftPosUpdate);
            // ... every property listener ...
        }
        if (_viStarted) _vi.stop();
        if (_viInitialized) _vi.finalize();
        VehicleInformationService.destroyInstance(_vi);
        _vi = null;
    }
}
```

`destroy()` calls `releaseServices()` (and stops simulator timers). Skipping any
step leaves references that keep the unloaded app alive (FAQ 7).

## One-shot parameter requests (DiagCoreService)

The stock SERVICE_DIAG pattern for requesting arbitrary vehicle parameters: `[V]`

```as3
_core = DiagCoreService.createInstance(client);
// ... initialize + status listener + start ...

private function onCoreServiceStatus(e:ServiceStatusEvent):void {
    if (e.serviceStatus == ServiceState.SERVICESTATUS_ACTIVE) {
        _core.DU_VehicleParamInfoReq.addEventListener("StatusUpdate", onCanParamsReply);
        _core.DU_VehicleParamInfoReq.call();
    }
}

private function onCanParamsReply(e:ServiceContainerEvent):void {
    var cp:* = _core.DU_VehicleParamInfoReq.reply.can_param;
    if (cp == null) return;
    _view.setCan(cp.tire_pressure, cp.transmission, cp.avh, cp.hba);
}
```

## Known properties (verified in the ANE ABC `[V]`)

- `VehicleInformationService`: `ShiftPos` (enum `ShiftPosInfo`: UNKNOWN=0,
  PARK=1, REVERSE=2, NUTRAL=3, DRIVE=4, LOW=5), `VehicleSpeed`, `Odometer`, `Ig`,
  `Acc`, `LowFuelWarning`, `SteeringAngle`.
- `RevProperty` = reverse-gear indication, **not** engine RPM. There is no
  direct RPM property in the ANE (a native CAN helper is a known gap) — derive
  RPM from gear + speed + ratios, or simulate it (see the example).
- Service domains seen in stock apps: `vehicleinformation` (most used),
  `vehicle_customization`, `maintenance`, `systeminformation`, `clocktime`,
  `vehicle_parameter`, `beep`, `mysubaru`, plus menu/integration domains (navi,
  carplay, androidauto, camera, connection, systemsetting, volume, wifihotspot).

## Persistence without files

Stock apps persist small UI state (last screen, last selection) through the
customization store services — the `StoreHmiScreenId` pattern seen in stock apps
— instead of file I/O. Note: any scratch paths on the unit may be wiped between
power cycles; keep persistent state in the store services or in your app's own
data area.
