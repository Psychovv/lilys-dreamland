"""Sintetiza todos os sons do jogo (nada baixado, nada com direito autoral de terceiros). Saída: jogo/sons/*.ogg
uso: python sons.py [nome,nome]   (sem nome, refaz todos)"""
import numpy as np,subprocess,os,sys
SO=sys.argv[1].split(",") if len(sys.argv)>1 else None
from scipy.signal import butter,sosfilt,fftconvolve,lfilter
SR=44100;OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','jogo','sons','');R=np.random.default_rng(11)
T=lambda d:np.arange(int(SR*d))/SR
def filt(x,f,t='low',o=2):return sosfilt(butter(o,np.array(f)/(SR/2),t,output='sos'),x)
def ru(d):return R.standard_normal(int(SR*d))
def env(d,a=.005,k=5.):t=T(d);return np.minimum(t/a,1)*np.exp(-k*t/d)
def sweep(f0,f1,d,forma='sin',c=1.):
    t=T(d);f=f0*(f1/f0)**((t/d)**c);p=2*np.pi*np.cumsum(f)/SR
    return np.sin(p) if forma=='sin' else (2*((p/(2*np.pi))%1)-1 if forma=='saw' else np.sign(np.sin(p)))
def IR(d,k,corte):x=np.stack([filt(ru(d),corte),filt(ru(d),corte)],1)*np.exp(-k*T(d)/d)[:,None];return x/np.sqrt((x**2).sum(0))
SALA=IR(1.6,6,3800);TUBO=IR(1.1,5,2200);NAVE=IR(4.5,5,2600)
def st(x,pan=0.):
    if x.ndim==2:return x
    return np.stack([x*np.sqrt((1-pan)/2),x*np.sqrt((1+pan)/2)],1)*1.2
def rev(x,ir=SALA,w=.5):x=st(x);y=np.stack([fftconvolve(x[:,i],ir[:,i]) for i in(0,1)],1);y[:len(x)]*=1;o=y*w;o[:len(x)]+=x;return o
def mix(*L):
    n=max(max(0,int(SR*t))+len(x) for t,x in L);o=np.zeros((n,2))
    for t,x in L:i=max(0,int(SR*t));x=st(x);o[i:i+len(x)]+=x
    return o
def loop(x,f=1.):
    n=int(SR*f);x=st(x);a=np.sqrt(np.linspace(0,1,n))[:,None];y=x[:-n].copy();y[:n]=y[:n]*a+x[-n:]*np.sqrt(1-a**2);return y
def grava(n,x,pico=.9,sat=0,q=5):
    if SO and n not in SO:return
    x=st(x)
    if sat:x=np.tanh(x*sat)
    x=x/np.abs(x).max()*pico;subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a',str(q),OUT+n+'.ogg'],input=x.astype(np.float32).tobytes(),check=True);print(n,round(len(x)/SR,1),'s')
os.makedirs(OUT,exist_ok=True)
nota=lambda n:440*2**((n-69)/12)
# ---- ambiente
def drone(d,fs,mov=.13):
    t=T(d);o=np.zeros(len(t))
    for i,(f,v) in enumerate(fs):o+=v*np.sin(2*np.pi*f*t+3*np.sin(2*np.pi*mov*(1+i*.31)*t+i))*(.7+.3*np.sin(2*np.pi*.05*(1+i*.4)*t+i*2))
    return o
d=26;amb=st(drone(d,[(38,.9),(38.7,.8),(57.2,.35),(76.8,.18),(113,.08)]))+st(filt(ru(d),[90,420],'band'))*.16
for tt,f in((4,620),(11.5,410),(18,760)):
    g=rev(sweep(f,f*.82,2.6)*np.sin(np.pi*T(2.6)/2.6)**2*.09,NAVE,1.4);i=int(tt*SR);g=g[:len(amb)-i];amb[i:i+len(g)]+=g
