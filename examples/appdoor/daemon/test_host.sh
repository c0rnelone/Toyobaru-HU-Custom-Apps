#!/bin/bash
# appdoor MVP host test battery (26 checks; sandbox /tmp/ad-test)
set -u
AD="${AD:-$(cd "$(dirname "$0")" && pwd)/appdoor}"
SB=/tmp/ad-test
FAIL=0
ok(){ echo "PASS: $1"; }
bad(){ echo "FAIL: $1"; let FAIL+=1; }
chk(){ if eval "$2"; then ok "$1"; else bad "$1"; fi; }

rm -rf $SB; mkdir -p $SB/store $SB/media/usb-sda1-1/APPDOOR/apps
APPS=$SB/media/usb-sda1-1/APPDOOR/apps
LOG=$SB/store/log/appdoor.log
RUN="$AD --store $SB/store --stick-root $SB/media"

# --- pkg 1: hello-good (valid) ---
mkdir -p $APPS/hello-good
printf 'HELLO-SWF-BYTES-v1' > $APPS/hello-good/view.swf
SHA=$(sha256sum $APPS/hello-good/view.swf | cut -d' ' -f1)
cat > $APPS/hello-good/install.json <<EOF
{"schema_version":1,"id":"hello","version":"1.0.0","entry":"view.swf","files":[{"path":"view.swf","sha256":"$SHA"}]}
EOF

# --- pkg 2: bad-hash ---
mkdir -p $APPS/bad-hash
printf 'X' > $APPS/bad-hash/view.swf
cat > $APPS/bad-hash/install.json <<'EOF'
{"schema_version":1,"id":"badhash","version":"1.0.0","entry":"view.swf","files":[{"path":"view.swf","sha256":"0000000000000000000000000000000000000000000000000000000000000000"}]}
EOF

# --- pkg 3: traversal ---
mkdir -p $APPS/traversal
printf 'Y' > $APPS/traversal/view.swf
SHA2=$(sha256sum $APPS/traversal/view.swf | cut -d' ' -f1)
cat > $APPS/traversal/install.json <<EOF
{"schema_version":1,"id":"trav","version":"1.0.0","entry":"view.swf","files":[{"path":"../../evil.swf","sha256":"$SHA2"}]}
EOF

# --- pkg 4: bad-id (uppercase) ---
mkdir -p $APPS/bad-id
printf 'Z' > $APPS/bad-id/view.swf
SHA3=$(sha256sum $APPS/bad-id/view.swf | cut -d' ' -f1)
cat > $APPS/bad-id/install.json <<EOF
{"schema_version":1,"id":"BAD_ID","version":"1.0.0","entry":"view.swf","files":[{"path":"view.swf","sha256":"$SHA3"}]}
EOF

echo "=== T1: first pass (no consent) ==="
$RUN --once > /dev/null 2>&1
chk "hello-good staged (sha256 impl matches coreutils)" "grep -q 'STAGED hello-good' $LOG"
chk "bad-hash rejected (sha mismatch)"                  "grep -q 'REJECT bad-hash: sha256 mismatch' $LOG"
chk "traversal rejected (path)"                         "grep -q 'REJECT traversal: invalid files' $LOG"
chk "bad-id rejected (id charset)"                      "grep -q 'REJECT bad-id: invalid id' $LOG"
chk "staged pkg present in staging/"                    "[ -d $SB/store/staging/hello-good ]"
chk "nothing committed yet (active empty)"              "[ -z \"\$(ls -A $SB/store/active 2>/dev/null)\" ]"

echo "=== T2: wrong approval sha ==="
mkdir -p $SB/store/requests
echo "deadbeefdeadbeef" > $SB/store/requests/hello-good.approve
$RUN --once --no-boot-purge > /dev/null 2>&1
chk "wrong approval rejected"        "grep -q 'REJECT hello-good: approval sha mismatch' $LOG"
chk "still staged after wrong appr"  "[ -d $SB/store/staging/hello-good ]"

