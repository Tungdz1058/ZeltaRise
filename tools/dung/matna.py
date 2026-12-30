"""Mặt nạ của Mister V: ba vẻ mặt, vẽ thành ảnh màu và ảnh tự sáng."""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np,math
Z=1024; S=2; W=Z*S
def P(l): return [(x*W,y*W) for x,y in l]
for k in range(3):
    im=Image.new('RGB',(W,W),(226,219,204)); d=ImageDraw.Draw(im); g=Image.new('L',(W,W),0); e=ImageDraw.Draw(g)
    r=np.random.default_rng(3); n=np.array(Image.fromarray((r.random((40,40))*255).astype('u1')).resize((W,W),Image.BICUBIC)).astype('f4')/255
    # má hóp, mũi
    sh=Image.new('L',(W,W),0); q=ImageDraw.Draw(sh)
    for x in (.26,.74): q.ellipse(P([(x-.10,.50),(x+.10,.66)]),fill=120)
    q.polygon(P([(.47,.44),(.53,.44),(.57,.60),(.43,.60)]),fill=110); q.ellipse(P([(.18,.86),(.82,1.1)]),fill=130)
    sh=sh.filter(ImageFilter.GaussianBlur(W*.03)); a=np.array(im).astype('f4')*(1-np.array(sh)[...,None]/255*.55)*(.82+.24*n[...,None]); im=Image.fromarray(np.clip(a,0,255).astype('u1')); d=ImageDraw.Draw(im)
    red=(150,14,18); dark=(9,5,5)
    for s in (-1,1):   # mắt và mày
        cx=.5+s*.185; cy=.395
        if k==1:
            pts=[(cx+math.cos(t)*.105,cy+.035-math.sin(t)*.075) for t in np.linspace(0,math.pi,40)]; d.line(P(pts),fill=dark,width=int(W*.030),joint='curve'); d.line(P([(x,y-.020) for x,y in pts]),fill=red,width=int(W*.012),joint='curve')
        else:
            t0=.0 if k==0 else s*.30; f=lambda rx,ry: [(cx+math.cos(t)*rx*math.cos(t0)-math.sin(t)*ry*math.sin(t0),cy+math.cos(t)*rx*math.sin(-t0)*-1*-1+math.sin(t)*ry*math.cos(t0)) for t in np.linspace(0,2*math.pi,60)]
            d.polygon(P(f(.125,.078 if k==0 else .060)),fill=red); d.polygon(P(f(.108,.062 if k==0 else .044)),fill=dark)
            for rr,v in ((.026,110),(.017,255)): e.ellipse(P([(cx-rr,cy-rr),(cx+rr,cy+rr)]),fill=v)
            d.ellipse(P([(cx-.022,cy-.022),(cx+.022,cy+.022)]),fill=(255,190,60) if k==0 else (255,70,30))
        b=[(cx-s*.10,.265+(.05 if k==2 else 0)),(cx,.235+(.0 if k!=2 else .01)),(cx+s*.12,.275-(.05 if k==2 else 0))]; d.line(P(b),fill=red,width=int(W*.016),joint='curve')
    # nụ cười
    top=lambda x:.60+.115*(1-((x-.5)/.40)**2); bot=lambda x:.60+.300*(1-((x-.5)/.41)**2)**.8 if abs(x-.5)<.41 else .6
    X=np.linspace(.10,.90,80); d.polygon(P([(x,top(x)-.028-(.02*abs(x-.5)/.4)) for x in X]+[(x,bot(x)+.022) for x in X[::-1]]),fill=red); d.polygon(P([(x,top(x)) for x in X]+[(x,bot(x)) for x in X[::-1]]),fill=(20,6,6))
    d.polygon(P([(x,top(x)+.014) for x in X[3:-3]]+[(x,bot(x)-.016) for x in X[::-1][3:-3]]),fill=(224,212,176))
    mid=[(x,(top(x)+bot(x))/2) for x in X[3:-3]]; d.line(P(mid),fill=(30,10,8),width=int(W*.008),joint='curve')
    for i in range(15):
        x=.165+i*.048; d.line(P([(x,top(x)+.01),(x+(x-.5)*.03,bot(x)-.012)]),fill=(30,10,8),width=int(W*.006))
    d.line(P([(.40,.0),(.375,.09),(.395,.15),(.36,.23),(.372,.30)]),fill=(60,52,48),width=int(W*.006),joint='curve'); d.line(P([(.395,.15),(.33,.19)]),fill=(60,52,48),width=int(W*.004))
    d.polygon(P([(.79,.49),(.82,.55),(.79,.63),(.76,.55)]),fill=(205,150,40))
    im.resize((Z,Z),Image.LANCZOS).save(f'mat/matna{k}.png'); g.filter(ImageFilter.GaussianBlur(W*.004)).resize((Z//2,Z//2)).save(f'mat/matna{k}_e.png')