grava('ambiente',loop(amb,2),.6)
t=T(8);v=filt(ru(8),[180,900],'band')*(.8+.2*np.sin(2*np.pi*7.3*t))+.25*np.sin(2*np.pi*58*t)+.1*np.sin(2*np.pi*117*t);grava('ventilador',loop(v,1),.5)
c=filt(ru(6),[700,6500],'band')*.5+filt(ru(6),[2500,9000],'band')*(R.random(int(SR*6))>.9992).astype(float)*30;grava('chiado_camera',loop(c+.12*np.sin(2*np.pi*60*T(6)),.6),.5)
t=T(4);z=filt(sweep(120,120,4,'saw')+.6*sweep(240.6,240.6,4,'saw'),[400,3200],'band')*(.85+.15*np.sign(np.sin(2*np.pi*31*t)));grava('luz_zumbido',loop(z,.4),.5)
# ---- escritório
tr=filt(ru(.5),[250,1500],'band')*np.linspace(.5,1,int(SR*.5));im=mix((0,sweep(105,34,.6)*env(.6,.002,5)*1.4),(0,filt(ru(.4),2600)*env(.4,.001,9)),*[(0,np.sin(2*np.pi*f*T(1.1))*env(1.1,.001,k)*.16) for f,k in((311,6),(487,7),(742,8),(1130,10),(1710,12))])
grava('porta_fecha',rev(mix((0,tr[:int(SR*.16)]*.5),(.15,im)),SALA,.7),.95,1.2);grava('porta_abre',rev(mix((0,tr*np.exp(-3*T(.5))*.7),(.02,sweep(70,120,.35)*env(.35)*.6),(.34,filt(ru(.12),1800)*env(.12)*.7)),SALA,.6),.7)
grava('clique',mix((0,filt(ru(.03),[1500,7000],'band')*env(.03,.0005,6)),(.05,filt(ru(.02),[900,4000],'band')*env(.02,.0005,6)*.6)),.6)
gr=mix(*[(i*.035,(np.sin(2*np.pi*(900+i*60)*T(.12))*.3+filt(ru(.12),[1200,5000],'band'))*env(.12,.001,8)) for i in range(7)],(.24,sweep(180,70,.25)*env(.25)*1.2));grava('grade',rev(gr,TUBO,.7),.8)
grava('troca_camera',mix((0,filt(ru(.26),[900,8000],'band')*env(.26,.002,3)),(0,np.sign(np.sin(2*np.pi*940*T(.05)))*.25)),.5)
grava('monitor_abre',mix((0,filt(ru(.18),[300,3000],'band')*env(.18,.03,3)*.7),(.12,filt(ru(.5),[1200,9000],'band')*env(.5,.02,4)*.6),(.12,sweep(300,1500,.18)*env(.18,.02,3)*.25)),.6);grava('monitor_fecha',mix((0,sweep(1300,180,.16)*env(.16,.005,4)*.3),(.08,filt(ru(.14),2200)*env(.14,.001,6))),.6)
# ---- aproximação
def passo(v=1.):s=R.uniform(.88,1.12);return mix((0,sweep(92*s,38,.3)*env(.3,.003,5)*v),(0,filt(ru(.12),900)*env(.12,.001,6)*v*.8),(.02,np.sin(2*np.pi*430*s*T(.25))*env(.25,.001,8)*.07*v),(.05,filt(ru(.09),[1500,4500],'band')*env(.09,.002,5)*.08*v))
def anda(n,dt,v,ir,w):return rev(mix(*[(i*dt+R.uniform(-.02,.02),passo(v*(1-i*.07))) for i in range(n)]),ir,w)
def arr(d):x=filt(ru(d),[R.uniform(800,1500),R.uniform(2400,4200)],'band',3);m=np.sin(np.pi*T(d)/d)**1.5*(.6+.4*np.sin(2*np.pi*R.uniform(18,34)*T(d)));return x*m
grava('duto',rev(mix(*[(i*.42+R.uniform(0,.08),arr(.42)*R.uniform(.6,1)) for i in range(6)],*[(i*.42+.3,sweep(150,62,.24)*env(.24,.002,5)*.9) for i in range(6)]),TUBO,1.),.85)
grava('corrida',rev(mix(*[(sum([.2]*i),passo(.35+i*.045)) for i in range(20)]),SALA,.6),.98,1.3)
grava('batida',rev(mix(*[(i*.27,mix((0,sweep(88,28,.5)*env(.5,.001,5)*1.5),(0,filt(ru(.25),1700)*env(.25,.001,7)),(0,np.sin(2*np.pi*286*T(.6))*env(.6,.001,6)*.2),(0,np.sin(2*np.pi*431*T(.6))*env(.6,.001,7)*.14))) for i in range(3)]),SALA,.8),.98,1.4)
# respiração / servo na porta
def servo(f0,f1,d):return filt(sweep(f0,f1,d,'saw'),[300,2600],'band')*np.sin(np.pi*T(d)/d)**.6
grava('presenca',rev(mix((0,servo(130,210,.7)*.35),(.8,servo(210,150,.5)*.3),(.2,filt(ru(1.6),[250,1300],'band')*np.sin(np.pi*T(1.6)/1.6)**2*.7),(2.0,filt(ru(1.4),[200,900],'band')*np.sin(np.pi*T(1.4)/1.4)**2*.6)),SALA,.8),.5)
# ---- sustos: um grito de receita própria para cada um. Todos no teto do volume do começo ao fim; o jogo corta no meio
def voz_(f0,forma,rouco=.3,sopro=.25,sem=0):
    """garganta: pulsos no tom f0 (com falhas) passando por ressonâncias que se movem. forma: [(Hz no começo, no meio, no fim, largura, força)]"""
    r=np.random.default_rng(sem);n=len(f0);j=filt(r.standard_normal(n),90);j/=np.abs(j).max();f=f0*(1+.10*rouco*j);p=np.cumsum(f)/SR
    g=(p%1)**3-.25;g*=1-rouco*.75*((p*.5%1)>.5);g=g+sopro*r.standard_normal(n)*(.4+(p%1)) # um pulso sim, um não: voz rasgada
    o=np.zeros(n);B=512
    for a,b,c,q,v in forma:
        fr=np.interp(np.arange(n)/n,[0,.4,1],[a,b,c]);y1=y2=0.;y=np.empty(n)
        for i in range(0,n,B):
            w=2*np.pi*fr[i]/SR;k=np.exp(-np.pi*q/SR);A=[1,-2*k*np.cos(w),k*k];z=[-A[1]*y1-A[2]*y2,-A[2]*y1];s,_=lfilter([1-k],A,g[i:i+B],zi=z);y[i:i+B]=s;y1=s[-1];y2=s[-2]
        o+=v*y/np.abs(y).max()
    return o/np.abs(o).max()
def curva(d,*P):x,y=zip(*P);return np.interp(T(d)/d,x,y)
def duro(x,g):x=np.tanh(x/np.sqrt((x**2).mean())*g);return x/np.abs(x).max()
def larg(x,ms=7):return np.stack([x,np.roll(x,int(SR*ms/1000))],1)
def s_lily(): # guincho agudíssimo que quebra
    d=1.5;v=curva(d,(0,900),(.08,1500),(.35,1720),(.4,1250),(.55,1800),(1,1500))*(1+.06*np.sin(2*np.pi*31*T(d)))
    return duro(voz_(v,[(2100,2600,2300,260,1),(3500,3900,3600,350,.8),(1200,1500,1300,200,.5)],.8,.5,3),2.6)
def s_lily2(): # a mesma garganta: um ronco baixinho enquanto espia, e o guincho sobe de uma vez
    a=.44;t=T(a);z=voz_(curva(a,(0,95),(1,150)),[(500,800,900,120,1),(1700,1900,2200,200,.4)],1.,.5,21)*np.linspace(.10,.24,len(t));d=1.4
    v=curva(d,(0,620),(.06,1650),(.22,1900),(.26,1380),(.5,1980),(1,1600))*(1+.08*np.sin(2*np.pi*37*T(d)));return np.concatenate([z,duro(voz_(v,[(1700,2500,2300,240,1),(3200,3700,3500,350,.8),(1000,1400,1200,180,.6)],.9,.5,22),2.6)])
def s_lola(): # uma palavra gritada que emperra: pedaços repetidos e tom em degraus
    d=1.2;x=voz_(curva(d,(0,420),(.2,640),(1,560)),[(700,1000,600,110,1),(1300,1700,2100,140,.9),(2900,3000,2800,200,.5)],.5,.15,5);o=[];t=0
    for dur,rep,tom in((.10,1,1),(.055,4,1),(.16,1,1.12),(.04,5,.84),(.12,2,1.3),(.03,8,1.05),(.2,2,.7)):
        n=int(SR*dur);p=x[t:t+int(n*tom)+2];p=np.interp(np.arange(n)*tom,np.arange(len(p)),p);p*=np.minimum(np.arange(n)/60,1)*np.minimum((n-np.arange(n))/60,1);o+=[p]*rep;t=min(t+n,len(x)-int(SR*.4))
    x=np.concatenate(o);k=7;x=np.repeat(x[::k],k)[:len(x)];return duro(np.round(x*9)/9,2.0) # poucos degraus de volume e de tempo: som de chip
def catraca(d,n,v=1.): # o pescoço comprido girando: estalos de vértebra cada vez mais juntos e a mola gemendo
    r=np.random.default_rng(31);o=np.zeros(int(SR*d));q=np.cumsum(np.linspace(1.6,.5,n)*r.uniform(.7,1.3,n));q=q/q[-1]*(d-.10)
    for i,p in enumerate(q):
        f=r.uniform(420,760);c=(filt(r.standard_normal(int(SR*.05)),[500,3600],'band')*1.6+sum(np.sin(2*np.pi*f*k*T(.05))*a for k,a in((1,.8),(2.43,.5),(4.1,.25))))*env(.05,.0005,7);j=int(p*SR);c=c[:len(o)-j];o[j:j+len(c)]+=c*r.uniform(.5,1)
    t=T(d);p=np.cumsum(92+30*np.sin(np.pi*t/d)+9*np.sin(2*np.pi*3.1*t))/SR;g=filt((2*(p%1)-1)*(.5+.5*np.sin(2*np.pi*19*t)),[240,1500],'band')*np.sin(np.pi*t/d)**.8;return (o*.8+g*.55)*v
