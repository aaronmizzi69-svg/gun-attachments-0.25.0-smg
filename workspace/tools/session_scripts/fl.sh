S=/tmp/claude-0/s/486856244045/scratchpad; cd /home/user/hood/smgtest; mkdir -p $OUT; rm -f $OUT/*.png
timeout 420 xvfb-run -a -s '-screen 0 1920x1080x24' godot --fixed-fps 30 --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1920x1080 res://film40.tscn > $OUT.log 2>&1; grep -hE 'FILM|SCRIPT|SHADER|FAIL' $OUT.log
