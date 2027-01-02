import json,numpy as np
def load(p):
    g=json.load(open(p+'.gltf')); b=open(p+'.bin','rb').read()
    def rd(i,dt,n):
        a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); s=np.dtype(dt).itemsize*n; st=v.get('byteStride',s)
        return np.stack([np.frombuffer(b,dt,n,o+k*st) for k in range(a['count']//(3 if a['type']=='SCALAR' else 1))])
    q=g['meshes'][0]['primitives'][0]
    return g,rd(q['attributes']['POSITION'],'<f4',3),rd(q['attributes']['NORMAL'],'<f4',3),rd(q['attributes']['TEXCOORD_0'],'<f4',2),rd(q['indices'],{5123:'<u2',5125:'<u4'}[g['accessors'][q['indices']]['componentType']],3).astype(int)
def parts(P,I):
    key={}; idx=np.array([key.setdefault(tuple(x),len(key)) for x in P.round(4).tolist()]); par=list(range(len(key)))
    def f(a):
        while par[a]!=a: a=par[a]
        return a
    for t in idx[I]: par[f(t[0])]=f(t[1]); par[f(t[1])]=f(t[2])
    return np.array([f(t[0]) for t in idx[I]])
if __name__=='__main__':
    g,P,N,T,I=load('skins/tavern/models/wall'); print(len(P),len(I)); c=parts(P,I)
    for k in np.unique(c): v=I[c==k].ravel(); print((c==k).sum(),P[v].min(0).round(2),P[v].max(0).round(2),'uv',T[v].min(0).round(3),T[v].max(0).round(3))
    big=[k for k in np.unique(c) if np.ptp(P[I[c==k].ravel()][:,0])>3.5]
    for k in big:
        for t in I[c==k]:
            if abs(N[t[0]][2])>.9 and np.ptp(P[t][:,1])>.8: print(P[t].round(2).tolist(),T[t].round(3).tolist())
