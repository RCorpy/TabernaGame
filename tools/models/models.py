import struct,json,math,hashlib
from PIL import Image
D='skins/tavern/models/'
def palette(name):
    global texture,W,H,px,cache
    texture=name; img=Image.open(D+name).convert('RGB'); W,H=img.size; px=img.load(); cache={}
palette('dungeon_texture.png')
def uv(h):
    t=[int(h[i:i+2],16) for i in (0,2,4)]
    d,x,y=min((sum((a-b)**2 for a,b in zip(px[x,y],t)),x,y) for x in range(0,W,3) for y in range(0,H,3))
    if d>200: print('color lejos',h,px[x,y])
    return ((x+.5)/W,(y+.5)/H)
class M:
    def __init__(s): s.v=[];s.n=[];s.t=[];s.i=[]
    def face(s,pts,c,center,up=False):
        if c not in cache: cache[c]=uv(c)
        a,b,d=pts[0],pts[1],pts[2]
        u=[b[k]-a[k] for k in range(3)]; w=[d[k]-a[k] for k in range(3)]
        n=[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]]
        L=math.sqrt(sum(x*x for x in n)) or 1; n=[x/L for x in n]
        m=[sum(p[k] for p in pts)/len(pts)-center[k] for k in range(3)]
        if sum(x*y for x,y in zip(n,m))<0: pts=pts[::-1]; n=[-x for x in n]
        o=len(s.v); s.v+=pts; s.n+=[(0,1,0) if up else tuple(n)]*len(pts); s.t+=[cache[c]]*len(pts)
        for k in range(1,len(pts)-1): s.i+=[o,o+k,o+k+1]
    def box(s,c,size,col,b=.03,rot=None):
        h=[x/2 for x in size]; b=min(b,min(h)*.6)
        def P(sg,ax):
            p=[sg[k]*(h[k]-(0 if k==ax else b)) for k in range(3)]
            if rot: p=rot(p)
            return tuple(p[k]+c[k] for k in range(3))
        S=(-1,1)
        for ax in range(3):
            o=[k for k in range(3) if k!=ax]
            for sg in S:
                q=[]
                for x,y in((-1,-1),(1,-1),(1,1),(-1,1)):
                    g=[0]*3; g[ax]=sg; g[o[0]]=x; g[o[1]]=y; q.append(P(g,ax))
                s.face(q,col,c)
            for x in S:
                for y in S:
                    g=[0]*3; g[o[0]]=x; g[o[1]]=y; g1=g[:]; g2=g[:]; g1[ax]=-1; g2[ax]=1
                    s.face([P(g1,o[0]),P(g2,o[0]),P(g2,o[1]),P(g1,o[1])],col,c)
        for x in S:
            for y in S:
                for z in S: s.face([P((x,y,z),k) for k in range(3)],col,c)
    def rod(s,a,b,r,col,end,n=7):
        d=[b[k]-a[k] for k in range(3)]; L=math.sqrt(sum(x*x for x in d)); d=[x/L for x in d]
        u=(0,1,0) if abs(d[1])<.9 else (1,0,0)
        e=[d[1]*u[2]-d[2]*u[1],d[2]*u[0]-d[0]*u[2],d[0]*u[1]-d[1]*u[0]]; l=math.sqrt(sum(x*x for x in e)); e=[x/l for x in e]
        f=[d[1]*e[2]-d[2]*e[1],d[2]*e[0]-d[0]*e[2],d[0]*e[1]-d[1]*e[0]]
        R=lambda p:[tuple(p[k]+r*(math.cos(i*math.tau/n)*e[k]+math.sin(i*math.tau/n)*f[k]) for k in range(3)) for i in range(n)]
        A,B=R(a),R(b); m=[(a[k]+b[k])/2 for k in range(3)]
        for i in range(n): s.face([A[i],A[(i+1)%n],B[(i+1)%n],B[i]],col,m)
        s.face(A,end,m); s.face(B,end,m)
    def flame(s,x,z,r,h,col,lean=(0,0),y=.05,n=6):
        R=lambda rr,yy,k:[(x+lean[0]*k+rr*math.cos(i*math.tau/n+.3),yy,z+lean[1]*k+rr*math.sin(i*math.tau/n+.3)) for i in range(n)]
        a,b,c=R(r*.6,y,0),R(r,y+h*.28,.1),R(r*.55,y+h*.62,.5); tip=(x+lean[0],y+h,z+lean[1]); m=(x,y+h*.35,z)
        for i in range(n):
            j=(i+1)%n
            s.face([a[i],a[j],b[j],b[i]],col,m,True); s.face([b[i],b[j],c[j],c[i]],col,m,True); s.face([c[i],c[j],tip],col,m,True)
    def save(s,name):
        f=lambda a:b''.join(struct.pack('<%df'%len(x),*x) for x in a)
        n=len(s.v); ix=struct.pack('<%dH'%len(s.i),*s.i); ix+=b'\0'*(-len(ix)%4)
        parts=[f(s.v),f(s.n),f(s.t),ix]; views=[];o=0
        for p,t in zip(parts,(34962,)*3+(34963,)): views.append({'buffer':0,'byteOffset':o,'byteLength':len(p),'target':t}); o+=len(p)
        open(D+name+'.bin','wb').write(b''.join(parts))
        g={'asset':{'version':'2.0','generator':'TabernaGame','extras':{'bin':hashlib.md5(b''.join(parts)).hexdigest()}},'scene':0,'scenes':[{'nodes':[0]}],'nodes':[{'mesh':0,'name':name}],
        'meshes':[{'name':name,'primitives':[{'attributes':{'POSITION':0,'NORMAL':1,'TEXCOORD_0':2},'indices':3,'material':0}]}],
        'materials':[{'name':'texture','pbrMetallicRoughness':{'baseColorTexture':{'index':0},'metallicFactor':0,'roughnessFactor':1}}],
        'textures':[{'source':0}],'images':[{'uri':texture}],'buffers':[{'uri':name+'.bin','byteLength':o}],'bufferViews':views,
        'accessors':[{'bufferView':0,'componentType':5126,'count':n,'type':'VEC3','min':[min(p[k] for p in s.v) for k in range(3)],'max':[max(p[k] for p in s.v) for k in range(3)]},
        {'bufferView':1,'componentType':5126,'count':n,'type':'VEC3'},{'bufferView':2,'componentType':5126,'count':n,'type':'VEC2'},{'bufferView':3,'componentType':5123,'count':len(s.i),'type':'SCALAR'}]}
        json.dump(g,open(D+name+'.gltf','w',newline='\n'),indent=1); print(name,len(s.i)//3,'triangulos')
DARK,BODY,PALE,MID='4c5256','879297','aab8be','6c7479'
# Hogar: tres lados de piedra, abierto por delante (+z)
m=M(); cols=[BODY,MID,'929ea3',BODY,'7e888d']; k=0
m.box((0,.03,0),(1.5,.06,1.6),DARK)
for row in range(2):
    y=.06+.17+row*.34
    for side in(-1,1):
        zs=[(-.55,.62),(.1,.62),(.62,.36)] if row==0 else [(-.62,.48),(-.05,.6),(.53,.52)]
        for z,l in zs: m.box((side*.68,y,z),(.34,.33,l),cols[k%5],.05); k+=1
    for x,l in ([(-.27,.5),(.25,.5)] if row==0 else [(0,.62),(-.42,.2),(.42,.2)]): m.box((x,y,-.68),(l,.33,.34),cols[k%5],.05); k+=1
m.save('hearth')
# Fuego: troncos y llamas, hacia +z
m=M(); W1,W2='7d3d2c','d3a26f'
m.rod((-.3,.1,-.35),(-.2,.1,.5),.1,W1,W2); m.rod((.3,.1,-.35),(.22,.1,.52),.1,'8b4a38',W2); m.rod((-.05,.1,-.3),(.02,.1,.58),.1,W1,W2); m.rod((-.42,.26,.0),(.42,.26,.12),.09,'8b4a38',W2)
m.flame(-.24,.12,.16,.5,'f06521',(-.04,0)); m.flame(.24,.1,.17,.55,'f06521',(.05,0)); m.flame(0,.02,.2,.66,'f27427',(.02,0))
m.flame(-.1,.3,.12,.42,'f89f35',(.02,0),.1); m.flame(.13,.32,.11,.36,'ffd35a',(.02,0),.1)
m.save('fire')
# Muro bajo: maciza, con la misma tapa que las paredes altas
m=M()
m.box((0,.42,0),(4,.84,.4),BODY,.001); m.box((0,.07,0),(4,.14,.5),DARK,.02)
for x,l in((-1.35,1.3),(0,1.4),(1.35,1.3)): m.box((x,.89,0),(l,.18,.56),DARK,.035)
for s in(-1,1):
    for x,y,l in((-1.5,.6,.36),(-1.2,.44,.32),(.0,.32,.4),(1.2,.56,.36)): m.box((x*s,y,s*.2),(l,.13,.07),PALE,.03)
m.save('wall_low')
m=M(); m.box((0,.45,0),(.6,.9,.6),MID,.04); m.box((0,.07,0),(.68,.14,.68),DARK,.03); m.box((0,.97,0),(.72,.18,.72),DARK,.05); m.save('wall_low_corner')
# Estanterias de la despensa: a lo largo de z
def rack(name,length,bays):
    m=M(); L=length-.06; A,B,C='9f5e47','894836','ab694e'
    for i in range(bays+1):
        z=-L/2+.05+i*(L-.1)/bays
        for x in(-.43,.43): m.box((x,.68,z),(.1,1.36,.1),B,.02)
        m.box((0,1.3,z),(.8,.08,.07),B,.02)
    for y in(.2,1.06):
        for j,x in enumerate((-.3,0,.3)): m.box((x,y,0),(.28,.07,L-.02),(A,C,A)[j],.015)
        for x in(-.48,.48): m.box((x,y-.02,0),(.05,.14,L),B,.015)
    m.save(name)
rack('rack_long',6,4); rack('rack_medium',2,2); rack('rack_small',1,1)
# Barra: los clientes, en +x; quien sirve, en -x. Encaja consigo misma a lo largo de z
m=M(); POST,RAIL,IN,A,B,C='7d3d2c','894836','7d3d2c','9f5e47','9b5a45','a9674d'
m.box((-.02,.44,0),(1.16,.84,4),IN,.001)
m.box((.0,.07,0),(1.34,.14,4),POST,.02)
for z in(-1.9,0,1.9): m.box((.6,.48,z),(.18,.82,.22),RAIL,.03)
for z in(-.95,.95):
    for k in range(5): m.box((.57,.48,z+(k-2)*.34),(.1+.02*(k%2),.7,.32),(A,B,C,B,A)[k],.03)
    m.box((.63,.72,z),(.08,.12,1.7),RAIL,.025)
# Tablones del tablero, de largos distintos como los de las mesas
for x,w,cut,c in((-.56,.46,.7,C),(-.08,.48,-.5,A),(.41,.48,.9,C),(.81,.3,-.9,B)):
    m.box((x,.93,(-2+cut)/2),(w,.14,2+cut),c,.035); m.box((x,.93,(2+cut)/2),(w,.14,2-cut),c,.035)
m.save('bar')
# Dibujo de Terreno: una tabla en relieve, casi de cara a la cámara, con una casa y cuatro flechas hacia fuera
palette('village_texture.png')
GRASS,WOOD,WOOD2,POST,ARROW,EDGE='668c43','6f4a33','80563b','573628','c0953f','a87c30'
def slab(m,pts,lo,hi,P,top,side):
    n=len(pts); c=P(sum(a for a,b in pts)/n,sum(b for a,b in pts)/n,(lo+hi)/2)
    m.face([P(a,b,hi) for a,b in pts],top,c)
    for i in range(n): (a,b),(a2,b2)=pts[i],pts[(i+1)%n]; m.face([P(a,b,lo),P(a2,b2,lo),P(a2,b2,hi),P(a,b,hi)],side,c)
yaw,pit=math.radians(38),math.radians(-26)
class T(M):
    def face(s,pts,c,center,up=False):
        def r(p):
            x,y,z=p; y,z=y*math.cos(pit)-z*math.sin(pit),y*math.sin(pit)+z*math.cos(pit); return (x*math.cos(yaw)+z*math.sin(yaw),y,-x*math.sin(yaw)+z*math.cos(yaw))
        M.face(s,[r(p) for p in pts],c,r(center),up)
m=T(); m.box((0,0,0),(2.3,2.3,.12),GRASS,.001)
for s in(-1,1): m.box((s*1.2,0,.04),(.28,2.5,.3),WOOD,.04)
for s in(-1,1): m.box((0,s*1.2,.06),(2.78,.28,.34),WOOD2,.05)
for x in(-1,1):
    for y in(-1,1): m.box((x*1.2,y*1.2,.24),(.11,.11,.08),'4a4f55',.03)
for k in range(4):
    a=math.radians(45+90*k); ca,sa=math.cos(a),math.sin(a); P=lambda u,v,z:(ca*u-sa*v,sa*u+ca*v,z)
    slab(m,[(.3,-.12),(.95,-.12),(.95,.12),(.3,.12)],.05,.2,P,ARROW,EDGE); slab(m,[(.9,-.34),(1.38,0),(.9,.34)],.05,.2,P,ARROW,EDGE)
I=lambda a,b,z:(a,b,z)
m.box((0,-.2,.24),(.74,.56,.4),'c2b49c',.04); m.box((0,-.28,.45),(.26,.38,.05),POST,.02); m.box((.27,.42,.2),(.15,.4,.2),'879297',.03)
slab(m,[(-.6,.04),(.6,.04),(0,.62)],.05,.56,I,'a8503a','78342a')
m.save('land')
# ---- Puestos de la cocina. El frente es +z
palette('dungeon_texture.png')
STONES=[BODY,MID,'929ea3',BODY,'7e888d']; A,B,C,POST='9f5e47','9b5a45','a9674d','7d3d2c'
def top(m,w,d,y):
    for i,c in enumerate((C,A,B)): m.box((0,y,(i-1)*d/3),(w,.12,d/3-.015),c,.025)
# Encimera de piedra a los lados del caldero. Con "logs", hueca y con leña
def side(name,logs):
    m=M(); w,d=1.04,1.62; k=0
    m.box((0,.03,0),(w,.06,d),DARK)
    for row in range(2):
        y=.06+.2+row*.4
        for s in(-1,1):
            for z,l in([(-.5,.58),(.14,.66),(.64,.3)] if row else [(-.62,.34),(-.1,.66),(.52,.54)]): m.box((s*(w/2-.1),y,z),(.2,.38,l),STONES[k%5],.04); k+=1
        for x,l in([(-.14,.3),(.16,.28)] if row else [(0,.6)]):
            m.box((x,y,-d/2+.12),(l,.38,.2),STONES[k%5],.04); k+=1
            if not logs: m.box((x,y,d/2-.12),(l,.38,.2),STONES[(k+2)%5],.04)
    if logs:
        m.box((0,.4,-.3),(.64,.68,.04),DARK)
        for x,y in((-.2,.16),(.02,.16),(.22,.17),(-.1,.34),(.13,.35),(.0,.52),(-.22,.5)): m.rod((x,y,-.2),(x+.01,y,d/2-.08-.08*(x>0)),.105,'8b4a38' if y<.3 else POST,'d3a26f')
    top(m,1.12,1.72,.91); m.save(name)
side('stove_logs',True); side('stove_stone',False)
# El colgador de detrás: dos postes y un travesaño con cucharones y una ristra
m=M(); TALL=2.25; z=-.78
for s in(-1,1): m.box((s*1.88,TALL/2,z),(.13,TALL,.13),POST,.02); q=-s*.72; m.box((s*1.68,TALL-.22,z),(.07,.5,.07),A,.01,lambda p:(p[0]*math.cos(q)+p[1]*math.sin(q),p[1]*math.cos(q)-p[0]*math.sin(q),p[2]))
m.box((0,TALL,z),(4.0,.13,.15),A,.02)
def ladle(x,l):
    m.rod((x,TALL-.05,z+.1),(x,TALL-l,z+.1),.022,'6c7479','6c7479',5); m.rod((x,TALL-l-.13,z+.13),(x,TALL-l+.02,z+.13),.11,'879297',DARK,8)
ladle(-1.25,.5); ladle(-.98,.4)
for i in range(6): a=i*2.4; m.rod((1.12+.05*math.cos(a),TALL-.18-i*.085,z+.1+.05*math.sin(a)),(1.12+.05*math.cos(a),TALL-.06-i*.085,z+.1+.05*math.sin(a)),.085,'d3a26f' if i%2 else 'f0dcc0','d3a26f',7)
m.save('stove_rail')
# Soporte de la hidromiel: dos barriles tumbados abajo y una balda encima
m=M(); w,d=1.94,.94
for s in(-1,1):
    for t in(-1,1): m.box((s*(w/2-.06),.74,t*(d/2-.06)),(.12,1.48,.12),POST,.02)
    m.box((s*(w/2-.06),.3,0),(.1,.12,d-.2),A,.02)
for t in(-1,1): m.box((0,.3,t*.28),(w-.1,.14,.16),B,.03)
for s in(-1,1):
    for t in(-1,1): m.box((s*.46+t*.3,.41,0),(.14,.14,.7),A,.03)
for i,c in enumerate((C,A,C)): m.box((0,1.53,(i-1)*.325),(2.0,.1,.315),c,.025)
m.save('keg_stand')
# Colmena de paja: de ella sale la miel
m=M()
def ring(y,r,h,c,n=12):
    P=lambda rr,yy:[(rr*math.cos(i*math.tau/n),yy,rr*math.sin(i*math.tau/n)) for i in range(n)]
    a,b,e=P(r*.93,y),P(r,y+h/2),P(r*.93,y+h)
    for i in range(n):
        j=(i+1)%n; m.face([a[i],a[j],b[j],b[i]],c,(0,y+h/2,0)); m.face([b[i],b[j],e[j],e[i]],c,(0,y+h/2,0))
    m.face(e,c,(0,y,0))
m.box((0,.03,0),(.8,.06,.74),A,.02)
for i,r in enumerate((.33,.345,.33,.295,.235,.15)): ring(.06+i*.095,r,.1,('e8b04a','d99a3c')[i%2])
m.rod((0,.6,0),(0,.7,0),.05,'d99a3c','e8b04a',6); m.rod((0,.14,.25),(0,.14,.352),.085,'4b2a20','4b2a20',8)
m.save('skep')
# Botellero: un armazón con casillas y las botellas, aparte, tumbadas con el cuello hacia delante
m=M(); COLS_,ROWS_=5,3; cw,ch=.37,.4
for i in range(COLS_+1): m.box(((i-COLS_/2)*cw,.69,0),(.06,1.3,.84),POST if i in(0,COLS_) else B,.012)
for j in range(ROWS_+1): m.box((0,.08+j*ch,0),(COLS_*cw+.1,.07,.88),A,.015)
m.box((0,.69,-.43),(COLS_*cw,1.24,.04),POST,.005)
for i,c in enumerate((C,A,C)): m.box((0,1.36,(i-1)*.325),(2.0,.1,.315),c,.025)
m.save('wine_rack')
m=M()
for i in range(COLS_):
    for j in range(ROWS_):
        x,y=(i-(COLS_-1)/2)*cw,.08+j*ch+.035+.14; g=('2f9c7c','24876c')[(i+j)%2]
        m.rod((x,y,-.38),(x,y,.2),.135,g,g,8); m.rod((x,y,.2),(x,y,.44),.062,g,g,7); m.rod((x,y,.42),(x,y,.52),.05,'f0b27a','f6c592',7); m.rod((x,y,.3),(x,y,.35),.078,'1f7860','1f7860',7)
m.save('wine_bottles')
# Racimo de uvas
m=M()
for k,(x,y,z) in enumerate([(0,.07,0),(.11,.07,.03),(-.1,.07,.05),(.03,.07,.12),(.05,.07,-.1),(-.07,.07,-.07),(.2,.07,-.02),(-.02,.17,.02),(.08,.17,.06),(.07,.17,-.05),(.17,.15,.04),(.02,.25,0),(-.2,.06,0)]): m.box((x,y,z),(.14,.14,.14),('602888','701848')[k%2],.045)
m.rod((.02,.28,0),(.08,.38,0),.018,'7d3d2c','7d3d2c',5); m.box((-.06,.31,.02),(.18,.02,.14),'109048',.008)
m.save('grapes')
# ---- Decoración. El frente es +z
palette('dungeon_texture.png')
WHITE,RED,GOLD,BLUE,WATER,LEAF='f0f2f4','a83a34','e8b04a','3f6fa8','7fc4e0','3a9a5c'
def disc(m,x,y,z,r,l,c,n=12): m.rod((x,y,z),(x,y,z+l),r,c,c,n)
def pipe(m,x,z,rings,c,n=12,inside=None):
    """Una pieza redonda de pie: [(radio, altura)], de abajo arriba. Con inside, la tapa es de otro color."""
    P=lambda r,y:[(x+r*math.cos(i*math.tau/n),y,z+r*math.sin(i*math.tau/n)) for i in range(n)]
    for (r,y),(r2,y2) in zip(rings,rings[1:]):
        a,b=P(r,y),P(r2,y2)
        for i in range(n): j=(i+1)%n; m.face([a[i],a[j],b[j],b[i]],c,(x,(y+y2)/2 if abs(y-y2)>1e-3 else y-1,z))
    m.face(P(*rings[-1]),inside or c,(x,-9,z))
def tub(m,x,z,r,h,inside):
    pipe(m,x,z,[(r*.9,0),(r,h)],C,12,inside); n=12
    for y in(h*.2,h*.72):
        k=.9+.1*y/h; pipe(m,x,z,[(r*k+.025,y),(r*k+.03,y+.07)],BODY,12,BODY)
    for i in range(n):
        a=(i+.5)*math.tau/n; m.box((x+(r-.02)*math.cos(a),h+.02,z+(r-.02)*math.sin(a)),(.1,.1,r*.5),C,.02,lambda p,a=a:(p[0]*math.cos(a)-p[2]*math.sin(a),p[1],p[0]*math.sin(a)+p[2]*math.cos(a)))
# Fregadero de piedra
m=M(); w,d=1.9,.94; k=0
m.box((0,.03,0),(w,.06,d),DARK)
for row in range(2):
    for s in(-1,1):
        for x,l in([(-.62,.62),(0,.58),(.62,.62)] if row else [(-.72,.42),(-.18,.62),(.46,.9*.95/1.0*.62),(.84,.18)]): m.box((x,.25+row*.37,s*(d/2-.1)),(l,.35,.2),STONES[k%5],.04); k+=1
        m.box((s*(w/2-.1),.25+row*.37,0),(.2,.35,d-.36),STONES[k%5],.04)
for s in(-1,1): m.box((0,.86,s*.39),(1.98,.14,.2),'929ea3',.03)
for x,l in((-.92,.14),(.0,.12),(.92,.14)): m.box((x,.86,0),(l,.14,.62),'929ea3',.02)
m.box((-.46,.84,0),(.82,.02,.6),WATER,.001); m.box((.46,.72,0),(.82,.02,.6),DARK,.001)
pipe(m,-.1,-.36,[(.07,.93),(.13,1.06),(.07,1.24),(.1,1.32)],BLUE,10,DARK); m.box((.03,1.15,-.36),(.05,.2,.05),BLUE,.015)
for i in range(4): m.rod((.2+i*.14,.9,-.06),(.235+i*.14,.9,-.03),.19,('c9d2d8','f0f2f4')[i%2],('c9d2d8','f0f2f4')[i%2],12)
m.save('sink')
# Tendedero de hierbas
m=M(); TALL=1.95
for s in(-1,1):
    for t in(-1,1): m.box((s*.88,TALL/2,t*.19),(.1,TALL+.06,.1),POST,.02,lambda p,t=t:(p[0],p[1],p[2]-t*p[1]*.16))
    m.box((s*.88,.45,0),(.08,.08,.52),A,.01)
for y in(TALL,1.35): m.box((0,y,0),(1.96,.1,.1),A,.02)
def bunch(x,y,c,c2,l=.36):
    m.rod((x,y,.02),(x,y-.14,.02),.03,GOLD,GOLD,6)
    for i,(dx,dz) in enumerate(((0,.03),(.07,-.02),(-.07,0),(.03,.08),(-.03,-.07))): m.box((x+dx,y-.14-l/2,.02+dz),(.1,l*(1-.12*(i%2)),.1),c if i%2 else c2,.03)
for x,c,c2 in((-.66,LEAF,'2f7d4a'),(-.3,'602888','8a4fb0'),(.08,LEAF,'5aa84a')): bunch(x,TALL-.04,c,c2)
for i in range(7): a=i*2.4; m.box((.5+.07*math.cos(a),TALL-.16-i*.075,.02+.07*math.sin(a)),(.14,.13,.14),WHITE if i%2 else 'f0dcc0',.045)
for i in range(6): a=i*2.1; m.box((-.5+.06*math.cos(a),1.24-i*.085,.02+.06*math.sin(a)),(.09,.17,.09),RED,.03)
bunch(-.08,1.31,'5aa84a',LEAF,.3); bunch(.36,1.31,GOLD,'d99a3c',.34); bunch(.7,1.31,LEAF,'2f7d4a',.3)
m.box((0,.1,0),(1.5,.2,.5),B,.03)
m.save('herb_rack')
# Alacena: abajo puertas, arriba platos
m=M()
m.box((0,.5,.0),(1.86,.88,.8),B,.02); m.box((0,.06,0),(1.9,.12,.84),POST,.02)
for s in(-1,1): m.box((s*.45,.5,.4),(.8,.74,.05),C,.02); m.box((s*.45,.5,.43),(.56,.5,.03),A,.015); m.box((s*.12,.55,.46),(.06,.06,.06),GOLD,.015)
m.box((0,.98,0),(1.98,.1,.9),A,.02)
m.box((0,1.66,-.36),(1.82,1.3,.05),POST,.01)
for s in(-1,1): m.box((s*.9,1.66,-.18),(.08,1.3,.42),B,.015)
for y in(1.56,2.02): m.box((0,y,-.17),(1.76,.06,.4),A,.01)
m.box((0,2.34,-.15),(2.0,.1,.52),A,.025)
for y in(1.79,):
    for i in range(4): disc(m,-.63+i*.42,y,-.3,.17,.04,WHITE); disc(m,-.63+i*.42,y,-.262,.1,.012,BLUE)
for i in range(3): disc(m,-.5+i*.5,2.2,-.3,.13,.04,GOLD if i==1 else WHITE,10)
for x,c,h in((-.66,RED,.26),(-.36,GOLD,.34),(.1,WHITE,.2),(.16,WHITE,.2),(.62,BLUE,.3)): pipe(m,x,.1 if x==.16 else 0,[(.1,1.03),(.14,1.03+h*.5),(.09,1.03+h)],c,10,DARK)
for x,c in((-.6,LEAF),(-.25,GOLD),(.15,RED),(.5,WHITE)): pipe(m,x,-.14,[(.1,1.59-.53),(.1,1.59-.53+.3)],c,9,A)
m.save('dresser')
# Tajo de carnicero
m=M(); pipe(m,0,0,[(.46,0),(.44,.1),(.42,.7),(.45,.78),(.45,.84)],'8b4a38',11,'d3a26f'); pipe(m,0,0,[(.475,.14),(.475,.22)],BODY,11,BODY); pipe(m,0,0,[(.465,.6),(.465,.68)],BODY,11,BODY); pipe(m,0,0,[(.2,.845),(.2,.85)],'c98f5c',11)
m.box((.26,1.0,.12),(.04,.3,.22),'b8c4ca',.008); m.rod((.26,1.08,.0),(.26,1.16,-.26),.035,POST,POST,7)
m.save('block')
# Jarrero: dos baldas con jarras y un barrilito
m=M()
m.box((0,.06,0),(1.9,.12,.8),POST,.02)
for s in(-1,1): m.box((s*.9,1.0,0),(.1,1.9,.74),B,.02)
m.box((0,1.0,-.33),(1.76,1.86,.05),POST,.01)
for y in(.62,1.2,1.94): m.box((0,y,0),(1.84 if y<1.9 else 2.0,.08,.74 if y<1.9 else .84),A,.02)
def mug(x,y,z):
    pipe(m,x,z,[(.13,y),(.13,y+.27)],C,9,'f5ead0'); pipe(m,x,z,[(.14,y+.04),(.14,y+.08)],BODY,9,BODY); pipe(m,x,z,[(.14,y+.2),(.14,y+.24)],BODY,9,'f5ead0')
    m.box((x+.19,y+.14,z),(.05,.18,.05),BODY,.01); m.box((x+.15,y+.22,z),(.08,.04,.05),BODY,.01); m.box((x+.15,y+.06,z),(.08,.04,.05),BODY,.01)
for i in range(4): mug(-.66+i*.42,.66,.08); mug(-.66+i*.42,1.24,.08)
for i in range(3): mug(-.6+i*.4,1.98,.05)
for s in(-1,1): m.rod((s*.42,.34,-.28),(s*.42,.34,.32),.21,C,'8b4a38',11); m.rod((s*.42,.34,.1),(s*.42,.34,.16),.225,BODY,BODY,11); m.rod((s*.42,.34,-.16),(s*.42,.34,-.1),.225,BODY,BODY,11); m.rod((s*.42,.3,.3),(s*.42,.3,.4),.03,GOLD,GOLD,6)
m.save('mug_shelf')
# Tina de agua fresca
m=M(); tub(m,0,0,.44,.56,WATER); m.save('tub')
# Chimenea
m=M(); k=0
m.box((0,.06,.0),(2.9,.12,.98),DARK,.03)
for row in range(4):
    y=.12+.17+row*.34
    for s in(-1,1):
        for x,l in([(1.08,.62)] if row%2 else [(.93,.3),(1.24,.3)]): m.box((s*x,y,0),(l,.32,.86),STONES[k%5],.05); k+=1
m.box((0,.8,-.36),(1.6,1.4,.14),DARK,.01)
m.box((0,1.56,.03),(2.9,.2,1.0),POST,.04)
for row in range(3):
    y=1.66+.17+row*.33; ww=2.1-row*.28
    for x,l in([(-ww/3,ww/3),(0,ww/3),(ww/3,ww/3)] if row%2 else [(-ww/4,ww/2),(ww/4,ww/2)]): m.box((x,y,-.14),(l-.02,.31,.62),STONES[k%5],.05); k+=1
m.box((0,2.68,-.14),(1.7,.14,.74),DARK,.04)
m.save('fireplace')
# Alfombras: muy finas, para que se vean las manchas
def rug(name,w,d,c,edge,mid):
    m=M(); m.box((0,.012,0),(w,.024,d),edge,.003); m.box((0,.026,0),(w-.3,.012,d-.3),c,.002); m.box((0,.032,0),(w-.62,.01,d-.62),edge,.002); m.box((0,.038,0),(w-.74,.01,d-.74),c,.002)
    for x in(-1,0,1): m.box((x*(w/2-.85),.044,0),(.78,.01,.78),edge,.002); m.box((x*(w/2-.85),.049,0),(.52,.01,.52),mid,.002)
    for s in(-1,1):
        for i in range(int(d/.2)): m.box((s*(w/2+.06),.01,-d/2+.1+i*.2),(.14,.014,.07),'f0dcc0',.002)
    m.save(name)
rug('rug_long',3.7,2.9,'8b4a38','c98f5c','4c5256')
m=M()
for r,y,c in((.98,.024,'4c5256'),(.9,.032,'6d7a82'),(.68,.038,'f0dcc0'),(.62,.044,'6d7a82'),(.34,.05,'c98f5c'),(.24,.055,'8b4a38')): pipe(m,0,0,[(r,y-.02),(r,y)],c,20)
m.save('rug_round')
# Diana en su caballete
m=M()
for s in(-1,1): m.box((s*.28,.85,.0),(.08,1.75,.08),POST,.015,lambda p,s=s:(p[0]-s*p[1]*.13,p[1],p[2]-p[1]*.06))
m.box((0,.8,-.3),(.08,1.65,.08),POST,.015,lambda p:(p[0],p[1],p[2]+p[1]*.3)); m.box((0,.62,.06),(.62,.08,.1),A,.015)
for r,z,c in((.44,.02,POST),(.4,.07,WHITE),(.32,.085,RED),(.23,.1,WHITE),(.14,.115,RED),(.06,.13,GOLD)): disc(m,0,1.2,z,r,.08 if r>.43 else .02,c,16)
for x,y,c in((.05,1.24,LEAF),(-.13,1.32,BLUE),(.2,1.08,LEAF)): m.rod((x,y,.12),(x,y,.34),.014,MID,MID,5); m.box((x,y,.36),(.09,.012,.1),c,.003); m.box((x,y,.36),(.012,.09,.1),c,.003)
m.save('target')
# Laúd en su taburete
m=M()
L=lambda p:(p[0]*.97-p[1]*.24,p[0]*.24+p[1]*.97,p[2]); tip=lambda x,y,z:(lambda q:(q[0]+.06,q[1]*.985+.52,q[2]-q[1]*.14+.08))(L((x,y,z)))
n=14; c0=tip(0,.34,-.08)
body_=[( .25*math.sin(a)*(1 if math.cos(a)<0 else 1-.45*math.cos(a)), .34-.3*math.cos(a+math.pi)*(1.25 if math.cos(a)>0 else .9)) for a in(i*math.tau/n for i in range(n))]
for i in range(n):
    (x,y),(x2,y2)=body_[i],body_[(i+1)%n]
    m.face([tip(x,y,0),tip(x2,y2,0),tip(x2*.75,.34+(y2-.34)*.75,-.12),tip(x*.75,.34+(y-.34)*.75,-.12)],'8b4a38' if i%2 else 'a9674d',c0)
    m.face([tip(x*.75,.34+(y-.34)*.75,-.12),tip(x2*.75,.34+(y2-.34)*.75,-.12),tip(0,.34,-.18)],POST,c0)
m.face([tip(x,y,0) for x,y in body_],'e0b070',tip(0,.34,-1))
m.face([tip(.075*math.cos(i*math.tau/10),.4+.075*math.sin(i*math.tau/10),.004) for i in range(10)],POST,tip(0,.4,-1))
bx=lambda c,s,col:m.box(tip(*c),s,col,.01,lambda p:(lambda a,b:(a[0]-b[0],a[1]-b[1],a[2]-b[2]))(tip(*p),tip(0,0,0)))
bx((0,.88,-.0),(.075,.52,.05),POST); bx((0,1.17,-.06),(.13,.16,.05),A); bx((0,.14,.012),(.2,.03,.02),POST)
for s in(-1,1):
    for y in(1.13,1.2): bx((s*.09,y,-.06),(.07,.025,.025),GOLD)
for x in(-.024,0,.024): bx((x,.64,.03),(.006,1.0,.006),'f0f2f4')
m.save('lute')
# Librería
m=M()
m.box((0,.06,0),(1.9,.12,.72),POST,.02); m.box((0,1.1,-.3),(1.76,2.0,.05),POST,.01)
for s in(-1,1): m.box((s*.9,1.1,0),(.1,2.1,.66),B,.02)
for y in(.14,.78,1.4): m.box((0,y,0),(1.74,.07,.62),A,.015)
m.box((0,2.16,0),(2.02,.1,.78),A,.025)
BOOKS=(RED,BLUE,LEAF,'8a4fb0',GOLD,'7d3d2c','c98f5c','4c5256'); k=0
for y,gaps in((.175,(.2,.55)),(.815,(-.35,-.02)),(1.435,(.35,.82))):
    x=-.8
    while x<.78:
        t=.075+.02*((k*7)%4); h=.36+.045*((k*5)%4)
        if not gaps[0]<x<gaps[1]: m.box((x+t/2,y+h/2,.02),(t-.008,h,.36),BOOKS[(k*3)%8],.012); m.box((x+t/2,y+h*.72,.205),(t-.02,.03,.01),GOLD,.002)
        x+=t; k+=1
pipe(m,.38,.05,[(.1,.175),(.15,.3),(.06,.46),(.09,.5)],BLUE,10,DARK)
m.box((-.18,.9,.05),(.26,.17,.26),POST,.02); m.box((-.18,1.0,.05),(.28,.07,.28),GOLD,.02)
pipe(m,.58,.05,[(.1,1.435),(.03,1.5),(.03,1.58),(.12,1.66),(.13,1.8)],GOLD,10,POST)
m.save('bookcase')
# Tiesto
m=M(); pipe(m,0,0,[(.24,0),(.33,.38),(.37,.38),(.37,.5)],'b5604a',12,'5e3a2c'); m.save('pot_plant')

# ---- Lo que ganan los puestos al mejorarlos. El frente es +z
def jar(m,x,y,z,c,s=1):
    """Un tarro de especias: se ve lo que lleva, y su corcho."""
    pipe(m,x,z,[(.085*s,y),(.1*s,y+.03*s),(.1*s,y+.17*s),(.07*s,y+.21*s)],c,9,'d3a26f'); pipe(m,x,z,[(.065*s,y+.2*s),(.065*s,y+.26*s)],'d3a26f',7,'f0b27a')
    m.box((x,y+.1*s,z+.095*s),(.1*s,.07*s,.02),'f5ead0',.003)
def shelf(m,x,y,z,w,cols):
    m.box((x,y,z),(w,.06,.28),C,.015)
    for s in(-1,1): m.box((x+s*(w/2-.1),y-.1,z-.04),(.06,.16,.16),POST,.012)
    for i,c in enumerate(cols): jar(m,x+(i-(len(cols)-1)/2)*.235,y+.03,z+.01,c,1.05)
def hang(m,x,y,z,l): m.rod((x,y,z),(x,y-l,z),.016,MID,MID,5)
def herbs(m,x,y,z,c,c2,l=.34):
    m.rod((x,y+.02,z),(x,y-.12,z),.035,GOLD,GOLD,6)
    for i,(dx,dz) in enumerate(((0,.03),(.08,-.02),(-.08,0),(.03,.08),(-.03,-.07))): m.box((x+dx,y-.12-l/2,z+dz),(.11,l*(1-.12*(i%2)),.11),c if i%2 else c2,.03)
# Dos baldas de especias y cosas colgadas del travesaño del caldero. Con carne, embutidos en vez de guindillas
def spices(name,meat):
    m=M(); z=-.72; y=2.2
    for s in(-1,1): m.box((s*1.88,1.42,-.74),(.16,.1,.16),POST,.015)
    shelf(m,-1.42,1.44,z,.92,(GOLD,RED,LEAF)); shelf(m,1.42,1.44,z,.92,('f06521',LEAF,'8a4fb0') if not meat else (RED,GOLD,'5aa84a'))
    herbs(m,-.56,y,z+.06,LEAF,'2f7d4a'); herbs(m,-.26,y,z+.06,'602888','8a4fb0',.3)
    if meat:
        for i in range(4): m.box((.12+(.04 if i%2 else -.04),y-.14-i*.13,z+.07),(.12,.15,.12),('a83a34','8b4a38')[i%2],.045)
        hang(m,.5,y,z+.07,.1); m.box((.5,y-.3,z+.07),(.26,.36,.22),'a9533f',.09); m.box((.5,y-.1,z+.07),(.07,.1,.07),'f0dcc0',.02)
    else:
        for i in range(7): a=i*2.1; m.box((.14+.06*math.cos(a),y-.12-i*.075,z+.07+.06*math.sin(a)),(.09,.16,.09),RED,.03)
        hang(m,.52,y,z+.07,.3); disc(m,.52,y-.44,z+.05,.2,.06,MID,12); disc(m,.52,y-.44,z+.1,.15,.03,DARK,12)
    m.save(name)
spices('stove_spices',False); spices('stove_spices_meat',True)
# Balda alta para las bebidas: va encima de un mueble de 2 m, por detrás
m=M(); z=-.33
for s in(-1,1): m.box((s*.92,.4,z),(.1,.8,.12),POST,.02); m.box((s*.92,.62,z+.13),(.07,.1,.2),B,.015)
for i,c in enumerate((A,C)): m.box((0,.18+i*.3,z-.05),(1.78,.28,.04),c,.01)
m.box((0,.76,z+.07),(2.04,.08,.36),C,.02); m.box((0,.84,z-.1),(2.04,.1,.04),A,.012)
m.save('drink_shelf')
# Botellas para el botellero a medio llenar
m=M()
for i,j in((0,0),(1,0),(2,0),(4,0),(1,1),(3,1),(4,1),(2,2)):
    x,y=(i-2)*.37,.08+j*.4+.035+.14; g=('2f9c7c','24876c')[(i+j)%2]
    m.rod((x,y,-.38),(x,y,.2),.135,g,g,8); m.rod((x,y,.2),(x,y,.44),.062,g,g,7); m.rod((x,y,.42),(x,y,.52),.05,'f0b27a','f6c592',7); m.rod((x,y,.3),(x,y,.35),.078,'1f7860','1f7860',7)
m.save('wine_bottles_few')
# Copas de estaño
m=M()
for x,z in((-.2,0),(.04,.13),(.22,-.06)): pipe(m,x,z,[(.085,0),(.085,.025),(.025,.05),(.025,.14),(.09,.2),(.1,.33)],PALE,10,'602888')
m.save('goblets')
# Grifo de madera, hacia +x
m=M(); m.rod((-.05,0,0),(.24,0,0),.055,'d3a26f','d3a26f',8); m.rod((.17,0,0),(.17,-.13,0),.04,'d3a26f',POST,8); m.rod((.15,.02,0),(.15,.17,0),.028,POST,POST,7); m.box((.15,.19,0),(.05,.06,.17),POST,.015); m.save('keg_tap')
# Guirnalda de lúpulo: un arco de radio 1 alrededor del barril, tumbado en x
m=M(); n=17
for i in range(n):
    a=-.35+i*(math.pi+.7)/(n-1); dx=.07*(-1)**i
    m.box((dx,.98*math.sin(a),.98*math.cos(a)),(.3,.13,.27),(LEAF,'2f7d4a')[i%2],.03,lambda p,a=a:(p[0],p[1]*math.cos(a-math.pi/2)-p[2]*math.sin(a-math.pi/2)*-1,p[2]*math.cos(a-math.pi/2)-p[1]*math.sin(a-math.pi/2)))
    if i%2: m.box((-dx*1.6,1.07*math.sin(a),1.07*math.cos(a)),(.15,.19,.15),('a5c85a','8fb84a')[i%4//2],.05)
m.save('hops')
# Pala de panadero, apoyada hacia atrás
m=M(); R=lambda p:(p[0],p[1]*.975+p[2]*.22,p[2]*.975-p[1]*.22)
P=lambda x,y,z:(lambda q:(q[0],q[1]+.86,q[2]))(R((x,y,z)))
m.box(P(0,-.3,0),(.07,1.1,.06),'d3a26f',.015,R); m.box(P(0,.5,0),(.42,.52,.05),'d3a26f',.02,R); m.save('bread_peel')
# Cesta con barras de pan
m=M(); pipe(m,0,0,[(.27,0),(.34,.26),(.37,.26),(.37,.33)],'d3a26f',12,POST); pipe(m,0,0,[(.31,.1),(.325,.16)],'a9674d',12)
for i,(x,z,t) in enumerate(((-.17,.0,-.3),(.02,-.13,.04),(.18,.0,.34),(.02,.13,.06))):
    f=lambda p,t=t:(p[0]*math.cos(t)+p[1]*math.sin(t),p[1]*math.cos(t)-p[0]*math.sin(t),p[2])
    m.box((x+t*.25,.44,z),(.21,.5,.21),('d98a45','c97838')[i%2],.06,f)
    for k in(-.14,.02,.18): q=f((0,k,.1)); m.box((x+t*.25+q[0],.44+q[1],z+q[2]),(.12,.04,.03),'f0c98a',.008,f)
m.save('bread_basket')
# Balda de especias con sus dos postes, para detrás de una encimera
m=M()
for s in(-1,1): m.box((s*.46,.33,-.06),(.08,.66,.08),POST,.015)
shelf(m,0,.5,0,1.04,(GOLD,'8a4fb0',LEAF,'f06521')); m.save('spice_shelf')
# ---- La mesa mejorada: mantel, vela, flores y cojín. Nada alto: no debe tapar a quien se sienta
CREAM,CLOTH='f5ead0','6d7a82'
m=M(); E=1.05
# Un paño en rombo: las puntas cuelgan por el centro de cada lado y en las esquinas se ve la madera
for reach,y,out,c in((1.42,1.018,.0,'d3a26f'),(1.3,1.026,.006,CLOTH),(.62,1.032,0,'d3a26f'),(.54,1.038,0,CLOTH)):
    k=max(reach-E,0); q=min(reach,E); pts=[p for p in((q,-k),(q,k),(k,q),(-k,q),(-q,k),(-q,-k),(-k,-q),(k,-q))]
    if k==0: pts=[(q,0),(0,q),(-q,0),(0,-q)]
    m.face([(x,y,z) for x,z in pts],c,(0,0,0),True)
    if k:
        for s in(-1,1):
            e=s*(E+.01+out); m.face([(e,y,-k),(e,y,k),(e,y-k,0)],c,(0,y,0)); m.face([(-k,y,e),(k,y,e),(0,y-k,e)],c,(0,y,0))
m.save('table_cloth')
m=M(); pipe(m,0,0,[(.1,0),(.15,.03),(.15,.05)],MID,12,BODY); pipe(m,0,0,[(.06,.05),(.055,.24)],CREAM,10); m.flame(0,0,.04,.14,'f89f35',y=.24); m.save('table_candle')
m=M(); pipe(m,0,0,[(.07,0),(.11,.07),(.06,.15),(.08,.18)],BLUE,10,DARK)
for x,z,h,c in((-.07,.02,.3,RED),(.06,.04,.33,GOLD),(.0,-.07,.36,RED),(.01,.08,.27,'f0f2f4')):
    m.rod((x*.3,.15,z*.3),(x,h,z),.012,LEAF,LEAF,5); m.box((x,h+.02,z),(.09,.07,.09),c,.03)
m.save('table_flowers')
m=M(); m.box((0,.525,0),(.62,.07,.62),CLOTH,.03); m.box((0,.562,0),(.44,.012,.44),'879297',.004); m.save('cushion')
