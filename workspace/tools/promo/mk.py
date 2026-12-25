import random
W='/tmp/claude-0/s/486856244045/scratchpad/promo/web/'
CSS='''@font-face{font-family:B;font-weight:900;font-style:italic;src:url(barlow-condensed-latin-900-italic.woff2)}@font-face{font-family:B;font-weight:700;src:url(barlow-condensed-latin-700-normal.woff2)}@font-face{font-family:B;font-weight:600;src:url(barlow-condensed-latin-600-normal.woff2)}@font-face{font-family:A;src:url(anton-latin-400-normal.woff2)}
*{box-sizing:border-box;margin:0}body{background:#07080a;color:#f4f1ea;font-family:B;font-weight:700;overflow:hidden;position:relative;width:VWpx;height:VHpx}
.a{position:absolute}.bg{inset:0;background:radial-gradient(60% 70% at 62% 45%,#3a1d08 0,#140d0a 45%,#07080a 80%)}
.grid{inset:0;background:repeating-linear-gradient(115deg,transparent 0 90px,#ffffff06 90px 92px),linear-gradient(#0000 60%,#000c)}
.slash{height:26px;width:330px;background:repeating-linear-gradient(115deg,#e0a63f 0 18px,transparent 18px 34px)}
h1{font-family:A;font-weight:400;text-transform:uppercase;line-height:1.0;letter-spacing:-1px}.gold{color:#f0b24a}
.big{background:linear-gradient(#fff,#f7e6c4 45%,#e0a63f);-webkit-background-clip:text;color:transparent}
.tag{background:#e0a63f;color:#0b0b0d;padding:4px 16px;display:inline-block;transform:skewX(-10deg);text-transform:uppercase}
.sub{color:#c9c3b6;font-weight:600}.foot{color:#8f8a80;font-weight:600;font-size:24px;letter-spacing:1px}
.bloom{mix-blend-mode:screen;filter:blur(26px) brightness(1.5) saturate(1.4);opacity:.75}.sh{filter:drop-shadow(0 26px 24px #000c)}
.card{background:linear-gradient(160deg,#1a1c21,#0d0e11);border:1px solid #ffffff18}
.shot{border:2px solid #e0a63f88;box-shadow:0 30px 80px #000d,0 0 70px #e0a63f22;object-fit:cover}'''
def gun(f,x,y,w,rot=0,bloom=1,z=1):
    s=f'left:{x}px;top:{y}px;width:{w}px;transform:rotate({rot}deg);z-index:{z};'
    return (f'<img class="a bloom" src="{f}" style="{s}">' if bloom else '')+f'<img class="a sh" src="{f}" style="{s}">'
def embers(w,h,n,seed=3,c='#ffb347'):
    r=random.Random(seed); return ''.join('<i class="a" style="left:%dpx;top:%dpx;width:%.1fpx;height:%.1fpx;border-radius:50%%;background:%s;opacity:%.2f;box-shadow:0 0 12px %s;filter:blur(%.1fpx);z-index:%d"></i>'%(r.random()*w,r.random()*h,a:=r.choice([2,3,3,4,6,9]),a,c,r.uniform(.25,.95),c,0 if a<5 else 2.5,r.choice([0,6])) for _ in range(n))
