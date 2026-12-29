"""Ghép tiếng động từ bản thu thật (nguồn ghi ở assets/sfx/NGUON.md). Dùng: python3 tools/audio/real.py <thư mục nguồn> <thư mục ra>"""
import sys,os,subprocess,wave,numpy as np
from scipy.signal import butter,sosfilt,resample_poly,fftconvolve
R=44100; SRC,O=sys.argv[1],sys.argv[2]; os.makedirs(O,exist_ok=True); CC=SRC+'/cc/sound/CC-Sounds/'; ES=SRC+'/esc/audio/'; rng=np.random.default_rng(5)
USED=set()
def rd(p,a=0.,b=None,st=False):
    USED.add(os.path.relpath(p,SRC))
    x=np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',p,'-ac','2' if st else '1','-ar',str(R),'-f','f32le','-'],capture_output=True,check=True).stdout,'<f4').astype(float)
    x=x.reshape(-1,2).T if st else x; return x[...,int(a*R):None if b is None else int(b*R)].copy()
def filt(x,f,t,o=2): return sosfilt(butter(o,np.array(f)/(R/2),t,output='sos'),x)
def lp(x,f): return filt(x,f,'low')
def hp(x,f): return filt(x,f,'high')
def bell(x,f,w,g): return x+filt(x,[f/w,f*w],'band')*g
def rate(x,k): n=int(len(x)/k); return np.interp(np.arange(n)*k,np.arange(len(x)),x)   # k>1: nhanh và cao hơn
def trim(x,th=.02,pre=.002): i=np.argmax(np.abs(x)>th*np.abs(x).max()); return x[max(0,i-int(pre*R)):]
def nm(x,g=1.): return x/np.abs(x).max()*g
def fade(x,i=.001,o=.05): x=x.copy(); a,b=int(i*R)+1,min(int(o*R)+1,len(x)); x[:a]*=np.linspace(0,1,a); x[-b:]*=np.linspace(1,0,b)**1.5; return x
def lim(x,d=2.): return np.tanh(nm(x)*d)/np.tanh(d)          # ép đỉnh để nghe chắc mà không vỡ tiếng
def mix(*xs):
    y=np.zeros(max(int(t*R)+len(x) for t,x in xs))
    for t,x in xs: y[int(t*R):int(t*R)+len(x)]+=x
    return y
def room(x,wet=.2,d=1.1,br=3200,dark=140):                      # vang của nhà xưởng bê tông
    n=int(d*R); t=np.arange(n)/R; h=rng.standard_normal(n)*np.exp(-t*6.9/d); h=hp(lp(h,br),dark); h[:int(.012*R)]=0
    for q,g in((.017,.9),(.029,.7),(.043,.55),(.071,.4)): h[int(q*R)]+=g*6
    w=fftconvolve(x,h); w*=wet*np.abs(x).max()/np.abs(w).max()*1.0; y=np.zeros(len(w)); y[:len(x)]=x; return y+w
