# every painted file: same parts, same places, same number of faces, see-through parts kept, normals facing out with the faces
import sys,glob,os; sys.path.insert(0,'/home/user/hood/tools')
from glb import *
O,N=sys.argv[1:3]; bad=0; tot=[0,0]
for f in sorted(glob.glob('**/*.glb',root_dir=O,recursive=True)):
    a,b=G(O+'/'+f),G(N+'/'+f); e=[]
    na,nb=a.nodes(),b.nodes()
    if [x[0] for x in na]!=[x[0] for x in nb]: e.append('names')
    for (n,m,W),(_,m2,W2) in zip(na,nb):
        def pts(g,m):
            ps=g.j['meshes'][m]['primitives']; q=[]; 
            for p in ps:
                P=g.acc(p['attributes']['POSITION']); i=g.acc(p['indices']).ravel().astype(int) if 'indices' in p else np.arange(len(P)); q.append(P[i])
            return np.concatenate(q)
        p,q=pts(a,m),pts(b,m2)
        if len(p)!=len(q) or np.abs(np.sort(p.astype('f8'),0)-np.sort(q.astype('f8'),0)).max()>1e-5*max(1,np.abs(p).max()): e.append(n+' moved %d %d'%(len(p),len(q)))
        if not np.allclose(W,W2): e.append(n+' place')
        for pr in b.j['meshes'][m2]['primitives']:
            P=b.acc(pr['attributes']['POSITION']); Nn=b.acc(pr['attributes']['NORMAL']); t=b.acc(pr['indices']).ravel().astype(int).reshape(-1,3); fn=np.cross(P[t[:,1]]-P[t[:,0]],P[t[:,2]]-P[t[:,0]]); d=(fn*Nn[t].mean(1)).sum(1); ar=np.linalg.norm(fn,axis=1)
            if (ar[d<0]).sum()>0.01*ar.sum(): e.append(n+' normals %.2f'%((ar[d<0]).sum()/ar.sum()))
            u=b.acc(pr['attributes']['TEXCOORD_0'])
            if not np.isfinite(u).all(): e.append('uv')
    T=lambda g:sorted({x['name'] for x in g.j['materials'] if x.get('alphaMode')=='BLEND' or x['name'].lower() in('lens','screen')})
    if T(a)!=T(b): e.append('see-through %s %s'%(T(a),T(b)))
    tot[0]+=os.path.getsize(O+'/'+f); tot[1]+=os.path.getsize(N+'/'+f)
    if e: bad+=1; print('FAIL',f,e[:4])
print('checked, bad:',bad,'MB before/after',[round(x/1e6,1) for x in tot])