def s_kiki(): # só o pescoço estalando enquanto a cara chega de lado; depois o berro de bicho grande, que sobe rachando e desaba
    a=.44;return np.concatenate([catraca(a,9,.16),b_kiki()])
def b_kiki():
    d=1.5;v=curva(d,(0,300),(.14,620),(.4,780),(.62,540),(1,310))*(1+.05*np.sin(2*np.pi*13*T(d)))
    return duro(voz_(v,[(620,1250,700,110,1),(1300,1900,1400,150,.9),(2900,3200,2600,300,.4)],1.,.5,7)+.10*np.sin(2*np.pi*np.cumsum(v*.5)/SR),2.2)
def s_cao(): # quase nada; depois uma voz grossa num alto-falante estourado
    a=.42;z=np.sin(2*np.pi*58*T(a))*.05+filt(ru(a),[200,900],'band')*.02;d=1.3;v=curva(d,(0,105),(.1,128),(.6,96),(1,70))
    x=voz_(v,[(520,640,420,80,1),(980,1150,800,90,.9),(2400,2500,2300,160,.6)],.6,.1,9)+.6*voz_(v*1.498,[(560,700,460,90,1),(1700,1500,1300,150,.7)],.4,.1,10)
    x=np.clip(x*7,-1,.55);x=filt(x,[190,3400],'band',3)*(.62+.38*np.sign(np.sin(2*np.pi*24*T(d))+.3));return np.concatenate([z,duro(x,2.4)])
def s_ed(): # passos de ferro e metal sendo rasgado, sem voz nenhuma
    d=1.6;o=np.zeros(int(SR*d));e=np.zeros(int(SR*d));t=.0
    while t<d-.03:e[int(t*SR)]=R.uniform(.5,1);t+=R.uniform(.004,.016)*(1.5-.8*min(t/.5,1)) # o atrito agarra e solta
    e=e*14+ru(d)*.35
    for f,q,v in((337,14,.5),(811,18,.9),(1397,22,1),(2213,26,1),(3089,34,.8),(4721,50,.5)):
        for i in range(0,len(o),4410):
            w=f*(1+.22*np.sin(i/SR*5.1+f)+.10*i/SR);s=filt(e[max(0,i-2000):i+4410],[w*(1-q/w*1.2),w*(1+q/w*1.2)],'band',1)[-min(4410,len(o)-i):] if i else np.zeros(4410);o[i:i+len(s)]+=v*s/(np.sqrt((s**2).mean())+1e-6)
    o=duro(o*np.interp(T(d),[0,.38,.46],[.12,.3,1]),2.2);b=lambda v:(filt(ru(.16),1500)*env(.16,.0008,6)*1.4+sweep(110,42,.16)*env(.16,.001,4)+sum(np.sin(2*np.pi*f*T(.16)) for f in(523,871,1460))*env(.16,.0005,7)*.3)*v
    return mix((0,o*.8),(.02,b(.6)),(.13,b(.7)),(.25,b(.85)),(.36,b(1.)),(.46,b(1.7)))
def s_coruja(): # um pio curto ao contrário, o estalo do pescoço e o chiado rasgado de rasga-mortalha
    d=1.2;t=T(d);w=curva(d,(0,2300),(.12,3300),(.7,2900),(1,2100));p=np.cumsum(w*(1+.03*np.sign(np.sin(2*np.pi*57*t))))/SR
    x=np.sin(2*np.pi*p+2.6*np.sin(2*np.pi*p*.27)+3*filt(ru(d),1500))*.8+filt(ru(d),[2200,7500],'band',3)*.9;x*=.6+.4*np.sign(np.sin(2*np.pi*46*t))
    c=lambda:filt(ru(.05),[700,5000],'band')*env(.05,.0004,5)*2.2
    return mix((0,pio(.3,230,.7)[::-1]*.7),(.28,c()),(.31,c()),(.34,c()*1.3),(.34,larg(duro(x,2.2),4)))
# ---- energia, relógio e fim
grava('apagao',rev(mix((0,filt(sweep(180,18,2.6,'saw'),900)*env(2.6,.01,3)),(0,sweep(70,22,2)*env(2,.002,3)*1.3),(0,filt(ru(.3),3000)*env(.3,.001,7)),(2.3,filt(ru(.2),700)*env(.2)*.4)),NAVE,.8),.95)
def caixa(n,d=1.7,des=0.):
    f=nota(n)*(1+des);t=T(d);return sum(v*np.sin(2*np.pi*f*m*t)*np.exp(-k*t) for m,v,k in((1,.6,3),(2.76,.22,6),(5.4,.1,11),(8.9,.04,18)))*np.minimum(t/.002,1)
# canção de ninar original (valsa em lá menor), também é o tema do menu
MEL=[(0,76),(1,72),(2,69),(3,71),(4.5,72),(5,74),(6,72),(7,69),(8,64),(9,65),(12,74),(13,71),(14,68),(15,69),(16.5,71),(17,72),(18,71),(19,68),(20,64),(21,69),(24,76),(25,77),(26,76),(27,72),(28.5,74),(29,76),(30,74),(31,71),(32,68),(33,69)]
BAI=[45,45,41,41,40,40,45,45,45,41,40,45]
def ninar(p,des,lento=0.):
    L=[];tt=lambda b:b*p*(1+lento*b/36)
    for b,n in MEL:L.append((tt(b),caixa(n,2,R.normal(0,des))*.5))
    for i,n in enumerate(BAI):
        for j,q in enumerate((0,12,19)):L.append((tt(i*3+j),caixa(n+q,1.6,R.normal(0,des))*.2))
    return mix(*L)