LV=dict(shot=.30,smg=.20,shotgun=.50,sniper=.46,reload=.13,reload_smg=.13,reload_sniper=.13,shell=.12,empty=.05,brass=.03,swap=.09,hurt=.33,down=.30,cough=.22,siren=.27,alarm=.16,roar=.46,rage=.40,screech=.20,snarl=.24,gurgle=.20,howler=.30,groan=.25,breath=.30,fuse=.14,boom=.60,slam=.55,clang=.17,splash=.18,drip=.10,burn=.09,kill=.24,hit=.13,far=.16)
def loud(x): k=int(.05*R); return np.sqrt(np.convolve(x*x,np.ones(k)/k,'same').max())
def save(n,x,g=.95,o=.06):
    x=fade(hp(x,25),.0008,o); v=LV.get(n) or LV.get(n.rstrip('0123456789')) or LV[n.split('_')[0]]; x=nm(x); q=v/loud(x)
    if q>g: x=np.tanh(x*q/g)*g*(1 if q/g<1.6 else 1); x=x*min(1.25,v/loud(x)); x=np.clip(x,-.97,.97)   # đỉnh quá nhọn thì ép bớt
    else: x=x*q
    w=wave.open(f'{O}/{n}.wav','wb'); w.setparams((1,2,R,0,'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def main():
    # ---- súng ----
    G=CC+'fire_gun/'; ri=[trim(rd(G+f'rifles/automatic_rifle/indoor_gunfire/556_auto_rifle_shot_0{i}.ogg')) for i in(1,2,3)]; ro=[trim(rd(G+f'rifles/automatic_rifle/outdoor_gunfire/556_auto_rifle_shot_0{i}.ogg')) for i in(1,2,3)]
    tail=lp(trim(rd(CC+'explosion/huge/explosion_huge_2.ogg')),1400)
    for i in range(3):
        a=lim(ro[i],2.6)*.75; b=lim(ri[i],2.2)*.8; x=mix((0,a[:int(.45*R)]),(0,lp(b,900)[:int(.35*R)]*1.1)); save(f'shot{i}',room(lim(x,1.5),.20,.9),.80,.2)
        a=lim(rate(ro[i],1.22),2.4)*.8; c=lim(rate(trim(rd(G+'machineguns/machinegun_1.ogg',0,.5)),1.08),2.); x=mix((0,hp(a,140)[:int(.25*R)]),(0,c[:int(.22*R)]*.55)); save(f'smg{i}',room(lim(x,1.3),.13,.6),.66,.15)
    sg=trim(rd(G+'shotguns/shotgun_1.ogg')); g0=trim(rd(G+'generic/genericgun_1.ogg')); rf=trim(rd(G+'rifles/rifle_1.ogg'))
    pump=trim(rd(CC+'reload/mag_fed_bolt_action_rifle/bolt_action_rifle_load_02.ogg',2.05,2.75))
    save('shotgun',mix((0,room(lim(mix((0,lim(sg,2.4)[:int(1.*R)]),(0,lp(lim(rate(rf,.8),2.),500)*.8)),1.7),.28,1.4)),(.40,nm(hp(pump,300))*.20)),.95,.3)
    save('sniper',room(lim(mix((0,lim(g0,2.8)),(0,lim(rf,2.)*.55),(.02,nm(tail)[:int(1.6*R)]*.28)),1.7),.42,2.4,2600),.95,.7)
    # ---- thay đạn: đúng nhịp với thời gian nạp của từng khẩu ----
    B=CC+'reload/'; bo=[rd(B+f'mag_fed_bolt_action_rifle/bolt_action_rifle_load_0{i}.ogg') for i in(1,2,3,4)]; pp=[rd(B+f'pocket_pistol/pocket_pistol_load_0{i}.ogg') for i in(1,2,3,4)]
    def cut(x,a,b): return nm(fade(x[int(a*R):int(b*R)],.004,.04))
    out,ins,bolt=cut(bo[2],.0,.42),cut(bo[1],.0,.68),cut(bo[1],1.92,2.80)
    save('reload',room(mix((0,rate(out,1.05)*.75),(.50,rate(ins,1.25)*.85),(1.00,rate(bolt,2.)*1.)),.07,.5),.62)
    save('reload_smg',room(mix((0,rate(out,1.3)*.6),(.40,cut(pp[0],.10,.55)*.8),(.88,cut(pp[2],.95,1.55)*.9)),.07,.5),.56)
    save('reload_sniper',room(mix((0,rate(cut(bo[2],0,.6),.95)*.8),(.62,rate(cut(bo[3],.3,1.15),1.2)*.8),(1.30,rate(cut(bo[3],2.0,2.88),1.45)*1.)),.08,.6),.66)
    for i in range(4): save(f'shell{i}',room(trim(rd(B+f'tube_fed_shotgun/shell_load_0{i+1}.ogg'),.12,.03)[:int(.42*R)],.06,.4),.60)
    save('empty',trim(rd(G+'empty_1.ogg')),.45)
    for i,n in enumerate(('brass_eject','brass_eject_1')): save(f'brass{i}',trim(rd(G+n+'.ogg',.45,1.8),.1),.35)
    # ---- giọng người khi trúng đòn ----
    hm=[trim(rd(CC+f'deal_damage/hurt_m/hurt_m_{i}.ogg')) for i in(1,2,3,4)]; hf=[trim(rd(CC+f'deal_damage/hurt_f/hurt_f_{i}.ogg')) for i in(1,2,4,5)]; fl=[trim(rd(CC+f'melee_hit_flesh/default/unarmed_hit_flesh_{i}.ogg')) for i in(1,2,3,4)]
    for w,k in(('fort',.93),('kenza',1.07),('bucker',.86)):
        for i in range(4): save(f'hurt_{w}{i}',room(mix((0,nm(rate(hm[i],k))),(0,nm(lp(fl[i],1800))*.45)),.10,.7),.72)
    for i in range(4): save(f'hurt_renna{i}',room(mix((0,nm(hf[i])),(0,nm(lp(fl[i],1800))*.40)),.10,.7),.70)
    # ---- còi hú: còi phòng không quay tay thu thật ----
    cd=glob_one(ES,'1-54084'); s=nm(rd(cd)); s=bell(hp(s,180),570,1.5,.4); up=s[:int(3.4*R)]; hold=s[int(3.2*R):int(4.9*R)]
    n=int(3.4*R); k=1-.42*(np.arange(n)/n)**1.4; ph=np.cumsum(k); src=np.concatenate([hold,hold[::-1],hold,hold[::-1]]); dn=np.interp(ph%len(src),np.arange(len(src)),src)*np.linspace(1,0,n)**1.3
    f=int(.25*R); y=np.zeros(len(up)+len(dn)-f); y[:len(up)]+=up*np.r_[np.ones(len(up)-f),np.linspace(1,0,f)]; y[len(up)-f:]+=dn*nm(np.sqrt((up[-f:]**2).mean())/max(1e-6,np.sqrt((dn[:f]**2).mean()))*np.ones(1))[0]*np.r_[np.linspace(0,1,f),np.ones(len(dn)-f)]
    save('siren',room(lim(y,1.4),.55,2.8,2400),o=1.2)
    more()
def crea(x,k,lo,hi): return bell(lp(hp(rate(x,k),lo),hi),hi*.35,1.6,.5)
def shape(x,a,b): n=len(x); t=np.linspace(0,1,n); return x*np.interp(t,[0,a,b,1],[0,1,1,0])
def more():
    e=lambda k:trim(rd(glob_one(ES,k)),.04); W=CC+'environment/weather/'
    # ---- quái lớn và quái lạ: tiếng thú thật hạ giọng, không có tiếng hú kéo dài ----
    cow,cow2,pig,pig2,sq=e('2-103426'),e('2-103423'),e('2-158746-A'),e('1-208757-E'),e('5-103416'); near=trim(rd(W+'thunder_near.ogg',0,3.))
    x=shape(crea(cow,.50,45,1500)[:int(1.9*R)],.06,.45); y=shape(crea(pig,.55,50,1900)[:int(1.9*R)],.05,.5); save('roar',room(lim(mix((0,nm(x)),(.03,nm(y)*.8),(0,nm(lp(near,260)[:int(1.6*R)])*.5)),2.2),.35,2.2,2200),o=.5)
    save('rage',room(lim(mix((0,shape(nm(crea(pig,.72,60,2300)[:int(1.*R)]),.05,.5)),(.02,shape(nm(crea(cow2,.62,60,1700)[:int(.9*R)]),.05,.5)*.6)),2.),.28,1.5,2400),o=.4)
    save('screech',room(shape(lp(rate(sq,.62),2300)[:int(.62*R)],.08,.35),.22,1.),o=.2); save('snarl',room(shape(crea(pig,.85,80,2600)[:int(.6*R)],.06,.5),.18,.9),o=.2)
    save('howler',room(shape(lp(crea(cow2,.78,70,1500),1300)[:int(1.05*R)],.12,.6),.25,1.2,1600),o=.35)   # Kẻ Tru: một tiếng rống ngắn, trầm
    save('gurgle',room(shape(crea(pig2,.62,60,1300)[:int(.9*R)],.1,.6),.2,1.),o=.2)
    zd=[trim(rd(CC+f'mon_death/zombie_death/zombie_death_{i}.ogg')) for i in(1,3,4)]
    for i,(x,k) in enumerate(zip(zd,(.86,.55,.84))): save(f'groan{3+i}',room(lp(rate(x,k),3000),.22,1.),o=.2)
    # ---- người ----
    hm=trim(rd(CC+'deal_damage/hurt_m/hurt_m_1.ogg')); hf=trim(rd(CC+'deal_damage/hurt_f/hurt_f_2.ogg')); body=trim(rd(CC+'melee_hit_flesh/big_bash/big_bash_flesh_1.ogg')); cl=trim(rd(CC+'smash_fail/metal/smash_fail_metal_3.ogg'))
    save('down_m',room(mix((0,nm(rate(hm,.80))),(.50,nm(lp(body,900))*.8),(.62,nm(cl)*.12)),.18,1.1),o=.3); save('down_f',room(mix((0,nm(rate(hf,.90))),(.52,nm(lp(body,900))*.7),(.64,nm(cl)*.12)),.18,1.1),o=.3)
    save('cough0',e('1-30830')[:int(1.1*R)],o=.2); save('cough1',e('4-169726')[:int(.8*R)],o=.2)
    br=rd(glob_one(ES,'1-18631')); save('breath',room(crea(br,.55,40,1200)[:int(3.2*R)],.3,2.,1800),o=.8)
    # ---- nổ, đập, vỡ ----
    ex,ex2=[trim(rd(CC+f'explosion/huge/explosion_huge_{i}.ogg')) for i in(1,2)]; ed=trim(rd(CC+'explosion/default/explosion_default_1.ogg')); conc=trim(rd(CC+'smash_success/concrete/smash_success_concrete.ogg')); veh=[trim(rd(CC+f'smash_success/hit_vehicle/hit_vehicle{i}.ogg')) for i in(1,2)]
    save('boom',room(lim(mix((0,lim(ed,2.5)),(0,nm(ex2)*.8),(.03,nm(ex)[:int(2.6*R)]*.6)),1.6),.25,2.),o=.8)
    save('slam',room(lim(mix((0,nm(hp(conc,35))),(0,nm(veh[1])*.45),(0,lp(lim(ed,2.),500)*.6)),1.8),.25,1.6),o=.4)
    save('clang',room(mix((0,nm(trim(rd(CC+'smash_fail/metal/smash_fail_metal.ogg')))),(0,nm(veh[0])*.4)),.25,1.2),o=.3)
    gb=[trim(rd(CC+f'mon_death/zombie_gibbed/zombie_gibbed_{i}.ogg')) for i in(1,2)]; st=[trim(rd(CC+f'melee_hit_flesh/big_stabbing/big_stabbing_flesh_{i}.ogg')) for i in(2,3)]; fl=[trim(rd(CC+f'melee_hit_flesh/default/unarmed_hit_flesh_{i}.ogg')) for i in(3,4,5)]
    save('kill0',mix((0,nm(gb[0])),(0,nm(hp(body,40))*.6))[:int(.8*R)],o=.3); save('kill1',mix((0,nm(gb[1][:int(.6*R)])*.8),(0,nm(hp(body,40))*.7)),o=.2); save('kill2',mix((0,nm(st[0])),(.02,nm(rate(gb[0],1.15))*.7)),o=.2)
    for i in range(3): save(f'hit{i}',trim(hp(fl[i],90),.2)[:int(.16*R)],o=.05)
    # ---- môi trường ----
    dr=e('2-139749'); far=lambda x,f=900:room(lp(x,f),1.2,3.2,900,60); al=rd(CC+'environment/ambient/alarm.ogg'); save('alarm',room(al,.35,1.4,2600),o=.25)
    wv=e('3-164592'); save('splash',room(wv[:int(1.1*R)],.15,.9),o=.3); save('drip',room(hp(dr,300)[:int(1.2*R)],.9,1.8),o=.5)
    fr=rd(glob_one(ES,'4-171207')); save('burn',hp(fr,160)[int(.3*R):int(1.9*R)],o=.3)
    hs=np.linspace(.1,1,int(.7*R))**2; save('fuse',mix((0,nm(hp(fr,1500)[:int(.7*R)])*hs),(0,nm(crea(pig2,1.1,120,2200)[:int(.7*R)])*hs*.7)),o=.03)
    th=rd(W+'thunder_far.ogg'); sm=trim(rd(CC+'smash_success/metal/smash_success_metal_1.ogg')); dm=trim(rd(CC+'open_door/door_metal/open_door_metal.ogg'))
    save('far0',far(sm,1100),o=1.2); save('far1',lp(th[int(1.*R):int(7.5*R)],700),o=2.); save('far2',far(mix((0,nm(dm)),(1.1,nm(rate(sm,.8))*.4)),1300),o=1.2); save('far3',far(mix((0,nm(cl)),(.42,nm(cl)*.6),(.95,nm(cl)*.35)),1500),o=1.2); save('far4',lp(th[int(5.*R):int(10.*R)],600),o=2.); save('far5',far(rate(veh[1],.6),500),o=1.2)
import glob,re
def glob_one(d,k): return sorted(glob.glob(d+k+'*'))[0]
def credits(p,extra=''):
    lic=open(SRC+'/esc/LICENSE').read(); rows=[]
    for u in sorted(USED):
        f=os.path.basename(u)
        if u.startswith('esc'): m=re.search(r'\['+re.escape('-'.join(f.split('-')[:3]))+r'\.ogg\]: clip derived from (.*?) \((\S+)\) by (.*?) \[(.*?)\]',lic); rows.append((m[1],m[3],m[4],m[2]))
        else:
            for l in open(os.path.join(SRC,os.path.dirname(u),'credits.md')):
                c=[q.strip().strip('*') for q in l.split('|')]
                if len(c)>4 and c[1]==f: rows.append((f,c[2],c[3].strip('*'),c[4] if c[4].startswith('http') else 'https://github.com/Fris0uman/CDDA-Soundpacks'))
    open(p,'w').write('# Nguồn âm thanh\n\nCác bản thu dưới đây đã được cắt, trộn và đổi cao độ cho hợp với game. Giấy phép CC0 và CC BY cho phép dùng và sửa, CC BY cần ghi tên tác giả.\n\n| Bản thu | Tác giả | Giấy phép | Link |\n|---|---|---|---|\n'+''.join('| '+' | '.join(r)+' |\n' for r in rows)+extra); print(len(rows),'nguồn,',len(USED),'bản thu')
if __name__=='__main__':
    main(); print(len(os.listdir(O)),'file')
    if len(sys.argv)>3: credits(sys.argv[3],open(os.path.dirname(os.path.abspath(__file__))+'/nguon_nhac.md').read())
