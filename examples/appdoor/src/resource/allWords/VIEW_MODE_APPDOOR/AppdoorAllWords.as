// AllWords (i18n) de la instaladora. Registra un XML (XLIFF) por locale; las variantes de un
// mismo idioma comparten fichero. Los XML se despliegan en
// hmi_contents/resource/allWords/Appdoor/ (fuente: appdoor-hmi/allwords-staging/).
package resource.allWords.VIEW_MODE_APPDOOR {

    import framework.resource.AllWordsManager;
    import framework.resource.IAllWordsCreator;

    public class AppdoorAllWords implements IAllWordsCreator {

        private static const DIR:String = "resource/allWords/Appdoor/20FHI_Allwords_Appdoor_";

        // locale (SystemLanguage.langCodeIdArray) -> idioma del fichero
        private static const FILES:Array = [
            ["us-en", "English"], ["au-en", "English"], ["gb-en", "English"], ["jp-en", "English"],
            ["us-fr", "French"], ["fr-fr", "French"],
            ["es-es", "Spanish"], ["us-es", "Spanish"],
            ["de-de", "German"], ["nl-nl", "Dutch"], ["it-it", "Italian"], ["se-sv", "Swedish"],
            ["pl-pl", "Polish"], ["gr-el", "Greek"], ["cz-cs", "Czech"], ["ru-ru", "Russian"],
            ["pt-pt", "Portuguese"], ["no-no", "Norwegian"], ["dk-da", "Danish"], ["fi-fi", "Finnish"],
            ["ua-uk", "Ukrainian"], ["tr-tr", "Turkish"], ["hu-hu", "Hungarian"], ["sk-sk", "Slovak"],
            ["ro-ro", "Romanian"], ["sa-ar", "Arabic"], ["cn-zh", "Simplified_Chinese"],
            ["tw-zh", "Traditional_Chinese"], ["il-he", "Hebrew"], ["jp-ja", "Japanese"],
            ["jp-ko", "Korean"], ["my-ms", "Malay"], ["id-id", "Indonesian"], ["th-th", "Thai"],
            ["vn-vi", "Vietnamese"]
        ];

        private static var _allWords:AllWordsManager = null;

        public function AppdoorAllWords() {
            super();
        }

        public function get allWordsManager():AllWordsManager {
            return _allWords;
        }

        public function create(param1:String):void {
            if (param1 == null || param1 == "") {
                return;
            }
            if (_allWords == null) {
                _allWords = new AllWordsManager();
                for (var i:int = 0; i < FILES.length; i++) {
                    _allWords.addAllWordsFile(FILES[i][0], DIR + FILES[i][1] + ".xml", param1);
                }
            }
        }

        public function dispose():void {
            _allWords = null;
        }
    }
}
