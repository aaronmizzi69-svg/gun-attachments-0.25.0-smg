S=/tmp/claude-0/s/486856244045/scratchpad; cd /home/user/hood/smgtest
timeout ${T:-170} xvfb-run -a godot --path . --rendering-driver opengl3 --audio-driver Dummy res://studio.tscn > $OUT.log 2>&1; grep -hE 'STUDIO|SCRIPT|SHADER' $OUT.log