grava('caixinha',rev(ninar(.36,.004,.5),NAVE,.7),.8)
m=ninar(.62,.006);m=filt(m.T,2600).T;w=1+.004*np.sin(2*np.pi*.55*np.arange(len(m))/SR);ix=np.clip(np.cumsum(w),0,len(m)-2);m=np.stack([np.interp(ix,np.arange(len(m)),m[:,i]) for i in(0,1)],1)
m=rev(m,NAVE,1.1);d=len(m)/SR;base=st(drone(d,[(41,.8),(41.6,.7),(55,.4),(82.4,.18)]))*.22+st(filt(ru(d),[200,1100],'band'))*.02;e=np.random.default_rng(1).random(len(base))
menu=m*.8+base[:len(m)]+st(filt((e>.99985)*3.,[600,5000],'band'))*.35;grava('menu',loop(menu,3),.7)
grava('seis_horas',rev(mix(*[(i*.52,caixa(n,3.2)*.8) for i,n in enumerate((64,60,62,55,55,62,64,60))],*[(4.6+i*.9,(np.sin(2*np.pi*196*T(3))*.5+np.sin(2*np.pi*392*T(3))*.3+np.sin(2*np.pi*523*T(3))*.2+np.sin(2*np.pi*831*T(3))*.12)*np.exp(-1.6*T(3))*.9) for i in range(3)]),NAVE,.8),.85)
grava('hora',rev((np.sin(2*np.pi*147*T(2.6))*.6+np.sin(2*np.pi*294*T(2.6))*.25+np.sin(2*np.pi*353*T(2.6))*.2)*np.exp(-2*T(2.6)),NAVE,1.),.35)
grava('estatica',filt(ru(1.6),[500,9500],'band')*(.7+.3*(np.random.default_rng(3).random(int(SR*1.6)//400+1).repeat(400)[:int(SR*1.6)]))*env(1.6,.004,2),.7)
grava('glitch',mix(*[(R.uniform(0,.3),filt(ru(.06),[600,7000],'band')*env(.06,.001,3)) for _ in range(6)],(.05,servo(90,240,.35)*.8)),.45)
grava('ui_passar',filt(ru(.05),[500,2500],'band')*env(.05,.002,5),.25);grava('ui_ok',rev(mix((0,sweep(150,55,.35)*env(.35,.002,5)),(0,filt(ru(.08),2500)*env(.08)*.6)),SALA,.6),.6)
# ---- coruja: pio grave que desafina no fim, asas quase mudas e guincho agudo
def pio(d,f,cai=.94):
    t=T(d);e=np.sin(np.pi*np.clip(t/d,0,1))**.55;fr=f*np.interp(t/d,[0,.12,.7,1],[.9,1,1,cai])*(1+.012*np.sin(2*np.pi*5.5*t));p=2*np.pi*np.cumsum(fr)/SR
    return (np.sin(p)+.28*np.sin(2*p+.4)+.12*np.sin(3*p)+filt(ru(d),[f*.8,f*3],'band')*.35)*e
# corpo pesado puxado aos trancos: a garra raspa e prende no piso, a lataria treme, as penas varrem o chão e o corpo larga
def puxada(d):
    t=T(d);h=np.sin(np.pi*np.clip(t/d,0,1))**.7*np.interp(t/d,[0,.2,.8,1],[.5,1,.9,.2]);tr=np.zeros(len(t));q=0.
    while q<d-.08: # prende e solta, cada vez num ritmo
        i=int(q*SR);g=env(.09,.002,6)*R.uniform(.5,1);tr[i:i+len(g)]+=g[:len(tr)-i];q+=R.uniform(.026,.062)
    corpo=filt(ru(d),[55,420],'band')*(.35+tr)*2.6;f=R.uniform(1500,1900)*(1+.10*np.sin(2*np.pi*1.3*t+R.uniform(0,6))+.05*tr);p=2*np.pi*np.cumsum(f)/SR
    metal=(np.sin(p)+.7*np.sin(p*1.47)+.5*np.sin(p*2.13))*filt(tr,90)*.30+filt(ru(d),[1700,3600],'band')*tr*.55
    return (corpo+metal+filt(ru(d),[3500,8500],'band')*(.3+.7*filt(np.abs(ru(d)),14))*.16)*h
def garra():return mix(*[(i*.045+R.uniform(0,.012),(np.sin(2*np.pi*R.uniform(1900,2700)*T(.09))*.25+filt(ru(.09),[1500,6000],'band'))*env(.09,.0006,9)*R.uniform(.5,1)) for i in range(4)])
def larga():return mix((0,sweep(86,32,.4)*env(.4,.002,5)*1.5),(0,filt(ru(.2),700)*env(.2,.001,6)),(.03,np.sin(2*np.pi*263*T(.5))*env(.5,.001,7)*.13),(.05,np.sin(2*np.pi*611*T(.4))*env(.4,.001,8)*.08))
for i,(a,b) in enumerate(((1.15,1.0),(.9,1.3),(1.35,.8))):grava('arrasto_%d'%(i+1),rev(mix((0,garra()*.7),(.2,puxada(a)),(.2+a,larga()*.8),(.62+a,garra()*.8),(.8+a,puxada(b)),(.8+a+b,larga())),TUBO,.55),.92,1.3)
# a voz dela: um pio gravado que emperra, cai de tom e volta ao contrário, puxando o ar
def voz():
    d=1.9;t=T(d);x=pio(d,205,.55);x=np.tanh(x*2.2)*(.6+.4*np.sin(2*np.pi*(23+30*t/d)*t));c=1.-.92*(R.random(int(d*22)+1)<.28).repeat(SR//22+1)[:len(t)];x=x*filt(c,60);a=(filt(ru(1.1),[350,1500],'band')*T(1.1)**2*np.minimum((1.1-T(1.1))/.02,1))*1.1
    return mix((0,a),(1.05,x*.8),(1.05,filt(x,[900,2600],'band')*1.2),(2.55,pio(.5,150,.6)[::-1]*.5))
grava('coruja_voz',rev(voz(),NAVE,.8),.85,1.3)
d=4;t=T(d);c=(R.random(int(d*16)+1)<.3).repeat(SR//16+1)[:len(t)].astype(float);x=filt(sweep(60,60,d,'saw'),[100,1400],'band')*.5+filt(ru(d),[900,7000],'band')*(.16+.5*filt(c,80))+np.sin(2*np.pi*1040*t)*.035*(1-c);grava('sem_sinal',loop(x,.3),.5)
# ---- telefone do escritório: campainha de dois sinos e o gancho
def sino(d):t=T(d);b=(np.sin(2*np.pi*20*t)>0);m=filt(np.diff(b.astype(float),prepend=0),[300,6000],'band');return sum(v*(np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.71*t))*(.55+.45*(b if i%2 else ~b)) for i,(f,v) in enumerate(((1180,1),(1470,.9),(2230,.35),(2790,.3))))*np.minimum(t/.01,1)+m*2
def toca(d):r=T(.7);return np.concatenate([sino(d),sum(v*np.sin(2*np.pi*f*r)*np.exp(-9*r) for f,v in((1180,.9),(1470,.8)))])
def gancho():return mix((0,filt(ru(.05),[500,3500],'band')*env(.05,.0005,6)),(.05,sweep(210,120,.12)*env(.12,.002,6)*.5),(.13,filt(ru(.04),[900,4500],'band')*env(.04,.0005,6)*.7))
grava('telefone',mix((0,rev(toca(1.),SALA,.35)),(2.6,rev(toca(1.),SALA,.35)),(4.5,gancho()*2)),.75);grava('telefone_gancho',rev(gancho(),SALA,.25),.7)
# ---- as cartas do fim: valsa original em dó maior para o agradecimento e, no desligamento, poucas notas em lá menor com a corda acabando
def valsa(mel,bai,p,des,lento):
    tt=lambda b:b*p*(1+lento*b/(3*len(bai)))
    L=[(tt(b),caixa(n,2.6,R.normal(0,des))*.5) for b,n in mel]
    for i,(n,q) in enumerate(bai):L+=[(tt(i*3+j),caixa(n+k,2.2,R.normal(0,des))*.18) for j,k in enumerate((0,12+q,19))]
    return mix(*L)
grava('carta',rev(valsa([(0,76),(1,79),(2,84),(3,83),(5,79),(6,81),(7,77),(8,81),(9,79),(12,76),(13,79),(14,84),(15,86),(17,83),(18,84),(19,81),(20,77),(21,79),(22,76),(23,74),(24,72),(24.12,76),(24.24,79),(24.36,84)],
    [(48,4),(43,4),(41,4),(48,4),(48,4),(43,4),(41,4),(43,4),(48,4)],.42,.002,.12),NAVE,.6),.75)
grava('desligamento',rev(valsa([(0,76),(2,72),(3,69),(6,74),(8,71),(9,68),(12,72),(14,69),(15,64),(18,68),(21,69)],
    [(45,3),(45,3),(40,4),(40,4),(45,3),(41,4),(40,4),(45,3)],.66,.008,.45),NAVE,1.),.7)
grava('pagina',mix((0,filt(ru(.34),[900,7000],'band')*np.sin(np.pi*T(.34)/.34)**1.6*(.55+.45*R.random(int(SR*.34)))),(.27,filt(ru(.09),[250,2200],'band')*env(.09,.004,6)*.8)),.5)
# ---- cantiga da coruja: canção de ninar original em ré maior, numa caixinha com a corda no fim. Toca na câmera da oficina
CANT=[(0,78),(2,76),(3,74),(5,69),(6,71),(7,74),(8,71),(9,69),(12,67),(13,71),(14,69),(15,66),(17,69),(18,64),(19,66),(20,67),(21,69),(24,78),(26,76),(27,74),(29,81),(30,79),(31,78),(32,76),(33,74),(35,71),(36,67),(37,69),(38,71),(39,70),(40,69),(41,66),(42,64),(44,61),(45,62)]
ACO=[(50,16),(50,16),(43,16),(50,16),(43,16),(50,16),(52,15),(45,16),(50,16),(47,15),(43,16),(43,16),(43,16),(43,15),(45,16),(50,16)] # baixo e terça de cada compasso
def cantiga(p=.56):
    L=[(b*p+R.uniform(0,.03),caixa(n,2.4,R.normal(0,.004))*.5) for b,n in CANT]
    for i,(n,q) in enumerate(ACO):L+=[((i*3+j)*p+R.uniform(0,.02),caixa(n+k,2,R.normal(0,.004))*.17) for j,k in enumerate((0,7,q))]
    L+=[((c*3+b)*p,pio(d,f,.96)*.13) for c in(3,7,15) for b,d,f in((1,.4,294),(1.8,.8,277))] # ela cantarola "u-uh" no fim das frases
    x=mix(*L);m=len(x);w=1+.005*np.sin(2*np.pi*np.arange(m)*5/(48*p*SR));ix=np.clip(np.cumsum(w),0,m-1) # a corda oscila
    x=np.stack([np.interp(ix,np.arange(m),x[:,i]) for i in(0,1)],1)
    x=rev(filt(x.T,[180,3400],'band').T,SALA,.6);n=int(48*p*SR);y=x[:n].copy();r=x[n:];y[:len(r)]+=r;return y # o fim ressoa por cima do começo: a volta não tem emenda
grava('cantiga_coruja',cantiga(),.7)
# ---- a tremedeira de quem está perto da porta: servo travado, estalos e um pedaço de voz picotado, em trancos irregulares
def tremor(d=1.5):
    L=[];t=0
    while t<d-.12:
        k=R.uniform(.03,.11);L+=[(t,servo(R.uniform(180,420),R.uniform(90,620),k+.03)*R.uniform(.6,1.1)),(t,filt(ru(.05),[900,6500],'band')*env(.05,.0005,7)*R.uniform(.4,1)),(t,np.sin(2*np.pi*R.uniform(240,520)*T(.09))*env(.09,.0006,7)*.35)]
        if R.random()<.45:L.append((t,filt(sweep(R.uniform(150,210),R.uniform(120,260),k+.05,'saw'),[400,1800],'band')*.8))
        t+=k+R.choice([.015,.03,.13],p=[.5,.3,.2])
    return mix(*L)
grava('tremor',rev(tremor(),TUBO,.35),.8,1.6)
# ---- os gritos, definidos lá em cima
def berra(x): # o volume já está no teto: o que assusta mais é encher a faixa que o ouvido sente melhor. O começo quieto de alguns continua quieto
    m=x.mean(1);w=int(SR*.03);v=np.sqrt(np.convolve(m**2,np.ones(w)/w,'same'));cheio=np.clip(v/np.percentile(v,80)*2.2-.35,.22,1);cheio=np.convolve(cheio,np.ones(400)/400,'same')
    x=filt(x.T,110,'high').T;x=x+1.5*filt(x.T,[1700,5200],'band').T;return np.tanh(x/np.sqrt((x**2).mean())*2.6)*cheio[:,None]
for n,f in dict(lily=s_lily,lily2=s_lily2,lola=s_lola,kiki=s_kiki,cao=s_cao,ed=s_ed,coruja=s_coruja).items():
    if SO is None or 'susto_'+n in SO:x=f();grava('susto_'+n,berra(rev(x if x.ndim>1 else larg(x),SALA,.10)),.99,0,6)
# ---- a Kiki parada na porta: o pescoço procurando
grava('pescoco',rev(mix((0,catraca(1.7,15)),(2.1,catraca(.8,6)*.7),(1.5,filt(ru(1.5),[220,1000],'band')*np.sin(np.pi*T(1.5)/1.5)**2*.5)),SALA,.8),.6)
# ---- acendeu a luz e tinha alguém: um golpe seco e um acorde torto que some
def flagra():
    d=2.4;t=T(d);x=sum(np.sin(2*np.pi*f*t*(1-.012*t)+2.2*np.sin(2*np.pi*f*1.41*t)*np.exp(-3*t))*v for f,v in((233,.8),(247,.8),(349,.6),(370,.6),(988,.25),(1047,.25)))*np.minimum(t/.004,1)*np.exp(-2.1*t)
    return mix((0,x*.5),(0,sweep(74,30,.9)*env(.9,.002,4)*1.6),(0,filt(ru(.25),[900,6000],'band')*env(.25,.001,7)*.8))
grava('flagra',rev(flagra(),SALA,.7),.9,1.2)
# ---- barulhos de fundo: longe, abafados, sem ser pista de nada
def longe(x,corte,w=1.5,ir=NAVE):return filt(rev(x,ir,w).T,corte).T
def f_passos_teto(): # alguém anda no andar de cima, para, e dá mais dois
    tab=lambda v:sum(np.sin(2*np.pi*f*R.uniform(.96,1.04)*T(.3))*a for f,a in((163,.8),(247,.7),(391,.45),(560,.25)))*env(.3,.002,8)*v
    P=lambda t,v:(t,mix((0,sweep(74,34,.35)*env(.35,.004,5)*v*.5),(0,tab(v)*.8),(0,filt(ru(.2),[150,800],'band')*env(.2,.003,6)*v*1.6),(.09,filt(ru(.25),[180,700],'band')*env(.25,.03,5)*.25*v)))
    return longe(mix(*[P(i*.78+R.uniform(-.05,.05),.7+.3*np.sin(i*.7)) for i in range(6)],P(6.3,.9),P(7.2,.7)),900,.45)
def f_passos_salao(): # passo pesado de um lado, e o outro pé arrasta
    L=[]
    for i in range(4):L+=[(i*1.35,passo(.6)),(i*1.35,filt(ru(.16),[220,1300],'band')*env(.16,.001,6)*1.5),(i*1.35,np.sin(2*np.pi*286*T(.3))*env(.3,.001,7)*.3),(i*1.35+.55,filt(ru(.5),[300,1400],'band')*np.sin(np.pi*T(.5)/.5)**1.4*.7),(i*1.35+1.0,servo(150,110,.22)*.12)]
    return longe(mix(*L),1900,.7)
def f_cano(): # batidas num cano, que ressoa e geme
    b=lambda v:sum(np.sin(2*np.pi*f*T(1.6))*np.exp(-k*T(1.6))*a for f,k,a in((173,5,1),(412,6,.7),(689,8,.5),(1130,11,.25)))*np.minimum(T(1.6)/.002,1)*v
    return longe(mix((0,b(1)),(.31,b(.6)),(.95,b(.8)),(2.2,sweep(96,71,2.6,c=1.6)*np.sin(np.pi*T(2.6)/2.6)**2*.35)),1500)
def f_rangido(): # madeira velha cedendo devagar
    d=2.4;t=T(d);p=np.cumsum(np.interp(t/d,[0,.3,.6,1],[24,52,36,17])*(1+.25*filt(ru(d),6)/.03*.2))/SR;g=np.maximum(0,np.diff(np.floor(p),prepend=0))*R.uniform(.5,1,len(t))
    return longe(sum(filt(g,[f*.93,f*1.07],'band')*a for f,a in((410,1),(760,.8),(1290,.6)))*np.sin(np.pi*t/d)**.5,1900,1.1)
def f_queda(): # algo de metal cai lá longe, quica e roda no chão
    q=lambda v,s:(sum(np.sin(2*np.pi*f*s*T(.7))*np.exp(-k*T(.7))*a for f,k,a in((620,9,.5),(1370,12,.4),(2210,16,.3)))+filt(ru(.7),2500)*env(.7,.001,22))*np.minimum(T(.7)/.001,1)*v
    L=[];t=0;dt=.42
    for i in range(12):L.append((t,q(.8**i,1+R.uniform(-.04,.04))));t+=dt;dt*=.74
    return longe(mix(*L),2100,1.3)
def f_porta(): # uma porta pesada range e bate em outra sala
    d=1.5;r=filt(sweep(210,330,d,'saw')*(.5+.5*np.sign(np.sin(2*np.pi*np.cumsum(np.linspace(19,42,int(SR*d)))/SR))),[300,1400],'band')*np.sin(np.pi*T(d)/d)*.14
    return longe(mix((0,r),(1.55,sweep(95,34,.6)*env(.6,.002,5)*.8),(1.55,filt(ru(.3),[180,1500],'band')*env(.3,.001,7)*2),(1.72,filt(ru(.12),900)*env(.12,.001,6)*.4)),1300,.9)
def f_brinquedo(): # brinquedo de corda esquecido: seis notas da canção, a corda acabando
    L=[];t=0
    for i,n in enumerate((76,72,69,71,72,69)):L.append((t,caixa(n,1.8,-.012*i)*(1-.1*i)));t+=.42*1.22**i
    return longe(mix(*L),2300,1.6)
def f_louca(): # panelas mexidas na cozinha
    c=lambda s,v:sum(np.sin(2*np.pi*f*s*T(.8))*np.exp(-k*T(.8))*a for f,k,a in((840,8,.5),(1910,10,.4),(3120,14,.25)))*np.minimum(T(.8)/.001,1)*v
    return longe(mix(*[(t,c(R.uniform(.8,1.3),v)) for t,v in((0,.7),(.13,.4),(.9,.8),(1.02,.5),(1.1,.35),(2.3,.6))]),2600,1.2)
def f_vento(): # o ar passa pelo prédio e quase vira uma voz
    d=6.5;t=T(d);h=np.sin(np.pi*t/d)**1.6;x=np.zeros(len(t))
    for f0,a in((290,1),(520,.6),(905,.35)):
        w=f0*(1+.13*np.sin(2*np.pi*.21*t+f0));p=2*np.pi*np.cumsum(w)/SR;m=filt(ru(d),14);x+=a*(m*np.sin(p)+filt(ru(d),14)*np.cos(p))/m.std()
    return longe((x*.3+filt(ru(d),[120,600],'band')*.5)*h,1500,.9)
for n,f in dict(passos_teto=f_passos_teto,passos_salao=f_passos_salao,cano=f_cano,rangido=f_rangido,queda=f_queda,porta=f_porta,brinquedo=f_brinquedo,louca=f_louca,vento=f_vento).items():
    if SO is None or 'fundo_'+n in SO:
        x=f();a=np.abs(x).max(1);x=x[:np.nonzero(a>a.max()*.004)[0][-1]];k=int(SR*.3);x[-k:]*=np.linspace(1,0,k)[:,None];grava('fundo_'+n,x,.8)
# ---- sala de trás, isca e passos sem pista. Cada som tem a sua semente: fazer um só ou todos dá o mesmo resultado
def corta(x,d,some=.3):x=st(x)[:int(SR*d)].copy();k=int(SR*some);x[-k:]*=(np.linspace(1,0,k)**1.5)[:,None];return x
def meio(x):return np.repeat(st(x).mean(1)[:,None],2,1)
def n_passos(): # alguém pesado anda em algum lugar do prédio: nem perto nem longe, sem crescer nem sumir
    t=0;L=[]
    for i in range(4):L+=[(t,passo(R.uniform(.9,1.05))),(t,sweep(64,31,.34)*env(.34,.004,5)*.7),(t,filt(ru(.14),[260,1300],'band')*env(.14,.002,6)*.7),(t+.03,servo(120,95,.2)*.10)];t+=.5+R.uniform(-.03,.03)
    x=mix(*L);return meio(corta(filt((rev(x,SALA,.5)[:int(SR*3)]+rev(x,NAVE,1.1)[:int(SR*3)]).T,1700).T,2.55,.5))
def chuvisco(d,v=1.):return filt((R.random(int(SR*d))>.9993)*R.uniform(8,30,int(SR*d)),[500,4200],'band')*v # estalos soltos de contato ruim
def estala(v=1.):return mix((0,filt(ru(.04),[300,3800],'band')*env(.04,.0005,6)*v),(.004,sweep(170,70,.09)*env(.09,.001,5)*v*.8))[:,0]
def corneta(x,g):x=filt(x,[380,3100],'band',3);x=x/np.abs(x).max()*g;x=np.where(x>0,np.tanh(x),np.tanh(x*.7)/.7*.8);return filt(x,[340,3300],'band',3) # alto-falante barato: um lado do cone estoura antes
def n_isca(): # o alto-falante velho liga estalando e toca o começo da cantiga da coruja, um tico devagar, até alguém desligar
    p=.5;m=st(mix(*[(b*p,caixa(n,2.4,R.normal(0,.005))*.5) for b,n in CANT if b<9],*[((i*3+j)*p,caixa(n+k,2,R.normal(0,.005))*.16) for i,(n,q) in enumerate(ACO[:3]) for j,k in enumerate((0,7,q))])).mean(1)
    d=4.;t=T(d);v=np.interp(t,[0,.2],[.68,.92])*(1+.010*np.sin(2*np.pi*.9*t)+.004*np.sin(2*np.pi*6.3*t));m=np.interp(np.cumsum(v),np.arange(len(m)),m) # a rotação pega embalo e oscila
    m=m/np.abs(m).max()+filt(ru(d),[400,4000],'band')*.035+chuvisco(d,.10)+.05*sum(np.sin(2*np.pi*60*k*t)/k for k in(6,8,10));m[-220:]*=np.linspace(1,0,220)
    x=mix((0,estala(1.25)),(.09,filt(ru(.36),[600,3800],'band')*env(.36,.004,4)*.55+chuvisco(.36,.9)),(.42,corneta(m,2.6)*.95),(4.42,estala(1.25)),(4.53,estala(.7)))
    return corta(rev(x,NAVE,.45),5.2,.5)
def n_isca_falha(): # liga, apita, chia aos pedaços e morre
    d=.62;t=T(d);p=2*np.pi*np.cumsum(np.interp(t/d,[0,.15,.7,1],[980,1240,1290,1180])*(1+.006*np.sin(2*np.pi*11*t)))/SR;a=np.interp(t/d,[0,.55,.93,1],[.02,1,.9,0]);ap=corneta(np.sin(p)*a+filt(ru(d),[500,3000],'band')*.12+np.sin(p*.5)*.25*a,1.6)*.5
    d=.72;c=(R.random(int(d*34)+1)<.6).repeat(SR//34+1)[:int(SR*d)].astype(float);e=(filt(ru(d),[500,3900],'band')*.7*filt(c,300)+chuvisco(d,.5))*np.linspace(1,.15,int(SR*d))**1.4
    return corta(rev(mix((0,estala()*.9),(.08,ap),(.68,estala()*.7),(.69,e*.8),(.95,sweep(210,38,.42)*env(.42,.01,3)*.35),(1.36,estala()*.3)),SALA,.35),1.6,.2)
def arranha(d,f0,f1): # a garra agarra e solta no vidro, e a vidraça geme numa nota que escorrega
    n=int(SR*d);N=int(n*1.3);D=N/SR;g=np.zeros(N);q=0.
    while q<D-.01:g[int(q*SR)]=R.uniform(.4,1);q+=1/(np.interp(q/D,[0,.4,1],[f0,(f0+f1)*.6,f1])*R.uniform(.82,1.2))
    t=T(d);w=np.interp(t/d,[0,.45,.75,1],[.86,1.2,1.1,1.24])*(1+.025*np.sin(2*np.pi*2.7*t));o=np.zeros(N)
    for f,k,v in((690,30,.7),(1230,38,1),(1910,50,.8),(2870,80,.4)):
        r=T(.12);o+=v*fftconvolve(g,np.sin(2*np.pi*f*r)*np.exp(-k*r))[:N]
    o=np.interp(np.cumsum(w),np.arange(N),o);return (o/np.abs(o).max()+filt(ru(d),[900,3400],'band')*.10*(.4+filt(np.abs(ru(d)),12)))*np.sin(np.pi*t/d)**.6
def toc(v=1.):s=R.uniform(.95,1.05);return (sum(np.sin(2*np.pi*f*s*T(.22))*np.exp(-k*T(.22))*a for f,k,a in((330,34,.8),(870,42,.6),(1560,55,.5),(2740,80,.3)))+filt(ru(.22),[700,4000],'band')*env(.22,.0004,40)*.8)*np.minimum(T(.22)/.0006,1)*v
def n_vidro_unha(): # as garras escorrem no vidro atrás de você: tamborila, risca devagar, para e risca de novo
    x=mix(*[(q,toc(v)) for q,v in((0,.5),(.11,.6),(.21,.45),(.33,.8))],(.55,arranha(1.15,46,95)*.62),(1.78,toc(.7)),(1.9,toc(.45)),(2.05,arranha(.85,70,38)*.5),(2.82,toc(.55)))
    return corta(filt(rev(x,SALA,.6).T,2300).T,3.25,.35)
def caco(f,k,v):d=.35;t=T(d);return sum(np.sin(2*np.pi*min(f*m,17000)*t)*np.exp(-k*(1+i*.5)*t)*a for i,(m,a) in enumerate(((1,1),(1.58,.6),(2.31,.35))))*np.minimum(t/.0004,1)*v
def golpe(v=1.):return mix((0,sweep(98,29,.55)*env(.55,.0015,5)*1.5*v),(0,filt(ru(.2),1500)*env(.2,.0008,8)*1.1*v),*[(0,np.sin(2*np.pi*f*T(.7))*env(.7,.001,k)*a*v) for f,k,a in((187,6,.34),(342,8,.26),(611,10,.18),(1090,14,.10))])
def n_vidro_trinca(): # um golpe só no vidro grosso; ele segura, e a rachadura corre em estalos, cada vez mais espaçados
    L=[(0,golpe())];q=.05
    while q<1.45:v=R.uniform(.3,1)*(1-q/2.1);L.append((q,mix((0,filt(ru(.03),[1800,9000],'band')*env(.03,.0003,7)*v*1.1),(0,caco(R.uniform(2300,5200),R.uniform(40,90),v*.16))),R.uniform(-.5,.5)));q+=R.uniform(.008,.03)*(1+(q*2.3)**2)
    L+=[(.62,mix((0,filt(ru(.05),[900,7000],'band')*env(.05,.0004,6)*1.3),(0,golpe(.18))),.2)]
    return corta(rev(mix(*[(t,st(x.mean(1)/1.2 if x.ndim>1 else x,p[0] if p else 0)) for t,x,*p in L]),SALA,.55),1.9,.3)
def n_vidro_quebra(): # a vidraça estoura e os cacos chovem no piso
    d=.7;L=[(0,st(golpe(.8)))]+[(0,larg(filt(ru(d),[1700,11000],'band')*env(d,.0008,6)*1.0,5)),(.03,larg(filt(ru(d),[600,3500],'band')*env(d,.004,8)*.6,9))]
    for i in range(150): # primeiro o estouro, depois a chuva no chão, que rareia
        q=R.exponential(.05) if i<30 else .25+1.35*R.beta(1.5,2.4);v=R.uniform(.15,1)**1.5*(.45 if i<30 else .9)*np.exp(-.8*q);L.append((q,st(caco(R.uniform(2100,6800),R.uniform(16,50),v*.6)+np.pad(filt(ru(.02),[2500,10000],'band')*env(.02,.0003,7)*v,(0,int(SR*.35)-int(SR*.02))),R.uniform(-.8,.8))))
    return corta(rev(mix(*L),SALA,.4),2.15,.35)
def n_virar(): # o corpo vira na cadeira: pano, ar e uma mola que range
    d=.44;t=T(d);e=np.sin(np.pi*(t/d)**.75)**1.7;pano=filt(ru(d),[260,1500],'band')*e+filt(ru(d),[1500,5200],'band')*e**2*.35*(.6+.4*filt(np.abs(ru(d)),40))
    g=np.maximum(0,np.diff(np.floor(np.cumsum(np.interp(t/d,[0,.5,1],[45,88,52]))/SR),prepend=0))*R.uniform(.6,1,len(t));r=sum(filt(g,[f*.93,f*1.07],'band')*a for f,a in((520,1),(930,.8),(1480,.5)));r=r/np.abs(r).max()*np.sin(np.pi*t/d)**.8
    return corta(rev(mix((0,pano),(.02,r[:len(r)-int(SR*.02)]*.30)),SALA,.12),.5,.08)
def n_abafado(): # dentro do visor: ar parado, um ronco grave e alguém respirando com esforço. Os tons fecham a conta em 6 s; só o chiado leva emenda cruzada
    d=6;t=T(d);h=T(d+1)%d;hz=lambda f:round(f*d)/d
    ronco=sum(v*np.sin(2*np.pi*hz(f)*t+1.5*np.sin(2*np.pi*(1+i%2)*t/d+i))*(.8+.2*np.sin(2*np.pi*t/d*(1+i%3)+i*2)) for i,(f,v) in enumerate(((44,.9),(58.5,.7),(88,.4),(131,.22),(176,.10))))
    sopra=lambda a,b,f,p:filt(ru(d+1),f,'band')*np.where((h>a)&(h<b),np.sin(np.pi*np.clip((h-a)/(b-a),0,1)**p)**1.6,0)
    ar=0
    for q,v in((.25,1.),(3.2,.85)):ar=ar+sopra(q,q+1.05,[420,1300],1.3)*.55*v+sopra(q+1.2,q+2.65,[200,720],.7)*1.0*v*(1+.35*np.sign(np.sin(2*np.pi*23*T(d+1)+2*np.sin(2*np.pi*3*T(d+1))))*(h>q+1.5))
    fundo=np.stack([filt(ru(d+1),[70,330],'band') for _ in(0,1)],1)*.30
    y=loop(fundo+st(filt(ar,1100))/1.2*1.9,1.);return y+st(ronco)*.22
def n_panelas(): # na cozinha lá longe alguma coisa revira as panelas: empurra, derruba uma tampa, que gira até parar
    def c(s,v):return (sum(np.sin(2*np.pi*f*s*T(.7))*np.exp(-k*T(.7))*a for f,k,a in((610,14,.5),(1130,16,.5),(1870,20,.4),(2960,26,.25)))+filt(ru(.7),[600,4000],'band')*env(.7,.0006,30)*.6)*np.minimum(T(.7)/.0008,1)*v
    L=[(q+R.uniform(0,.03),c(R.uniform(.7,1.4),v)) for q,v in((0,.55),(.09,.35),(.31,.7),(.38,.5),(.52,.3),(.95,1.),(1.03,.6),(1.12,.7),(1.27,.35))]
    L+=[(q,filt(ru(z),[700,2600],'band')*np.sin(np.pi*T(z)/z)*(.5+.5*filt(np.abs(ru(z)),30))*.35) for q,z in((.12,.3),(.6,.33))]
    q=1.45;dt=.17
    while dt>.022:L.append((q,c(1.22+R.uniform(-.02,.02),.30+dt*1.6)));q+=dt;dt*=.88
    L.append((q+.12,c(.8,.6)));return corta(longe(mix(*L),2300,.4),3.4,.5)
def n_disjuntor_cai(): # a chave desarma: um estalo de mola, o zumbido da sala morre e a fiação esfria
    return rev(mix((0,estala(1.6)),(.01,golpe(.35)),(.02,(sweep(120,34,1.1,'saw')*.35+sweep(240,60,1.1)*.2)*env(1.1,.002,3)),(.25,chuvisco(.9,.5)*env(.9,.01,3))),SALA,.6)
def n_disjuntor_volta(): # a alavanca sobe, trava, e o zumbido da luz volta com um pisco
    z=np.sign(np.sin(2*np.pi*120*T(.9)))*.12+np.sin(2*np.pi*240*T(.9))*.1
    return rev(mix((0,filt(ru(.12),[400,2600],'band')*env(.12,.02,4)*.5),(.13,estala(1.8)),(.14,golpe(.3)),(.2,z*np.minimum(T(.9)/.2,1)*np.where((T(.9)*14)%1>.35,1,.2)*env(.9,.05,2.5))),SALA,.5)
def n_nariz(): # buzina de borracha: aperta e solta, duas vezes
    def fom(d,f):
        t=T(d);fr=f*np.interp(t/d,[0,.08,.7,1],[.86,1,.97,.80]);p=np.cumsum(fr)/SR;x=(2*(p%1)-1)+.6*np.sign(np.sin(2*np.pi*p*2));x=filt(x,[420,1500],'band')*1.4+filt(x,[220,700],'band')*.7
        return x*np.minimum(t/.012,1)*np.minimum((d-t)/.05,1)+filt(ru(d),[900,4000],'band')*.05
    return mix((0,fom(.19,415)),(.25,fom(.30,370)))
def n_brinquedo():return rev(caixa(74,1.6)*.6+np.pad(filt(ru(.02),[1500,5000],'band')*.12,(0,int(SR*1.6)-int(SR*.02))),SALA,.3) # uma nota só: o jogo muda o tom
def n_ninar(): # o resto da cantiga, com a corda acabando
    tt=lambda b:(b-5)*.5*(1+.045*(b-5));return rev(mix(*[(tt(b),caixa(n,2.6,R.normal(0,.005+.0008*b))*.5) for b,n in CANT if 5<=b<=21],*[(tt(i*3),caixa(n,2.4)*.16) for i,(n,q) in enumerate(ACO[:7]) if i*3>=6]),SALA,.8)
for i,(n,f,pico,sat) in enumerate((('passos',n_passos,.89,0),('isca',n_isca,.8,0),('isca_falha',n_isca_falha,.7,0),('vidro_unha',n_vidro_unha,.7,0),('vidro_trinca',n_vidro_trinca,.88,1.2),('vidro_quebra',n_vidro_quebra,.62,1.1),('virar',n_virar,.35,0),('abafado',n_abafado,.5,0),('panelas',n_panelas,.65,0),('disjuntor_cai',n_disjuntor_cai,.85,0),('disjuntor_volta',n_disjuntor_volta,.75,0),('nariz',n_nariz,.6,1.6),('brinquedo',n_brinquedo,.5,0),('ninar',n_ninar,.5,0))):
    if SO is None or n in SO:R=np.random.default_rng(1991+i);grava(n,f(),pico,sat)
