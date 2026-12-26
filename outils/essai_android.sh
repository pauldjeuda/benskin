#!/bin/bash
# Lance le jeu sur un telephone virtuel, appuie sur Demarrer puis sur GAZ, et prend des photos.
mkdir -p essai; P=com.pauldjeuda.benskinrush
adb install -r benskin-rush.apk || exit 1
adb logcat -c; adb shell monkey -p $P -c android.intent.category.LAUNCHER 1
sleep 75; adb exec-out screencap -p > essai/1-menu.png
S=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); L=${S%x*}; H=${S#*x}
adb shell input tap $((L/2)) $((H*86/100)); sleep 10; adb exec-out screencap -p > essai/2-depart.png
adb shell input swipe $((L*84/100)) $((H*74/100)) $((L*84/100)) $((H*74/100)) 9000; adb exec-out screencap -p > essai/3-conduite.png
adb logcat -d > essai/journal.txt; grep -iE "godot|FATAL|AndroidRuntime" essai/journal.txt | tail -60
adb shell pidof $P && echo "JEU VIVANT"
