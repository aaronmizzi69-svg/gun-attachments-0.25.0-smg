import json,struct
import numpy as np
DT={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1',5122:'<i2',5120:'i1'}; K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
class G:
    def __init__(s,f):
        b=open(f,'rb').read(); n=struct.unpack('<I',b[12:16])[0]; s.j=json.loads(b[20:20+n]); s.B=b[28+n:]
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; t=np.dtype(DT[a['componentType']]); k=K[a['type']]; st=v.get('byteStride',0) or k*t.itemsize
        o=v.get('byteOffset',0)+a.get('byteOffset',0); raw=np.frombuffer(s.B,'u1',(a['count']-1)*st+k*t.itemsize,o)
        return np.lib.stride_tricks.as_strided(raw,(a['count'],k*t.itemsize),(st,1)).copy().view(t).reshape(-1,k)
    def nodes(s):
        out=[]
        def mat(x):
            if 'matrix' in x: return np.array(x['matrix'],'f8').reshape(4,4).T
            M=np.eye(4); q=x.get('rotation',[0,0,0,1]); X,Y,Z,W=q
            R=np.array([[1-2*(Y*Y+Z*Z),2*(X*Y-Z*W),2*(X*Z+Y*W)],[2*(X*Y+Z*W),1-2*(X*X+Z*Z),2*(Y*Z-X*W)],[2*(X*Z-Y*W),2*(Y*Z+X*W),1-2*(X*X+Y*Y)]])
            M[:3,:3]=R*np.array(x.get('scale',[1,1,1])); M[:3,3]=x.get('translation',[0,0,0]); return M
        def go(i,M):
            x=s.j['nodes'][i]; W=M@mat(x)
            if 'mesh' in x: out.append((x.get('name'),x['mesh'],W))
            for c in x.get('children',[]): go(c,W)
        for r in s.j['scenes'][s.j.get('scene',0)]['nodes']: go(r,np.eye(4))
        return out
