import json,struct,sys,os
import numpy as np
from PIL import Image,ImageDraw,ImageFont
S='/tmp/claude-0/s/486856244045/scratchpad/'
F=ImageFont.load_default()
def load(g):
    b=open(S+'map/%s.bin'%g,'rb').read(); n=struct.unpack('<I',b[:4])[0]; h=json.loads(b[4:4+n]); o=4+n; R=[]
    for name,v,i,real,vis in h:
        p=np.frombuffer(b,'<f4',v*4,o).reshape(-1,4); o+=v*16; m=np.frombuffer(b,'<f4',v*4,o).reshape(-1,4); o+=v*16; x=np.frombuffer(b,'<i4',i,o).reshape(-1,3); o+=i*4; R.append((name,p,m,x,real,vis))
    return R
def boxes():
    import re
    try: s=open('/home/user/ga/gun_attachments/skin_parts.gd').read().split('const ROUNDS')[0]
    except OSError: return {}
    out={}
    for g,b in re.findall(r'\n\t"(\w+)": \[(.*?)\],? *(?:#.*)?(?=\n)',s): out[g]=[[float(q) for q in t.split(',')] for t in re.findall(r'\[([^\[\]]+)\]',b)]
    return out
def draw(g,W=1900,crop=None,flip=1):
    R=load(g); P=np.concatenate([r[1] for r in R]); lo=P.min(0); hi=P.max(0)
    if crop: lo=np.array([lo[0],crop[2],crop[0]]); hi=np.array([hi[0],crop[3],crop[1]])
    k=(W-60)/(hi[2]-lo[2]); H=int((hi[1]-lo[1])*k)+50; im=np.zeros((H,W,3),np.uint8)+30; T=[]
    pal=np.random.RandomState(4).rand(80,3)*.6+.4
    for i,(name,p,m,x,real,vis) in enumerate(R):
        t=p[x][:,:,:3]; nn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-12
        sh=.35+.65*np.abs(nn[:,0])+.2*nn[:,1]; T.append((t,np.clip(sh,.15,1)[:,None]*(pal[i%80] if real else np.array([1,.1,.1]))))
    t=np.concatenate([a for a,_ in T]); c=np.concatenate([a for _,a in T]); o=np.argsort(t[:,:,0].mean(1)*flip)
    I=Image.fromarray(im); D=ImageDraw.Draw(I); q=np.stack([(t[:,:,2]-lo[2])*k+45,(hi[1]-t[:,:,1])*k+5],-1)
    for j in o: D.polygon([tuple(v) for v in q[j]],fill=tuple(int(v*255) for v in np.clip(c[j],0,1)))
    st=.02 if hi[2]-lo[2]>.4 else .01
    for z in np.arange(np.ceil(lo[2]/st)*st,hi[2],st): X=(z-lo[2])*k+45; D.line([(X,0),(X,H-18)],fill=(90,90,90)); D.text((X-8,H-14),'%.2f'%z,font=F,fill='white')
    for y in np.arange(np.ceil(lo[1]/st)*st,hi[1],st): Y=(hi[1]-y)*k+5; D.line([(40,Y),(W,Y)],fill=(90,90,90)); D.text((2,Y-6),'%.2f'%y,font=F,fill='white')
    for b in boxes().get({'smg':'ga_smg'}.get(g,g),[]):
        cz,cy,hz,hy,a=b; a=np.radians(a); C=[]
        for u,v in((-1,-1),(1,-1),(1,1),(-1,1)): du,dv=u*hz,v*hy; C.append((cz+du*np.cos(a)-dv*np.sin(a),cy+du*np.sin(a)+dv*np.cos(a)))
        C=[((z-lo[2])*k+45,(hi[1]-y)*k+5) for z,y in C]; D.line(C+[C[0]],fill=(255,255,0),width=2)
    D.text((60,8),g,fill='yellow',font=ImageFont.load_default(24))
    return I
if __name__=='__main__':
    ims=[draw(g) for g in sys.argv[2:]]; W=max(i.width for i in ims); O=Image.new('RGB',(W,sum(i.height for i in ims))); y=0
    for i in ims: O.paste(i,(0,y)); y+=i.height
    O.save(S+sys.argv[1])