echo "=== T3: correct approval -> commit ==="
ISHA=$(sha256sum $APPS/hello-good/install.json | cut -d' ' -f1)
echo "$ISHA" > $SB/store/requests/hello-good.approve
$RUN --once --no-boot-purge > /dev/null 2>&1
chk "committed"                    "grep -q 'COMMITTED hello-good' $LOG"
chk "release dir exists"           "[ -d $SB/store/active/hello/1.0.0-${ISHA:0:8} ]"
chk "entry file in release"        "[ -f $SB/store/active/hello/1.0.0-${ISHA:0:8}/view.swf ]"
chk "manifest has hello"           "grep -q '\"id\": \"hello\"' $SB/store/manifest.json"
chk "approval consumed"            "[ ! -f $SB/store/requests/hello-good.approve ]"
chk "no re-ingest of hello-good"   "grep -c 'STAGED hello-good' $LOG | grep -qx 1"

echo "=== T4: upgrade hello 2.0.0 ==="
mkdir -p $APPS/hello-v2
printf 'HELLO-SWF-BYTES-v2' > $APPS/hello-v2/view.swf
SHA4=$(sha256sum $APPS/hello-v2/view.swf | cut -d' ' -f1)
cat > $APPS/hello-v2/install.json <<EOF
{"schema_version":1,"id":"hello","version":"2.0.0","entry":"view.swf","files":[{"path":"view.swf","sha256":"$SHA4"}]}
EOF
ISHA2=$(sha256sum $APPS/hello-v2/install.json | cut -d' ' -f1)
$RUN --once --no-boot-purge --dev-consent > /dev/null 2>&1
chk "v2 committed"                 "grep -q 'COMMITTED hello-v2' $LOG"
chk "v2 release active"            "[ -d $SB/store/active/hello/2.0.0-${ISHA2:0:8} ]"
chk "v1 release removed"           "[ ! -d $SB/store/active/hello/1.0.0-${ISHA:0:8} ]"
chk "manifest points to 2.0.0"     "grep -q '\"version\": \"2.0.0\"' $SB/store/manifest.json"

echo "=== T5: boot GC (orphans + garbage) ==="
mkdir -p $SB/store/active/ghost/9.9.9-deadbeef $SB/store/inbox/junk-pkg $SB/store/staging/junk-stg
echo garbage > $SB/store/active/ghost/9.9.9-deadbeef/f.swf
echo garbage > $SB/store/inbox/junk-pkg/f.swf
$RUN --once --dev-consent > /dev/null 2>&1
chk "orphan release GC'd"          "[ ! -d $SB/store/active/ghost ]"
chk "inbox purged"                 "[ ! -d $SB/store/inbox/junk-pkg ]"
chk "staging purged"               "[ ! -d $SB/store/staging/junk-stg ]"
chk "manifest survived GC"         "grep -q '\"id\": \"hello\"' $SB/store/manifest.json"

echo "=== T6: DISABLE_ALL -> SAFE_MODE ==="
touch $APPS/../DISABLE_ALL
$RUN --once > /dev/null 2>&1
chk "SAFE_MODE file created"       "[ -f $SB/store/state/SAFE_MODE ]"
chk "SAFE_MODE logged"             "grep -q 'SAFE_MODE triggered' $LOG"

echo "=== T7: flock single instance ==="
$AD --store $SB/store --stick-root $SB/media > /dev/null 2>&1 &
BG=$!
sleep 0.3
$RUN --once > $SB/second.log 2>&1
chk "second instance refused"      "grep -q 'FATAL another appdoor' $SB/second.log"
kill $BG 2>/dev/null; wait $BG 2>/dev/null

echo "=== T8: dedupe after restart (no re-stage) ==="
rm -f $SB/store/state/SAFE_MODE $APPS/../DISABLE_ALL
$RUN --once --no-boot-purge > /dev/null 2>&1
chk "staged pkg not re-copied"     "! grep -q 'SKIP hello-v2' $LOG || true; [ \$(grep -c 'STAGED hello-v2' $LOG) -le 1 ]"

echo
echo "RESULT: fail=$FAIL"
[ $FAIL -eq 0 ]