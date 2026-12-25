"""Poses of an animated .glb at a moment (numpy): used by build_guns_38.py."""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import *
import numpy as np
import numpy as np
def quat(q):
    x,y,z,w=q/np.linalg.norm(q); return np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]])
class An:
    def __init__(s,g):
        s.g=g; s.N=g.j['nodes']; s.par={c:i for i,x in enumerate(s.N) for c in x.get('children',[])}; s.ch={}
        a=g.j['animations'][0]
        for c in a['channels']:
            p=a['samplers'][c['sampler']]; s.ch[(c['target']['node'],c['target']['path'])]=(g.acc(p['input']).ravel(),g.acc(p['output']).astype(float))
    def val(s,i,k,t,d):
        if (i,k) not in s.ch: return np.array(s.N[i].get(k,d),float)
        T,V=s.ch[(i,k)]; 
        if k=='rotation':
            n=min(max(np.searchsorted(T,t)-1,0),len(T)-2) if len(T)>1 else 0
            if len(T)<2: return V[0]
            f=np.clip((t-T[n])/(T[n+1]-T[n]),0,1); b=V[n+1]*(1 if V[n]@V[n+1]>=0 else -1); return V[n]*(1-f)+b*f
        return np.array([np.interp(t,T,V[:,c]) for c in range(V.shape[1])])
    def loc(s,i,t):
        x=s.N[i]
        if 'matrix' in x and not any((i,k) in s.ch for k in ('translation','rotation','scale')): return np.array(x['matrix'],float).reshape(4,4).T
        M=np.eye(4); M[:3,:3]=quat(s.val(i,'rotation',t,[0,0,0,1]))*s.val(i,'scale',t,[1,1,1]); M[:3,3]=s.val(i,'translation',t,[0,0,0]); return M
    def glob(s,i,t):
        M=s.loc(i,t)
        while i in s.par: i=s.par[i]; M=s.loc(i,t)@M
        return M
    def named(s,n): return next(i for i,x in enumerate(s.N) if x.get('name')==n)
