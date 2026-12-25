#!/bin/sh
# run.sh <gun_attachments folder> [frames folder]: copies the mod's gun scripts in and runs the test
cd "$(dirname "$0")"; mkdir -p mods/gun_attachments/guns; cp "$1"/guns/*.gd mods/gun_attachments/guns/; for g in smg lmg ar15 sniper_rifle rifle deagle machine_pistol homemade_pistol sawn_off shotgun battle_rifle duty_pistol pump_shotgun navy_revolver crossbow hunting_rifle typewriter heavy_mg ak47 magnum inspect; do cp -r "$1"/guns/$g mods/gun_attachments/guns/; done; cp "$1"/*.gd mods/gun_attachments/ 2>/dev/null; cp ga_test.gd.txt mods/gun_attachments/ga_test.gd; cp -r "$1"/models "$1"/*.json mods/gun_attachments/
touch mods/.gdignore; rm mods/.gdignore
godot --headless --path . --import 2>&1 | grep -E 'SCRIPT ERROR|Parse Error' | sort -u
# without a frames folder nothing is drawn (seconds); with one, every frame is (minutes)
F='^ok|FAIL|RESULT|SCRIPT ERROR|---|animations|\[(smg|lmg|ar15|sniper_rifle|deagle|machine_pistol|homemade_pistol|sawn_off)\] (ERR|first)|at: GDS'
for t in run guns variety mags held shells; do
  if [ -n "$2" ]; then OUT="$2" timeout 900 xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://$t.tscn > /tmp/hood_$t.log 2>&1 &
  else timeout 60 godot --headless --path . res://$t.tscn > /tmp/hood_$t.log 2>&1 & fi
done; wait
grep -hE "$F" /tmp/hood_run.log /tmp/hood_guns.log /tmp/hood_variety.log /tmp/hood_mags.log /tmp/hood_held.log /tmp/hood_shells.log | cut -c1-240
