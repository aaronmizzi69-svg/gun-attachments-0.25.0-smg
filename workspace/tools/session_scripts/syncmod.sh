A=/home/user/ga/gun_attachments; M=/home/user/hood/smgtest/mods/gun_attachments
cp $A/*.gd $A/*.json $M/; cp /home/user/hood/smgtest/ga_test.gd.txt $M/ga_test.gd; cp $A/guns/*.gd $M/guns/; cp -ru $A/models $M/; mkdir -p $M/headshots; cp $A/headshots/*.gd $M/headshots/
for g in $A/guns/*/; do cp -r $g $M/guns/; done; true
