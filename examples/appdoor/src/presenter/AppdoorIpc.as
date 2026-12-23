// IPC por FICHEROS con el daemon appdoor (store /data/apps).
// El daemon NO tiene servidor HTTP: el consentimiento se escribe como fichero
// requests/<pkg>.approve cuyo cuerpo es el install_sha (sha256 del install.json);
// el daemon lo compara con el del meta y, si casa, commitea (ligadura sha256).
// Estado: manifest.json (apps commiteadas/active) + staging/<pkg>/.appdoor-meta
// (packages pendientes de consentimiento). SAFE_MODE = state/SAFE_MODE.
// Verdad terrestre verificada ejecutando el daemon en host (22-dic-2026).
package presenter {

    import flash.filesystem.File;
    import flash.filesystem.FileStream;
    import flash.filesystem.FileMode;
    import flash.utils.ByteArray;

    public class AppdoorIpc {

        public static const STORE:String = "/data/apps";

        // ¿store del daemon presente? (si no, la HMI muestra "daemon: not connected")
        public static function daemonPresent():Boolean {
            var f:File = new File(STORE);
            return f.exists && f.isDirectory;
        }

        // Apps commiteadas (ACTIVE) desde manifest.json. El manifest NO trae name -> se muestra id.
        public static function readActive():Array {
            var out:Array = [];
            var f:File = new File(STORE + "/manifest.json");
            if (!f.exists) return out;
            try {
                var arr:Array = parseManifestApps(readText(f));
                for (var i:int = 0; i < arr.length; i++) out.push(arr[i]);
            } catch (e:Error) {
                trace("APPDOOR-IPC: readActive " + e.message);
            }
            return out;
        }

        // Packages pendientes de consentimiento desde staging/<pkg>/.appdoor-meta.
        public static function readStaged():Array {
            var out:Array = [];
            var stg:File = new File(STORE + "/staging");
            if (!stg.exists || !stg.isDirectory) return out;
            var dirs:Array = stg.getDirectoryListing();
            for (var i:int = 0; i < dirs.length; i++) {
                var dir:File = dirs[i];
                if (!dir.isDirectory) continue;
                if (dir.name.charAt(0) == ".") continue;
                var meta:File = dir.resolvePath(".appdoor-meta");
                if (!meta.exists) continue;
                try {
                    var kv:Object = parseMeta(readText(meta));
                    out.push({
                        pkg: dir.name,
                        name: (kv.id != null && kv.id != "") ? String(kv.id) : dir.name,
                        version: (kv.version != null) ? String(kv.version) : "?",
                        status: "STAGED",
                        sha: (kv.install_sha != null) ? String(kv.install_sha) : ""
                    });
                } catch (e2:Error) {
                    trace("APPDOOR-IPC: readStaged " + dir.name + " " + e2.message);
                }
            }
            return out;
        }

        // Consentimiento: escribir install_sha en requests/<pkg>.approve (el daemon lo compara + commitea).
        public static function approve(pkg:String, installSha:String):Boolean {
            try {
                var req:File = new File(STORE + "/requests");
                var ap:File = req.resolvePath(pkg + ".approve");
                var fs:FileStream = new FileStream();
                fs.open(ap, FileMode.WRITE);
                fs.writeUTFBytes(installSha);
                fs.close();
                return true;
            } catch (e:Error) {
                trace("APPDOOR-IPC: approve " + pkg + " " + e.message);
                return false;
            }
        }

        public static function hasSafeMode():Boolean {
            return new File(STORE + "/state/SAFE_MODE").exists;
        }

        // ¿el id de app ya está commiteado (active)? — para el progreso del consentimiento.
        public static function isActiveId(appId:String):Boolean {
            var apps:Array = readActive();
            for (var i:int = 0; i < apps.length; i++) {
                if (apps[i].pkg == appId) return true;
            }
            return false;
        }

        // ¿el package sigue en staging? (aún no commiteado)
        public static function isStaged(pkg:String):Boolean {
            var f:File = new File(STORE + "/staging/" + pkg);
            return f.exists && f.isDirectory;
        }

        // ---------------- internals ----------------

        private static function readText(f:File):String {
            var fs:FileStream = new FileStream();
            fs.open(f, FileMode.READ);
            var bytes:ByteArray = new ByteArray();
            fs.readBytes(bytes, 0, f.size);
            fs.close();
            return bytes.readUTFBytes(bytes.length);
        }

        // .appdoor-meta = lineas clave=valor (id/version/entry/entry_sha/install_sha).
        private static function parseMeta(txt:String):Object {
            var o:Object = {};
            var lines:Array = txt.split("\n");
            for (var i:int = 0; i < lines.length; i++) {
                var ln:String = lines[i];
                var eq:int = ln.indexOf("=");
                if (eq < 0) continue;
                var k:String = ln.substr(0, eq);
                var v:String = ln.substr(eq + 1);
                while (v.length > 0 && v.charAt(v.length - 1) == "\r") v = v.substring(0, v.length - 1);
                o[k] = v;
            }
            return o;
        }

        // Parser manual del manifest (formato fijo del daemon; sin dependencia de air.JSON):
        // {"schema_version":1,"apps":[{...},{...}]}  ->  [{pkg,name,version,release,status,sha},...]
        private static function parseManifestApps(txt:String):Array {
            var out:Array = [];
            var ai:int = txt.indexOf("\"apps\"");
            if (ai < 0) return out;
            var br:int = txt.indexOf("[", ai);
            if (br < 0) return out;
            var depth:int = 0;
            var objStart:int = -1;
            for (var i:int = br; i < txt.length; i++) {
                var c:String = txt.charAt(i);
                if (c == "{") {
                    if (depth == 0) objStart = i;
                    depth++;
                } else if (c == "}") {
                    depth--;
                    if (depth == 0 && objStart >= 0) {
                        out.push(parseAppObj(txt.substring(objStart, i + 1)));
                        objStart = -1;
                    }
                } else if (c == "]" && depth == 0) {
                    break;
                }
            }
            return out;
        }

        private static function parseAppObj(objStr:String):Object {
            return {
                pkg: jsonStr(objStr, "id"),
                name: jsonStr(objStr, "id"),   // el manifest no trae name -> se muestra id
                version: jsonStr(objStr, "version"),
                release: jsonStr(objStr, "release"),
                status: "ACTIVE",               // el manifest solo contiene apps commiteadas
                sha: jsonStr(objStr, "entry_sha")
            };
        }

        private static function jsonStr(obj:String, key:String):String {
            var k:String = "\"" + key + "\"";
            var ki:int = obj.indexOf(k);
            if (ki < 0) return "";
            var ci:int = obj.indexOf(":", ki + k.length);
            if (ci < 0) return "";
            var qi:int = obj.indexOf("\"", ci + 1);
            if (qi < 0) return "";
            var qe:int = obj.indexOf("\"", qi + 1);
            if (qe < 0) return "";
            return obj.substring(qi + 1, qe);
        }
    }
}