def page(n,w,h,b): open(W+n+'.html','w').write('<!doctype html><meta charset=utf8><style>'+CSS.replace('VW',str(w)).replace('VH',str(h))+'</style><body>'+b)
FOOT=lambda x,y,t="LITERALLYAARON'S GUN OVERHAUL  ·  STEAM WORKSHOP":f'<div class="a foot" style="left:{x}px;top:{y}px">{t}</div>'
BG='<div class="a bg"></div><div class="a grid"></div>'
# 1 key art
page('1_key_art',1920,1080,BG+gun('h_type.png',800,58,800,-7)+gun('h_ar15.png',1060,752,790,5)+gun('h_deagle.png',60,640,420,-6)+gun('h_smg.png',560,676,450,8)+gun('h_ak47.png',850,300,1190,-8,1,3)+embers(1920,1080,130)+
'''<div class="a slash" style="left:70px;top:64px"></div><div class="a" style="left:66px;top:104px;z-index:5"><div style="font-size:38px;letter-spacing:3px" class="gold">LITERALLYAARON'S</div><h1 class="big" style="font-size:204px;margin-top:4px;line-height:.98">Gun<br>Overhaul</h1></div>
<div class="a" style="left:0;right:0;bottom:0;height:150px;background:linear-gradient(transparent,#000e 60%);z-index:5"></div><div class="a" style="left:70px;bottom:34px;z-index:6;font-size:46px;text-transform:uppercase;white-space:pre"><b class="gold">18</b> new guns   <b class="gold">45</b> attachments   <b class="gold">54</b> skins   <b class="gold">1</b> shooting range</div><div class="a tag" style="right:70px;bottom:38px;font-size:38px;z-index:6">0.40.0 out now</div>''')
# 2 roster
R=[('ak47','AK-47',1),('ar15','AR-15',0),('battle_rifle','Battle Rifle',1),('lmg','LMG',0),('heavy_mg','Heavy MG',1),('sniper_rifle','DKS-501',0),('hunting_rifle','Hunting Rifle',1),('typewriter','Typewriter',1),('smg','SMG',0),('pump_shotgun','Pump Shotgun',1),('sawn_off','Sawn-Off',0),('crossbow','Crossbow',1),('deagle','Desert Eagle',0),('magnum','Magnum',1),('navy_revolver','Navy Revolver',1),('duty_pistol','Duty Pistol',1),('machine_pistol','Machine Pistol',0),('homemade_pistol','Home-made Pistol',0)]
c=''
for i,(g,n,new) in enumerate(R):
    c+=f'<div class="card" style="position:relative;height:262px;background:radial-gradient(75% 60% at 50% 40%,#4a4f5a,#1a1c22 85%)"><img class="sh" src="bare_{g}.png" style="filter:brightness(1.45) contrast(1.06) drop-shadow(0 14px 12px #000a);position:absolute;left:18px;top:16px;width:calc(100% - 36px);height:182px;object-fit:contain"><div style="position:absolute;left:18px;bottom:10px;font-size:30px;text-transform:uppercase">{n}</div>'+('<div class="tag" style="position:absolute;right:16px;bottom:14px;font-size:20px;padding:2px 9px">New</div>' if new else '')+'</div>'
page('2_eighteen_guns',1920,1080,BG+f'<div class="a slash" style="right:60px;top:60px"></div><h1 class="a big" style="left:58px;top:26px;font-size:128px">Eighteen guns</h1><div class="a sub" style="left:830px;top:104px;font-size:42px">Ten of them brand new. All with their own reloads.</div><div class="a" style="left:60px;right:60px;top:206px;display:grid;grid-template-columns:repeat(6,1fr);gap:14px">{c}</div>'+FOOT(60,1036))
# 3 skins
K=[('h_ak47.png','Eruption','Magma + Molten Core','#ff7a1a'),('h_ar15.png','Absolute Zero','Black Frost + Icicles','#7cc8ff'),('h_type.png','Overcharge','Storm + Plasma Coil','#7f86ff'),('h_smg.png','Insert Coin','Neon Nights + High Score','#ff3fb4'),('h_deagle.png','Kingpin','Solid Gold + Royal','#ffc83d'),('h_duty.png','Wyrm',"Dragon Scale + Dragon's Eye",'#3fe08a')]
c=''
for f,n,d,k in K: c+=f'<div style="position:relative;height:392px;overflow:hidden;border:1px solid {k}66;background:radial-gradient(70% 70% at 50% 42%,{k}38,#0b0c0f 90%)">'+''.join(f'<img class="{q}" src="{f}" style="position:absolute;left:34px;top:26px;width:calc(100% - 68px);height:246px;object-fit:contain">' for q in('bloom','sh'))+f'<div style="position:absolute;left:24px;bottom:14px"><div style="font-family:A;font-weight:400;font-size:50px;text-transform:uppercase;color:{k}">{n}</div><div class="sub" style="font-size:30px;margin-top:-4px">{d}</div></div></div>'
page('3_skins',1920,1080,BG+f'<h1 class="a big" style="left:58px;top:26px;font-size:128px">54 skins</h1><div class="a" style="left:580px;top:50px;font-size:42px;line-height:1.12">Match a gun skin with an attachment skin.<br><span class="gold">Get a named set with light running along the whole gun.</span></div><div class="a" style="left:60px;right:60px;top:206px;display:grid;grid-template-columns:repeat(3,1fr);gap:16px">{c}</div>'+FOOT(60,1036,'EARN THEM WITH KILLS AND RANGE MEDALS  ·  YOURS IN EVERY SAVE  ·  OTHER PLAYERS SEE THEM'))
def feat(n,head,lines,img,extra='',iw=1180,ix=690,iy=130,pos='center'):
    l=''.join(f'<div style="display:flex;gap:18px;margin-top:22px"><i style="width:14px;min-width:14px;height:34px;background:#e0a63f;transform:skewX(-14deg);margin-top:8px"></i><span>{x}</span></div>' for x in lines)
    page(n,1920,1080,BG+f'<img class="a shot" src="{img}" style="left:{ix}px;top:{iy}px;width:{iw}px;height:{int(iw*9/16)}px;object-position:{pos}">'+extra+f'<div class="a slash" style="left:62px;top:70px"></div><h1 class="a big" style="left:58px;top:118px;font-size:132px;white-space:pre-line">{head}</h1><div class="a" style="left:62px;top:440px;width:560px;font-size:42px;line-height:1.14">{l}</div>'+FOOT(60,1026))
