#!/bin/bash
# try_on_phone.sh NAME APK SHOTS: plays an APK on the running emulator as a finger would, and fails if it stops,
# leaves the screen, raises a script error, or forgets the save. Needs adb and an image that lets it be root.
n=$1; apk=$2; out=$3; pkg=com.teamgrefy.forgottenlibrary; bad=0
say() { if eval "$2"; then echo "PASS $n: $1"; else echo "FAIL $n: $1"; bad=1; fi; }
shot() { adb exec-out screencap -p > "$out/$n-$1.png"; }
front() { adb shell dumpsys activity activities | grep -E "ResumedActivity" | grep -q $pkg; }
# a picture of one dark colour packs to almost nothing; the title and the library do not
drawn() { [ "$(stat -c %s "$out/$n-$1.png")" -gt 200000 ]; }
kept() { adb shell "find /data/data/$pkg /data/user/0/$pkg -name save.json 2>/dev/null" | grep -q save.json; }
adb root > /dev/null; adb wait-for-device
adb uninstall $pkg > /dev/null 2>&1
adb logcat -c
adb shell settings put secure immersive_mode_confirmations confirmed
say "installs" 'adb install "$apk" 2>&1 | tee /dev/stderr | grep -q Success'
open_it() { adb shell am start -W -n $pkg/com.godot.game.GodotApp | grep -E "Status|TotalTime"; sleep 40; }
open_it; shot 1-opened
adb shell dumpsys window displays | grep -m1 -o "cur=[0-9x]*"
say "opens and stays" front
adb shell input keyevent ENTER; sleep 15; shot 2-menu
adb shell input keyevent ENTER; sleep 25; shot 3-began
say "the menu is drawn" 'drawn 2-menu'
say "the journey is saved" kept
for i in 1 2 3 4 5 6 7 8; do adb shell input tap 960 500; sleep 2; done; shot 4-library
say "the library is drawn" 'drawn 4-library'
adb shell input keyevent BACK; sleep 6; shot 5-back
say "the back button does not throw him out" front
adb shell input keyevent HOME; sleep 5; adb shell am start -n $pkg/com.godot.game.GodotApp > /dev/null; sleep 12; shot 6-returned
say "comes back after the home button" front
adb shell am force-stop $pkg; open_it; adb shell input keyevent ENTER; sleep 10; shot 7-again
say "opens again with its save" 'front && kept'
adb logcat -d > "$out/$n-log.txt"
say "no crash" '! grep -E "FATAL EXCEPTION|Fatal signal|SCRIPT ERROR|ANR in $pkg" "$out/$n-log.txt"'
grep -E "godot *:" "$out/$n-log.txt" | grep -iE "opengl|error" | sort | uniq -c | sort -rn | head -12
exit $bad
