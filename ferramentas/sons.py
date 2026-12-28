"""Sintetiza todos os sons do jogo (nada baixado, nada com direito autoral de terceiros). Saída: jogo/sons/*.ogg
uso: python sons.py [nome,nome]   (sem nome, refaz todos)"""
import numpy as np,subprocess,os,sys
SO=sys.argv[1].split(",") if len(sys.argv)>1 else None
from scipy.signal import butter,sosfilt,fftconvolve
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
grava('passos_longe',filt(anda(5,.52,.8,NAVE,1.6).T,900).T,.6);grava('passos_perto',anda(4,.46,1,SALA,.7),.9)
def arr(d):x=filt(ru(d),[R.uniform(800,1500),R.uniform(2400,4200)],'band',3);m=np.sin(np.pi*T(d)/d)**1.5*(.6+.4*np.sin(2*np.pi*R.uniform(18,34)*T(d)));return x*m
grava('duto',rev(mix(*[(i*.42+R.uniform(0,.08),arr(.42)*R.uniform(.6,1)) for i in range(6)],*[(i*.42+.3,sweep(150,62,.24)*env(.24,.002,5)*.9) for i in range(6)]),TUBO,1.),.85)
grava('corrida',rev(mix(*[(sum([.2]*i),passo(.35+i*.045)) for i in range(20)]),SALA,.6),.98,1.3)
grava('batida',rev(mix(*[(i*.27,mix((0,sweep(88,28,.5)*env(.5,.001,5)*1.5),(0,filt(ru(.25),1700)*env(.25,.001,7)),(0,np.sin(2*np.pi*286*T(.6))*env(.6,.001,6)*.2),(0,np.sin(2*np.pi*431*T(.6))*env(.6,.001,7)*.14))) for i in range(3)]),SALA,.8),.98,1.4)
# respiração / servo na porta
def servo(f0,f1,d):return filt(sweep(f0,f1,d,'saw'),[300,2600],'band')*np.sin(np.pi*T(d)/d)**.6
grava('presenca',rev(mix((0,servo(130,210,.7)*.35),(.8,servo(210,150,.5)*.3),(.2,filt(ru(1.6),[250,1300],'band')*np.sin(np.pi*T(1.6)/1.6)**2*.7),(2.0,filt(ru(1.4),[200,900],'band')*np.sin(np.pi*T(1.4)/1.4)**2*.6)),SALA,.8),.5)
# ---- sustos: gritos metálicos em camadas
def grito(base,d=1.35,sem=0):
    t=T(d);r=np.random.default_rng(sem);o=np.zeros(len(t));cur=np.interp(t/d,[0,.1,.25,.7,1],[.55,1.25,1.35,1.1,.6])
    for m,v in((1,1),(1.503,.8),(2.02,.7),(2.97,.55),(4.13,.4),(5.4,.25)):
        f=base*m*cur*(1+.05*np.sin(2*np.pi*r.uniform(27,48)*t+r.random()*6)+.02*filt(r.standard_normal(len(t)),60)*9);p=np.cumsum(f)/SR;o+=v*(2*(p%1)-1)
    n=r.standard_normal(len(t));o=o*.35+filt(n,[1400,5200],'band')*1.3+filt(n,[300,900],'band')*.8;o*=np.interp(t/d,[0,.015,.75,1],[0,1,.9,0])*(.75+.25*np.sign(np.sin(2*np.pi*r.uniform(38,55)*t)))
    b=sweep(120,26,d*.8)*env(d*.8,.001,3)*2.2;o=np.tanh(o*2.4);w=np.stack([o,np.roll(o,int(SR*.011))],1);return mix((0,w),(0,b),(0,filt(ru(.12),4000)*env(.12,.0005,5)*1.6))
for i,(n,b) in enumerate(dict(lily=470,lola=560,cao=300,kiki=390,ed=215).items()):grava('susto_'+n,rev(grito(b,1.4,i+3),SALA,.22),.99,1.6,6)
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
g=grito(690,1.4,21);u=sweep(1500,2700,1.2,'saw')*np.sin(np.pi*T(1.2)/1.2)**.4*(.6+.4*np.sin(2*np.pi*31*T(1.2)));grava('susto_coruja',rev(mix((0,g),(.03,filt(u,[1200,6500],'band')*.7)),SALA,.22),.99,1.6,6)
# ---- telefone do escritório: campainha de dois sinos e o gancho
def sino(d):t=T(d);b=(np.sin(2*np.pi*20*t)>0);m=filt(np.diff(b.astype(float),prepend=0),[300,6000],'band');return sum(v*(np.sin(2*np.pi*f*t)+.4*np.sin(2*np.pi*f*2.71*t))*(.55+.45*(b if i%2 else ~b)) for i,(f,v) in enumerate(((1180,1),(1470,.9),(2230,.35),(2790,.3))))*np.minimum(t/.01,1)+m*2
def toca(d):r=T(.7);return np.concatenate([sino(d),sum(v*np.sin(2*np.pi*f*r)*np.exp(-9*r) for f,v in((1180,.9),(1470,.8)))])
def gancho():return mix((0,filt(ru(.05),[500,3500],'band')*env(.05,.0005,6)),(.05,sweep(210,120,.12)*env(.12,.002,6)*.5),(.13,filt(ru(.04),[900,4500],'band')*env(.04,.0005,6)*.7))
grava('telefone',mix((0,rev(toca(1.),SALA,.35)),(2.6,rev(toca(1.),SALA,.35)),(4.5,gancho()*2)),.75);grava('telefone_gancho',rev(gancho(),SALA,.25),.7)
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