feat('4_gunsmith','Build it\nyour way',['45 attachments, from silencers to a cut plastic bottle','See what every part does before you fit it','Turn it, zoom in, click a part','Save builds and refit them in one click'],'../mn/smg_full.png',iy=190)
feat('5_shooting_range','Step into\nthe range',['Your own gun, parts and skin, in first person','Pop-ups, Bullseye and Movers','Bronze, silver and gold medals','Never costs you a single round'],'../f/heavy_mg/073.png','',iy=190)

# 6 animations
V=[('../f/r_lmg/039.png','The LMG\'s cover opens','60% 40%,1.3'),('../f/r_sawn/073.png','The Sawn-Off drops its shells','78% 60%,1.35'),('../f/crossbow/056.png','The crossbow string is drawn by hand','50% 78%,1.5'),('../f/i_ak47/027.png','Press N to inspect any gun','62% 50%,1.35')]
c=''
for f,n,z in V:
    o,k=z.split(','); c+=f'<div class="shot" style="position:relative;height:392px;overflow:hidden"><img src="{f}" style="width:100%;height:100%;object-fit:cover;filter:brightness(1.25);transform-origin:{o};transform:scale({k})"><div style="position:absolute;left:0;right:0;bottom:0;padding:40px 24px 12px;background:linear-gradient(transparent,#000d 60%);font-size:40px;text-transform:uppercase">{n}</div></div>'
page('6_animations',1920,1080,BG+f'<h1 class="a big" style="left:58px;top:26px;font-size:128px">It really moves</h1><div class="a" style="left:890px;top:50px;font-size:42px;line-height:1.12">New first-person reloads, draws and inspects.<br><span class="gold">Most guns have two or more reloads, so it stays fresh.</span></div><div class="a" style="left:60px;right:60px;top:206px;display:grid;grid-template-columns:repeat(2,1fr);gap:16px">{c}</div>'+FOOT(60,1036))
# 7 thumbnail
page('7_workshop_thumbnail',1024,1024,'<div class="a bg" style="background:radial-gradient(70% 60% at 50% 60%,#6b2f08 0,#1c100a 55%,#07080a 95%)"></div><div class="a grid"></div>'+gun('h_ak47.png',-30,500,1090,-9,1,3)+gun('h_ar15.png',500,866,480,4)+gun('h_deagle.png',40,800,260,-6)+embers(1024,1024,70)+'''<div class="a" style="left:0;right:0;top:44px;text-align:center;z-index:5"><div class="gold" style="font-size:42px;letter-spacing:4px">LITERALLYAARON'S</div><h1 class="big" style="font-size:206px;line-height:.97">Gun<br>Overhaul</h1></div>''')
