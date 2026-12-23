// Registro de escenas — espejo de EngineDataSceneDatabase.
// La clave externa coincide con el modeID (applicationName) y con el targetScene de la TransitionDatabase.
package database.scene {

    import framework.scene.BaseSceneDatabase;
    import view.AppdoorView;

    public class AppdoorSceneDatabase extends BaseSceneDatabase {

        public static const data:Object = {"VIEW_MODE_APPDOOR":{
            "DEFAULT":"APPDOOR001ViewScene",
            "APPDOOR001ViewScene":[{
                "screenClass":AppdoorView,
                "layerLevel":0
            }]
        }};

        public function AppdoorSceneDatabase() {
            super();
        }

        override protected function get SCENE_LIST():Object {
            return data;
        }
    }
}
