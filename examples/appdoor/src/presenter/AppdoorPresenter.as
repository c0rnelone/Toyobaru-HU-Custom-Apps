// Presenter (robotlegs StarlingMediator) de INFOTAINMENT TURBO (instaladora appdoor).
// Cablea la vista (AppdoorView) con el IPC por ficheros (AppdoorIpc, mismo package):
//  - refresh (poll ~2 s): manifest.json (active) + staging/ (staged) -> lista; SAFE_MODE -> banner.
//  - INSTALL -> consentimiento (huella sha256) -> CONFIRM escribe requests/<pkg>.approve
//    -> progreso hasta que el daemon commitea (aparece en manifest como active).
//  - OPEN -> lanzamiento de la app instalada (Q2 loadBytes+allowCodeImport) sin verificar en VM.
// Binding de this en callbacks/closures: captura explicita de la instancia (self) — los timer
// callbacks y el onAction que pasa la vista se invocan como funcion suelta (sin this garantizado).
package presenter {

    import robotlegs.extensions.starlingViewMap.impl.StarlingMediator;
    import view.AppdoorView;
    import flash.utils.setInterval;
    import flash.utils.clearInterval;
    import flash.utils.setTimeout;
    import flash.utils.clearTimeout;

    public class AppdoorPresenter extends StarlingMediator {

        [Inject]
        public var _view:AppdoorView = null;

        private var _pollTimer:int = 0;
        private var _commitTimer:int = 0;
        private var _pendingPkg:String = "";   // pkg (dir staging) esperando commit
        private var _pendingId:String = "";    // id de app (manifest) a detectar como active
        private var _active:Array = [];
        private var _staged:Array = [];

        public function AppdoorPresenter() {
            super();
        }

        override public function initialize():void {
            var self:AppdoorPresenter = this;
            _view.setTitle(_view.str("APD_TITLE"));
            _view.setOnAction(function (action:String, pkg:String):void {
                self.onAction(action, pkg);
            });
            refresh();
            _pollTimer = setInterval(function ():void {
                self.refresh();
            }, 2000);
        }

        override public function destroy():void {
            if (_pollTimer != 0) { clearInterval(_pollTimer); _pollTimer = 0; }
            if (_commitTimer != 0) { clearTimeout(_commitTimer); _commitTimer = 0; }
        }

        public function refresh():void {
            if (!AppdoorIpc.daemonPresent()) {
                _view.setStatus(_view.str("APD_FOOT_MISSING", AppdoorIpc.STORE));
                _view.setApps([]);
                _view.setSafeMode(false);
                return;
            }
            _active = AppdoorIpc.readActive();
            _staged = AppdoorIpc.readStaged();
            _view.setApps(_active.concat(_staged));
            _view.setStatus(_view.str("APD_FOOT_CONNECTED", String(_active.length), String(_staged.length)));
            _view.setSafeMode(AppdoorIpc.hasSafeMode());
            // progreso de un consentimiento pendiente: ¿commiteó el daemon?
            if (_pendingPkg != "") {
                if (AppdoorIpc.isActiveId(_pendingId)) {
                    _view.setProgressStatus(_view.str("APD_PROG_COMMITTED"));
                    if (_commitTimer == 0) {
                        var s:AppdoorPresenter = this;
                        _commitTimer = setTimeout(function ():void {
                            s.finishProgress();
                        }, 1600);
                    }
                } else if (!AppdoorIpc.isStaged(_pendingPkg)) {
                    _view.setProgressStatus(_view.str("APD_PROG_REJECT"));
                } else {
                    _view.setProgressStatus(_view.str("APD_PROG_WAIT_COMMIT"));
                }
            }
        }

        public function onAction(action:String, pkg:String):void {
            if (action == "install") {
                var app:Object = findStaged(pkg);
                if (app != null) {
                    _view.showConsent(app);
                } else {
                    _view.setStatus(_view.str("APD_ERR_NOT_STAGED", pkg));
                }
            } else if (action == "consent-confirm") {
                var capp:Object = findStaged(pkg);
                if (capp == null) { _view.hideConsent(); return; }
                var ok:Boolean = AppdoorIpc.approve(pkg, String(capp.sha));
                _view.hideConsent();
                if (ok) {
                    _pendingPkg = pkg;
                    _pendingId = String(capp.name);
                    _view.showProgress(capp);
                    _view.setProgressStatus(_view.str("APD_PROG_WAIT_COMMIT"));
                } else {
                    _view.setStatus(_view.str("APD_ERR_WRITE", pkg));
                }
            } else if (action == "consent-cancel") {
                _view.hideConsent();
            } else if (action == "progress-back") {
                finishProgress();
            } else if (action == "open") {
                // Lanzar app instalada: Loader.loadBytes(entry, allowCodeImport=true) — Q2 sin
                // verificar en VM (gap de render + sandbox). Aviso honesto por ahora.
                _view.setStatus(_view.str("APD_OPEN_PENDING", pkg));
            }
        }

        public function finishProgress():void {
            _view.hideProgress();
            _pendingPkg = "";
            if (_commitTimer != 0) { clearTimeout(_commitTimer); _commitTimer = 0; }
            refresh();
        }

        private function findStaged(pkg:String):Object {
            for (var i:int = 0; i < _staged.length; i++) {
                if (_staged[i].pkg == pkg) return _staged[i];
            }
            return null;
        }
    }
}