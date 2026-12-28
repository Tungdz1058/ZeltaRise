from world import *; import sys
def build(style):
    fl={'night':FL,'blood':FL,'plague':ramp('100f0c','1b1a14','28261c','353225','464232')}[style]
    w=World(960,540,5,fl); c=w.c.c; grate(c,300,120,r=fl); grate(c,350,120,r=fl); grate(c,640,420,r=fl); hazard(c,210,770,196,3); hazard(c,520,900,404,8)
    pool(c,505,330,46,3,drag=(70,-22)); pool(c,640,236,30,5); pool(c,318,398,26,8); pool(c,742,330,34,12,drag=(60,18)); pool(c,150,258,22,15)
    for i,(x,y,n,s) in enumerate([(560,270,46,60),(690,300,40,60),(420,360,24,50),(200,300,20,50),(800,250,26,50)]): drips(c,x,y,n,s,i)
    rd=random.Random(4)
    for _ in range(26): x,y=int(rd.gauss(420,34)),int(rd.gauss(306,14)); c[y,x:x+2]=R['yellow'][3]; c[y+1,x:x+2]=R['yellow'][1]
    for x,y in((258,330),(700,392),(470,212),(560,452)):  # giấy tờ
        c[y:y+7,x:x+9]=(150,144,124); c[y+7,x+1:x+9]=(12,12,16); c[y+2,x+2:x+7]=c[y+4,x+2:x+6]=(80,78,76)
    for i,(x,y,r,l) in enumerate([(70,104,'cteal','MD-07'),(232,100,'cred','MD-12'),(700,96,'cgrey','MD-31'),(864,102,'cred','MD-08'),(60,520,'cred','MD-22'),(330,540,'cteal','MD-19'),(872,512,'cteal','MD-04'),(34,330,'cgrey','')]): w.add(container(152 if i!=7 else 88,r=R[r],seed=i,label=l),x,y,foot=0,occ=(152 if i!=7 else 88,46))
    for i,(x,y) in enumerate([(516,96),(548,104),(208,470),(236,482),(762,470),(600,520)]): w.add(crate(30,i),x,y,foot=9,occ=(28,14))
    w.add(crate(26,9),530,96,foot=0,z=28)
    for x,y,r in((590,92,'cred'),(616,98,'cteal'),(430,498,'cred'),(792,196,'cgrey')): w.add(barrel(R[r],x),x,y,foot=7,occ=(18,8))
    w.add(firebarrel(),282,452,foot=7); w.add(flame(34,2),283,425,foot=0)
    # xác
    for k,sd,x,y,f in(('z1',4,506,345,0),('z2',7,742,344,1),('z3',9,318,408,0)):
        z=zombie(k,1.2,sd); q=Cv(z.h,z.w); q.c=np.rot90(z.c,1 if f else -1).copy(); q.a=np.rot90(z.a,1 if f else -1).copy(); q.e[:]=False; q.c=(q.c*.8).astype(np.uint8); w.add(q,x,y,foot=0)
    w.add(hero('fort',.9),372,318); w.add(hero('renna',2.4,'smg'),318,232); w.add(hero('kenza',-.8,'shotgun'),282,360,True); w.add(hero('bucker',.4,'shotgun'),424,392)
    zs=[('z1',520,286,0),('z3',566,332,1),('z2',604,268,2),('z1',648,318,3),('z3',690,262,4),('z2',716,306,5),('z1',560,222,6),('z2',790,280,7),('z1',836,330,8),('z3',640,376,10),('z2',470,470,11),('z1',870,236,12)]
    var=[('zg','rag1'),('zp','rag2'),('zb','rag4'),('zg','rag3'),('zp','rag1')]
    for i,(k,x,y,sd) in enumerate(zs): f,rg=var[i%5]; w.add(zombie(k,i*1.7,sd,fl=f if k!='z3' else None,rag=rg),x,y,True)
    for i,(k,x,y) in enumerate((('z1',146,322),('z3',196,392),('z2',128,392))): w.add(zombie(k,i*2+1,20+i,rag=('rag2','rag3','rag4')[i]),x,y)
    w.add(bloater(1),764,240,True,foot=8); w.add(brute(.6),888,404,True,foot=17)
    w.add(flash(3),421,302,foot=0); w.add(flash(5,.7),472,375,foot=0); w.add(flash(6,.62),233,343,True,foot=0)
    w.build(); return w
def fx(w):
    c=w.c
    for (x0,y0,x1,y1) in((452,285,512,280),(500,360,556,320),(204,328,166,316)):
        n=int(np.hypot(x1-x0,y1-y0))
        for t in range(0,n,1):
            if (t//9)%2==0: x=int(x0+(x1-x0)*t/n); y=int(y0+(y1-y0)*t/n); c.c[y,x]=(255,236,170); c.e[y,x]=True
    for i,(x,y,a) in enumerate(((524,262,-.3),(566,312,-.2),(152,300,3.4))):
        rd=random.Random(i)
        for _ in range(46):
            q=abs(rd.gauss(0,15)); b=a+rd.gauss(0,.55); X,Y=int(x+math.cos(b)*q),int(y+math.sin(b)*q); s=rd.choice([1,1,2,3]) if q<14 else 1; c.c[Y:Y+s,X:X+s]=R['blood'][rd.choice([2,3,3,4])]
def lights(w,style):
    P={'night':dict(torch=(1.95,1.75,1.30),fire=(1.5,.72,.22),alarm=(1.15,.13,.13),lamp=(.5,.8,1.1),amb=(.24,.28,.42)),'blood':dict(torch=(1.95,1.9,1.8),fire=(1.15,.45,.25),alarm=(1.35,.10,.12),lamp=(.55,.55,.62),amb=(.13,.12,.16)),'plague':dict(torch=(1.75,1.7,1.0),fire=(1.35,.75,.2),alarm=(.55,1.05,.2),lamp=(.7,.85,.4),amb=(.26,.28,.20))}[style]
    w.light(376,314,P['torch'],470,-.04,.46,9); w.light(322,229,[v*.85 for v in P['torch']],330,-.35,.40,9); w.light(278,357,[v*.85 for v in P['torch']],300,math.pi+.1,.42,9); w.light(428,389,[v*.8 for v in P['torch']],330,-.12,.42,9)
    w.light(283,455,P['fire'],150,skip=10); w.light(450,300,[v*.9 for v in P['fire']],120,skip=3); w.light(880,130,P['alarm'],290); w.light(604,104,P['lamp'],170); w.light(888,392,[v*.7 for v in (P['alarm'] if style!='plague' else P['fire'])],120,skip=20); w.light(764,236,(.35,.6,.08),80,skip=9)
    w.lit(P['amb'],7 if style!='blood' else 4)
G={'night':(g_night,(.24,.30,.42)),'blood':(g_blood,(.20,.17,.20)),'plague':(g_plague,(.40,.52,.22))}
if __name__=='__main__':
    for st in sys.argv[1:] or ['night','blood','plague']:
        w=build(st); fx(w); lights(w,st); g,f=G[st]; im=w.final(g,f); Image.fromarray(im).save(f'g_{st}.png'); Image.fromarray(im).resize((1920,1080),0).save(f'G_{st}.png')
