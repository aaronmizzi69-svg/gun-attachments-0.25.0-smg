#!/bin/sh
# switch.sh: the gun-switching test, a few guns at a time (run.sh copies the mod in first)
cd "$(dirname "$0")"
for g in shotgun sawn_off smg rifle ar15 lmg sniper_rifle pistol deagle machine_pistol homemade_pistol battle_rifle duty_pistol pump_shotgun navy_revolver crossbow hunting_rifle typewriter heavy_mg; do echo $g; done | xargs -P 4 -I{} sh -c 'SW={} timeout 280 godot --headless --path . res://switch.tscn > /tmp/hood_switch_{}.log 2>&1'
grep -hE '^ok|FAIL|SCRIPT ERROR|RESULT|---' /tmp/hood_switch_*.log | cut -c1-260
