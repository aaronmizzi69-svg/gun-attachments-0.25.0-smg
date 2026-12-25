S=/tmp/claude-0/s/486856244045/scratchpad; cd /home/user/hood/smgtest
case $1 in
w) timeout 200 xvfb-run -a -s '-screen 0 1280x720x24' godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution 1280x720 res://$2.tscn > $S/full/win_$2.log 2>&1; echo "$2 $(grep RESULT $S/full/win_$2.log)";;
p) bash $S/pg38.sh $2 1280x720 $S/pg40; echo "pages $2 $(grep RESULT $S/pg40/$2.log)";;
m) bash $S/mn38.sh $2; echo "menu $2 $(grep RESULT $S/t38/mn_$2.log)";;
a) T=260 bash $S/sf.sh $2;;
esac
