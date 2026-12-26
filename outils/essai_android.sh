#!/bin/bash
# Lance le jeu sur un telephone virtuel, demarre une course, tient GAZ, et ecrit de petites photos dans le journal.
P=com.pauldjeuda.benskinrush; mkdir -p essai
photo() { adb exec-out screencap -p > essai/$1.png; convert essai/$1.png -resize 300x -quality 60 essai/$1.jpg; echo "PHOTO $1 $(base64 -w0 essai/$1.jpg)"; }
which convert >/dev/null || (sudo apt-get update -qq; sudo apt-get install -y -qq imagemagick >/dev/null)
adb install -r benskin-rush.apk || exit 1
adb shell settings put secure immersive_mode_confirmations confirmed
adb shell settings put global window_animation_scale 0; sleep 45
adb shell input keyevent 82; adb logcat -c
for essai in 1 2 3; do
  adb shell am start -W -n $P/com.godot.game.GodotAppLauncher; sleep 100
  adb shell pidof $P && break; echo "ferme, essai $essai"
done
photo menu
S=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); L=${S%x*}; H=${S#*x}
adb shell input tap $((L/2)) $((H*85/100)); sleep 25; photo depart
adb shell input swipe $((L*84/100)) $((H*73/100)) $((L*84/100)) $((H*73/100)) 25000; photo conduite
adb logcat -d > essai/journal.txt
grep -E "godot *:|AndroidRuntime|FATAL|Fatal signal" essai/journal.txt | cut -c1-260 | head -80
adb shell pidof $P > /dev/null && echo "JEU VIVANT" || { echo "JEU FERME"; exit 1; }
