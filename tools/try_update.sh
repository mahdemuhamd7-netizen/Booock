#!/bin/bash
# try_update.sh NAME OLD NEW FOREIGN: a new build laid over an old one on the running emulator keeps the journey, and neither
# an older build nor one signed by somebody else can take its place. One way of installing only: beside an .idsig file adb tries a
# second way after a refusal, which no player's phone does. FOREIGN: the new build, signed with another key.
n=$1; old=$2; new=$3; foreign=$4; pkg=com.teamgrefy.forgottenlibrary; bad=0
say() { if eval "$2"; then echo "PASS update $n: $1"; else echo "FAIL update $n: $1"; bad=1; fi; }
code() { adb shell dumpsys package $pkg | grep -m1 -oE "versionCode=[0-9]+" | cut -d= -f2; }
front() { adb shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q $pkg; }
save() { adb shell "cat /data/data/$pkg/files/save.json" | tr -d '\r' | sha256sum; }
open_it() { adb shell am start -W -n $pkg/com.godot.game.GodotApp > /dev/null; sleep 40; }
none=$(sha256sum < /dev/null)
adb root > /dev/null; adb wait-for-device
adb uninstall $pkg > /dev/null 2>&1
say "the old build installs" 'adb install --no-incremental "$old" 2>&1 | grep -q Success'
was=$(code); open_it; adb shell input keyevent ENTER; sleep 15; adb shell input keyevent ENTER; sleep 25
adb shell am force-stop $pkg; kept=$(save)
say "a journey is begun and saved in it" '[ "$kept" != "$none" ] && adb shell "cat /data/data/$pkg/files/save.json" | grep -q "\"started\": *true"'
say "the new build installs over it" 'adb install --no-incremental -r "$new" 2>&1 | tee /dev/stderr | grep -q Success'
now=$(code)
say "it is the newer one ($was, then $now)" '[ "$now" -gt "$was" ]'
say "the save is the same to the letter" '[ "$(save)" = "$kept" ]'
adb logcat -c; open_it
say "it opens" front
adb shell input keyevent ENTER; sleep 15
say "the journey is still there" 'front && adb shell "cat /data/data/$pkg/files/save.json" | grep -q "\"started\": *true"'
say "no crash, no script error" '! adb logcat -d | grep -E "FATAL EXCEPTION|Fatal signal|SCRIPT ERROR|save file unreadable"'
adb shell am force-stop $pkg; kept=$(save)
say "the older build is refused" 'adb install --no-incremental -r "$old" 2>&1 | tee /dev/stderr | grep -q INSTALL_FAILED_VERSION_DOWNGRADE'
say "another maker's build is refused" 'adb install --no-incremental -r "$foreign" 2>&1 | tee /dev/stderr | grep -q INSTALL_FAILED_UPDATE_INCOMPATIBLE'
say "and the game and its save are untouched" '[ "$(code)" = "$now" ] && [ "$(save)" = "$kept" ]'
adb uninstall $pkg > /dev/null
exit $bad
