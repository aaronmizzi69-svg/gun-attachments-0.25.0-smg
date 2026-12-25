S=/tmp/claude-0/s/486856244045/scratchpad; cd /home/user/hood/smgtest
GUN=$1 A=${A-woodland} B=${B-hazard} OUT=$S/sf2 timeout ${T:-110} xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://skin_fp.tscn > $S/sf2/$1.log 2>&1
echo "$1 $(grep RESULT $S/sf2/$1.log)"
