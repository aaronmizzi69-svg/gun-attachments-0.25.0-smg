# mn.sh <gun> <size> <out>
cd /home/user/hood/smgtest; mkdir -p $3
OUT=$3 GUN=$1 timeout 400 xvfb-run -a -s '-screen 0 1920x1080x24' godot --path . --rendering-driver opengl3 --audio-driver Dummy --resolution $2 res://pages.tscn > $3/$1.log 2>&1
