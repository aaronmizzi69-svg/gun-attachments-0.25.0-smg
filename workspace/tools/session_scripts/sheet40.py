from PIL import Image,ImageDraw,ImageFont
import numpy as np,re
S='/tmp/claude-0/s/486856244045/scratchpad/'
F=lambda n:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',n)
src=open('/home/user/ga/gun_attachments/skins.gd').read(); N=dict(re.findall(r'\n\t"([a-z_]+)": \{"name": "([^"]+)"',src))
G={'smg':'SMG','lmg':'LMG','ar15':'AR-15','sniper_rifle':'DKS-501','deagle':'Desert Eagle','homemade_pistol':'Home-made Pistol','sawn_off':'Sawn-Off','heavy_mg':'Heavy MG','ak47':'AK-47'}
L=[l.split() for l in open(S+'pairs40')]
W,H=620,330; o=Image.new('RGB',(W*3+40,110+7*(H+10)),(20,22,26)); D=ImageDraw.Draw(o)
D.text((24,16),"Every gun, nothing fitted: gun skin on the gun, attachment skin on its own parts",font=F(30),fill='white'); D.text((24,62),'Gun Attachments 0.40.0',font=F(20),fill=(222,168,72))
for i,(g,a,b) in enumerate(L):
    im=Image.open(S+'sf2/%s~none~none_side.png'%g).convert('RGB'); q=np.asarray(im).astype(int); bg=q[2,2]; m=np.abs(q-bg).sum(2)>14; y,x=np.where(m)
    al=Image.fromarray((m*255).astype('uint8')); bx=(x.min(),y.min(),x.max()+1,y.max()+1); c=im.crop(bx); al=al.crop(bx); k=min((W-50)/c.width,(H-80)/c.height); sz=(int(c.width*k),int(c.height*k))
    c=c.resize(sz,Image.LANCZOS); al=al.resize(sz,Image.LANCZOS); X=15+i%3*(W+5); Y=100+i//3*(H+10); D.rectangle((X,Y,X+W-5,Y+H),fill=(44,48,55)); o.paste(c,(X+(W-sz[0])//2,Y+12+(H-70-sz[1])//2),al)
    D.text((X+14,Y+H-52),G.get(g,g.replace('_',' ').title()),font=F(20),fill='white'); D.text((X+14,Y+H-27),'%s  +  %s'%(N[a],N[b]),font=F(16),fill=(222,168,72))
o.save('/home/user/skins_on_every_gun_0.40.0.png')
fp=[('ar15','side')]
