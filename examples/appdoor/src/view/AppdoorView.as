// Vista del instalador INFOTAINMENT TURBO (VIEW_MODE_APPDOOR) — multi-estado.
// Patrón = EngineDataView: Starling Quads + TextField (sin Shape/Graphics en el fork de la HU).
// TextField del fork: sizing SOLO por ctor (w,h,text,fontName,size,color); la prop .size NO
// existe (amxmlc 1125). Estados: lista (interactive) + consentimiento + progreso + SAFE_MODE.
// La interacción (botones INSTALL/OPEN/CONFIRM/CANCEL/BACK) dispara _onAction(action,pkg)
// que el presenter cablea. IPC por ficheros = AppdoorIpc (ver presenter/AppdoorIpc.as).
// Espacio de diseño 800x480.
package view {

    import framework.screen.BaseScreen;
    import starling.display.Quad;
    import starling.display.Sprite;
    import starling.text.TextField;
    import starling.utils.HAlign;
    import starling.events.TouchEvent;
    import starling.events.Touch;
    import starling.events.TouchPhase;

    public class AppdoorView extends BaseScreen {

        private static const FONT:String = "Verdana";
        private static const CYAN:uint  = 0x00E5FF;
        private static const RED:uint   = 0xEB0A1E;
        private static const GREEN:uint = 0x00E676;
        private static const AMBER:uint = 0xFFC400;
        private static const WHITE:uint = 0xF2F4F8;
        private static const GRAY:uint  = 0x8A93A3;
        private static const DIM:uint   = 0x7A8291;
        private static const PANEL:uint = 0x10131A;
        private static const BORDER:uint= 0x3A3F4A;
        private static const ROW_BG:uint= 0x161B25;
        private static const DARK:uint  = 0x0C0E13;
        private static const OVERLAY:uint = 0x1A1E28;

        private var _titleTxt:TextField;
        private var _list:Sprite;
        private var _statusTxt:TextField;
        private var _rows:Array = [];
        private var _onAction:Function = null;

        // overlays
        private var _safeBanner:Sprite;
        private var _consent:Sprite;
        private var _consentName:TextField;
        private var _consentVer:TextField;
        private var _consentSha:TextField;
        private var _consentPkg:String = "";
        private var _progress:Sprite;
        private var _progressName:TextField;
        private var _progressStatus:TextField;

        public function AppdoorView() {
            super();
        }

        override public function create():void {
            addQ(0, 0, 800, 480, DARK);
            // barra de título
            addQ(0, 0, 800, 40, PANEL);
            _titleTxt = addL(str("APD_TITLE"), 20, 9, 19, WHITE);
            addQ(20, 34, 205, 3, RED);
            addL(str("APD_SUBTITLE"), 540, 14, 11, GRAY);
            // cabecera de lista
            addL(str("APD_COL_APP"), 24, 50, 10, GRAY);
            addL(str("APD_COL_STATUS"), 545, 50, 10, GRAY);
            addL(str("APD_COL_ACTION"), 690, 50, 10, GRAY);
            addQ(20, 64, 760, 2, BORDER);
            // contenedor de filas
            _list = new Sprite();
            _list.x = 0;
            _list.y = 70;
            addChild(_list);
            // pie
            addQ(0, 442, 800, 38, PANEL);
            _statusTxt = addL(str("APD_FOOT_INIT"), 200, 452, 11, DIM);
            _statusTxt.hAlign = HAlign.CENTER; // centrado en el panel: (800 - 400) / 2 = 200
            addL("v0.1", 740, 452, 10, DIM);
            // overlays (encima, ocultos)
            buildSafeBanner();
            buildConsent();
            buildProgress();
            _initializeStatus = true;
        }

        // ---------- textos (AllWords) ----------
        // Mismo patrón que las vistas de fábrica: allWords (BaseScreen) lo inyecta ScreenFactory
        // antes de create(). {0}/{1} se sustituyen por los argumentos. Clave ausente => "".
        public function str(key:String, arg0:String = null, arg1:String = null):String {
            var s:String = (allWords != null) ? allWords.getString(key) : null;
            if (s == null) return "";
            if (arg0 != null) s = s.split("{0}").join(arg0);
            if (arg1 != null) s = s.split("{1}").join(arg1);
            return s;
        }

        // Solo traduce lo que se pinta; la lógica sigue comparando el status sin traducir.
        private function statusText(status:String):String {
            if (status == "ACTIVE") return str("APD_ST_ACTIVE");
            if (status == "STAGED") return str("APD_ST_STAGED");
            return status;
        }

        // ---------- helpers de drawing ----------
        private function addQ(x:Number, y:Number, w:Number, h:Number, color:uint, alpha:Number = 1):Quad {
            var q:Quad = new Quad(w, h, color);
            q.alpha = alpha; q.x = x; q.y = y;
            addChild(q);
            return q;
        }

        private function addL(t:String, x:Number, y:Number, size:int, color:uint):TextField {
            var tf:TextField = new TextField(400, size + 12, t, FONT, size, color);
            tf.hAlign = HAlign.LEFT; // el default del ctor es CENTER (x dejaría de ser el borde izq.)
            tf.x = x;
            tf.y = y;
            addChild(tf);
            return tf;
        }

        private function mkLabel(t:String, x:int, y:int, size:int, color:uint):TextField {
            var tf:TextField = new TextField(400, size + 12, t, FONT, size, color);
            tf.hAlign = HAlign.LEFT;
            tf.x = x;
            tf.y = y;
            return tf;
        }

        private function mkQuad(x:int, y:int, w:int, h:int, color:uint):Quad {
            var q:Quad = new Quad(w, h, color);
            q.x = x; q.y = y;
            return q;
        }

        // Botón interactivo: quad de fondo (touchable) + label centrado (no touchable).
        // El closure captura action/pkg por parámetro (capture per-llamada, no por variable de bucle).
        private function mkButton(parent:Sprite, x:int, y:int, w:int, h:int, label:String,
                                  color:uint, txtColor:uint, action:String, pkg:String):void {
            var bg:Quad = new Quad(w, h, color);
            bg.x = x; bg.y = y;
            bg.touchable = true;
            parent.addChild(bg);
            var bt:TextField = new TextField(w, 22, label, FONT, 12, txtColor);
            bt.x = x; // campo de ancho w con hAlign CENTER: ya centra el texto
            bt.y = y + (h - 22) / 2;
            bt.touchable = false;
            parent.addChild(bt);
            bg.addEventListener(TouchEvent.TOUCH, function (e:TouchEvent):void {
                var t:Touch = e.getTouch(bg);
                if (t != null && t.phase == TouchPhase.ENDED && _onAction != null) _onAction(action, pkg);
            });
        }

        // Botón cuyo pkg se resuelve EN EL TAP (_consentPkg), no en el build: el closure de
        // mkButton capturearía el String por valor (vacío) en vez del paquete actual.
        private function mkButtonDyn(parent:Sprite, x:int, y:int, w:int, h:int, label:String,
                                     color:uint, txtColor:uint, action:String):void {
            var bg:Quad = new Quad(w, h, color);
            bg.x = x; bg.y = y; bg.touchable = true;
            parent.addChild(bg);
            var bt:TextField = new TextField(w, 22, label, FONT, 12, txtColor);
            bt.x = x; // campo de ancho w con hAlign CENTER: ya centra el texto
            bt.y = y + (h - 22) / 2;
            bt.touchable = false;
            parent.addChild(bt);
            bg.addEventListener(TouchEvent.TOUCH, function (e:TouchEvent):void {
                var t:Touch = e.getTouch(bg);
                if (t != null && t.phase == TouchPhase.ENDED && _onAction != null) _onAction(action, _consentPkg);
            });
        }

        // ---------- API del presenter ----------
        public function setOnAction(fn:Function):void {
            _onAction = fn;
        }

        public function setTitle(s:String):void {
            _titleTxt.text = s;
        }

        public function setStatus(s:String):void {
            _statusTxt.text = s;
        }

        public function setApps(apps:Array):void {
            for (var r:int = 0; r < _rows.length; r++) {
                _list.removeChild(_rows[r]);
                _rows[r].dispose();
            }
            _rows = [];
            var y:int = 0;
            for (var i:int = 0; i < apps.length; i++) {
                var a:Object = apps[i];
                var rowH:int = 66;
                var row:Sprite = new Sprite();
                row.x = 0; row.y = y;
                _list.addChild(row);
                row.addChild(mkQuad(20, 0, 760, rowH - 6, ROW_BG));
                row.addChild(mkLabel(String(a.name), 34, 8, 16, WHITE));
                row.addChild(mkLabel(String(a.pkg), 34, 34, 10, GRAY));
                row.addChild(mkLabel("v" + String(a.version), 430, 22, 12, GRAY));
                var stColor:uint = (a.status == "ACTIVE") ? GREEN : ((a.status == "STAGED") ? AMBER : DIM);
                row.addChild(mkLabel(statusText(String(a.status)), 545, 22, 12, stColor));
                var active:Boolean = (a.status == "ACTIVE");
                mkButton(row, 676, 14, 92, 32, active ? str("APD_BTN_OPEN") : str("APD_BTN_INSTALL"),
                         active ? CYAN : GREEN, DARK, active ? "open" : "install", String(a.pkg));
                _rows.push(row);
                y += rowH;
            }
        }

        public function setSafeMode(on:Boolean):void {
            _safeBanner.visible = on;
        }

        // ---------- consentimiento ----------
        private function buildConsent():void {
            _consent = new Sprite();
            _consent.visible = false;
            // fondo modal (touchable para bloquear la lista de debajo)
            var scrim:Quad = new Quad(800, 480, 0x000000);
            scrim.alpha = 0.6; scrim.touchable = true;
            _consent.addChild(scrim);
            var px:int = 80, py:int = 90, pw:int = 640, ph:int = 300;
            _consent.addChild(mkQuad(px - 2, py - 2, pw + 4, ph + 4, BORDER));
            _consent.addChild(mkQuad(px, py, pw, ph, OVERLAY));
            _consent.addChild(mkLabel(str("APD_CONSENT_TITLE"),px + 24, py + 18, 16, WHITE));
            _consent.addChild(mkQuad(px + 24, py + 44, 180, 3, RED));
            _consentName = mkLabel("", px + 24, py + 60, 20, WHITE);
            _consent.addChild(_consentName);
            _consentVer = mkLabel("", px + 24, py + 96, 12, GRAY);
            _consent.addChild(_consentVer);
            var org:TextField = mkLabel(str("APD_CONSENT_SOURCE"), px + 24, py + 118, 11, GRAY);
            _consent.addChild(org);
            _consent.addChild(mkLabel(str("APD_CONSENT_SHA"), px + 24, py + 150, 11, GRAY));
            _consentSha = mkLabel("", px + 24, py + 170, 13, CYAN);
            _consent.addChild(_consentSha);
            var warn:TextField = mkLabel(str("APD_CONSENT_WARN"), px + 24, py + 200, 10, DIM);
            _consent.addChild(warn);
            mkButtonDyn(_consent, px + 24, py + ph - 56, 150, 40, str("APD_BTN_CANCEL"), GRAY, DARK, "consent-cancel");
            mkButtonDyn(_consent, px + pw - 224, py + ph - 56, 200, 40, str("APD_BTN_CONFIRM"), GREEN, DARK, "consent-confirm");
            addChild(_consent);
        }

        public function showConsent(app:Object):void {
            _consentPkg = String(app.pkg);
            _consentName.text = String(app.name);
            _consentVer.text = str("APD_CONSENT_VERSION", String(app.version));
            var s:String = String(app.sha);
            _consentSha.text = (s.length > 16) ? (s.substring(0, 16) + "…") : ((s.length > 0) ? s : "—");
            // los botones CONFIRM/CANCEL llevan el pkg actual
            _consent.visible = true;
        }

        public function hideConsent():void {
            _consent.visible = false;
        }

        // ---------- progreso ----------
        private function buildProgress():void {
            _progress = new Sprite();
            _progress.visible = false;
            var scrim:Quad = new Quad(800, 480, 0x000000);
            scrim.alpha = 0.6; scrim.touchable = true;
            _progress.addChild(scrim);
            var px:int = 140, py:int = 150, pw:int = 520, ph:int = 180;
            _progress.addChild(mkQuad(px - 2, py - 2, pw + 4, ph + 4, BORDER));
            _progress.addChild(mkQuad(px, py, pw, ph, OVERLAY));
            _progress.addChild(mkLabel(str("APD_PROG_TITLE"),px + 24, py + 18, 16, WHITE));
            _progressName = mkLabel("", px + 24, py + 52, 18, WHITE);
            _progress.addChild(_progressName);
            _progressStatus = mkLabel("", px + 24, py + 88, 12, AMBER);
            _progress.addChild(_progressStatus);
            mkButton(_progress, px + pw - 154, py + ph - 52, 130, 36, str("APD_BTN_BACK"),GRAY, DARK, "progress-back", "");
            addChild(_progress);
        }

        public function showProgress(app:Object):void {
            _progressName.text = String(app.name) + "  v" + String(app.version);
            _progressStatus.text = str("APD_PROG_WAITING");
            _progress.visible = true;
        }

        public function setProgressStatus(s:String):void {
            _progressStatus.text = s;
        }

        public function hideProgress():void {
            _progress.visible = false;
        }

        // ---------- SAFE_MODE banner ----------
        private function buildSafeBanner():void {
            _safeBanner = new Sprite();
            _safeBanner.visible = false;
            _safeBanner.addChild(mkQuad(0, 40, 800, 30, RED));
            _safeBanner.addChild(mkLabel(str("APD_SAFE_MODE"),20, 47, 13, WHITE));
            addChild(_safeBanner);
        }

        override public function destroy():void {
        }

        override public function show():void {
        }

        override public function hide():void {
        }

        override public function stateUpdate(param1:String):void {
        }
    }
}