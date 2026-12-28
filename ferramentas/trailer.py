"""Monta o trailer: tomadas do jogo, cartelas, legendas e som.
1. grave cada tomada com testes/trailer.tscn (veja o começo de jogo/testes/trailer.gd) em saida/trailer/c_<tomada>.avi,
   com a saída do Godot em c_<tomada>.log. As câmeras vão a 15 quadros por segundo (--fixed-fps 15), o escritório e o susto a 30.
2. python trailer.py video 0 1   (ou 0 4, 1 4, 2 4, 3 4 em paralelo)
3. python trailer.py som         depois junte v*.mp4 e som.wav com o ffmpeg
Prévia: python trailer.py quadros 20,30.5   Roteiro com os tempos: python trailer.py lista
Precisa de: pip install numpy scipy opencv-python pillow soundfile, e ffmpeg"""
import os,sys,re,subprocess,numpy as np,cv2,soundfile as sf
from PIL import Image,ImageDraw,ImageFont
from scipy.signal import butter,sosfilt,resample_poly
AQUI=os.path.dirname(os.path.abspath(__file__));ARTE=os.path.join(AQUI,'..','arte','trailer','');JOGO=os.path.join(AQUI,'..','jogo','');T_=os.path.join(AQUI,'saida','trailer','')
W,H,FPS,SR=1920,1080,30,48000
FT=JOGO+'ui/fontes/';cache={}
def fonte(n,t):return cache.setdefault((n,t),ImageFont.truetype(FT+n,t))
# tipo, nome, segundos, opções (de: começo dentro da tomada, zoom: (de,até,cx,cy), cam: letreiro, ganho)
V=[('anuncio','',5.95,{}),('barras','',1.25,{}),('carta','algumas histórias nunca são contadas...',2.6,{}),
('jogo','escritorio',6.6,dict(zoom=(1.0,1.12,.5,.45))),
('carta','alguns segredos nunca são descobertos...',2.4,{}),
('jogo','palco',2.7,dict(cam='CAM 1  Palco',h='0:47',zoom=(1.0,1.06,.45,.45))),
('jogo','palco_vazio',1.5,dict(cam='CAM 1  Palco',h='1:32')),
('jogo','salao',2.3,dict(cam='CAM 2  Salão',h='1:33',zoom=(1.25,1.4,.28,.6))),
('jogo','jogos',1.9,dict(cam='CAM 8  Sala de jogos',h='1:58',zoom=(1.25,1.38,.52,.6))),
('jogo','deposito',3.9,dict(cam='CAM 7  Depósito',h='2:14',zoom=(1.1,1.6,.5,.62))),
('jogo','deposito2',1.9,dict(cam='CAM 7  Depósito',h='2:51')),
('carta','você tem companhia.',2.0,{}),
('jogo','playground',2.0,dict(cam='CAM 9  Playground',h='3:09',zoom=(1.05,1.2,.25,.5))),
('jogo','corredor',2.0,dict(cam='CAM 3  Corredor esquerdo',h='3:26',zoom=(1.1,1.35,.36,.62))),
('jogo','coruja2',1.6,dict(cam='CAM 5  Oficina',h='3:40',zoom=(1.7,1.8,.45,.35),ganho=1.45)),
('jogo','coruja3',1.2,dict(cam='CAM 5  Oficina',h='3:52',zoom=(1.7,1.85,.45,.4),ganho=1.45)),
('jogo','coruja4',1.4,dict(cam='CAM 5  Oficina',h='4:03',zoom=(1.7,1.95,.48,.45),ganho=1.45)),
('jogo','ed_corre',2.0,dict(cam='CAM 4  Corredor direito',h='4:21',zoom=(1.2,1.25,.5,.55))),
('jogo','porta',2.85,dict(zoom=(1.45,1.7,.1,.5))),
('jogo','porta_kiki',1.45,dict(zoom=(1.45,1.65,.95,.5))),
('jogo','apagao',4.4,dict(zoom=(1.15,1.6,.3,.5))),
('preto','',.9,{}),('jogo','susto',1.0,dict(ganho=1.05)),('chuva','',.35,{}),
('titulo','',3.9,{}),('fim','',3.2,{})]
INI=np.cumsum([0]+[round(v[2]*FPS) for v in V]);TOTAL=int(INI[-1])
def onde(tipo,nome):return next(INI[i] for i,v in enumerate(V) if v[0]==tipo and nome in v[1])/FPS
# fala: arquivo, quando começa, legendas (texto, fração do tempo)
def falas():
    e,p,d,a=onde('jogo','escritorio'),onde('jogo','palco'),onde('jogo','deposito'),onde('jogo','porta')
    return [(ARTE+f'fala_0.ogg',e+.35),(ARTE+f'fala_1.ogg',p+.3),(ARTE+f'fala_2.ogg',d-2.3),(ARTE+f'fala_3.ogg',a+1.75)]
LEG=[["Alô? Boa noite!","Se está ouvindo esta mensagem,\nchegou ao seu primeiro turno."],["Os animatrônicos podem apresentar pequenas\nalterações de posicionamento durante a madrugada."],["Havia uma anotação, escrita à mão...","Não remover.","Não transportar.","Manter no local."],["Boa sorte.","E... se tudo der certo, espero que\nnunca mais precise trabalhar aqui."]]
def trechos(x,sr,n):
    """acha as n-1 maiores pausas da fala, para a legenda trocar junto"""
    q=sr//50;e=np.sqrt([(x[i:i+q]**2).mean() for i in range(0,len(x)-q,q)]);m=e<e.max()*.06;P=[];i=0
    while i<len(m):
        j=i
        while j<len(m) and m[j]:j+=1
        if j>i and i>0 and j<len(m)-1:P.append((j-i,j/50))
        i=max(j,i+1)
    return [0]+sorted(p[1] for p in sorted(P)[::-1][:n-1])
_leg=None
def legenda(t):
    global _leg
    if _leg is None:
        _leg=[]
        for (f,t0),L in zip(falas(),LEG):
            x,sr=sf.read(f);c=trechos(x,sr,len(L))+[len(x)/sr+.25]
            _leg+=[(t0+c[i],t0+c[i+1],s) for i,s in enumerate(L) if i+1<len(c)]
    return next((s for a,b,s in _leg if a<=t<b),'')
# ---------- imagem
yy,xx=np.mgrid[0:H,0:W].astype(np.float32);nx,ny=xx/W*2-1,yy/H*2-1;r2=nx*nx+ny*ny
TUBOX=((nx*(1+.055*ny*ny))*1.03+1)*W/2;TUBOY=((ny*(1+.075*nx*nx))*1.03+1)*H/2
BORDA=np.clip(1.25-r2*.55,0,1)[...,None];LINHA=(.86+.14*np.cos(yy*np.pi*2/4))[...,None]
def tubo(f,R,t,rolo=True):
    """televisão de tubo: curva, cor desalinhada, linhas, faixa clara que rola"""
    f=cv2.remap(f,TUBOX,TUBOY,cv2.INTER_LINEAR,borderValue=(0,0,0)).astype(np.float32)
    f[...,2]=np.roll(f[...,2],3,1);f[...,0]=np.roll(f[...,0],-3,1)
    g=cv2.resize(R.normal(0,9,(H//2,W//2)).astype(np.float32),(W,H))[...,None]
    y=(t*.33%1.4-.2)*H;fx=(1+.10*np.exp(-((yy-y)/90)**2))[...,None] if rolo else 1
    return (f+g)*LINHA*BORDA*fx*(1+.03*np.sin(t*47))
def rasgo(f,R,k):
    """imagem fora de sincronia, k de 0 a 1"""
    if k<=.01:return f
    f=f.copy();n=H//12;d=np.repeat(np.cumsum(R.normal(0,1,n)),12)[:H];d=(d-d.mean())/(abs(d).max()+1e-6)
    ix=(np.arange(W)[None]+(d*170*k).astype(int)[:,None])%W;f=np.take_along_axis(f,ix[...,None],1)
    f=np.roll(f,int(k*k*H*.35*R.choice([-1,1])),0)
    for _ in range(3):
        a=R.integers(0,H);h=int(R.integers(20,120));z=f[a:a+h];b=R.normal(120,70,(z.shape[0]//2+1,W//4)).astype(np.float32)
        z+=cv2.resize(b,(W,z.shape[0]),interpolation=cv2.INTER_NEAREST)[...,None]*k*np.sin(np.linspace(0,np.pi,z.shape[0]))[:,None,None]
    return f
def escreve(f,s,fn,t,xy,cor=(235,240,245),anc='mm',sombra=True):
    im=Image.fromarray(np.zeros((H,W),np.uint8));ImageDraw.Draw(im).multiline_text(xy,s,font=fonte(fn,t),fill=255,anchor=anc,align='center',spacing=10)
    m=np.asarray(im).astype(np.float32)/255
    if sombra:f=f*(1-.8*np.clip(cv2.GaussianBlur(m,(0,0),5)*2.2,0,1))[...,None]
    return f*(1-m[...,None])+m[...,None]*np.array(cor[::-1],np.float32)
_logo=None
def logo(z):
    global _logo
    if _logo is None:_logo=cv2.imread(ARTE+'logo.png')[:H,:W]
    M=cv2.getRotationMatrix2D((W/2,H*.5),0,z);return cv2.warpAffine(_logo,M,(W,H),flags=cv2.INTER_CUBIC)
def barras():
    f=np.zeros((H,W,3),np.uint8);c=[(191,191,191),(191,191,0),(0,191,191),(0,191,0),(191,0,191),(191,0,0),(0,0,191)];b=[(0,0,191),(19,19,19),(191,0,191),(19,19,19),(0,191,191),(19,19,19),(191,191,191)]
    for i in range(7):
        x=slice(i*W//7,(i+1)*W//7);f[:int(H*.67),x]=c[i][::-1];f[int(H*.67):int(H*.75),x]=b[i][::-1]
    for i,q in enumerate([(0,33,76),(255,255,255),(50,0,106),(19,19,19)]):f[int(H*.75):,i*W*5//28:(i+1)*W*5//28]=q[::-1]
    f[int(H*.75):,W*5//7:]=19;return f
_cap={}
def tomada(nome,t):
    if nome not in _cap:
        a,b=map(int,re.search(r'CORTE (\d+) (\d+)',open(T_+f'c_{nome}.log').read()).groups());c=cv2.VideoCapture(T_+f'c_{nome}.avi');_cap[nome]=[c,a+1,b,c.get(cv2.CAP_PROP_FPS),-1,None]
    k=_cap[nome];q=min(k[1]+int(t*k[3]+1e-6),k[2]-1)
    if q<k[4]:k[0].set(cv2.CAP_PROP_POS_FRAMES,0);k[4]=-1
    while k[4]<q:
        ok,f=k[0].read()
        if not ok:break
        k[5]=f;k[4]+=1
    return k[5]
def quadro(n):
    i=int(np.searchsorted(INI,n,'right')-1);tipo,nome,dur,o=V[i];u=(n-INI[i])/FPS;p=u/dur;T=n/FPS;R=np.random.default_rng(n)
    corte=max(0,1-u/.2)
    if tipo=='anuncio':
        z=1.02+.05*p;f=tubo(np.clip(logo(z)*1.5,0,255).astype(np.uint8),R,T)
        # some a promessa: no fim a cor vai embora e a imagem perde o passo
        k=np.clip((u-4.9)/1.0,0,1);c=f.mean(2,keepdims=True);f=f*(1-.6*k)+c*.6*k;f*=np.clip(u/.35,0,1)*(1-.35*k)
        return rasgo(f,R,k*.55*(R.random()<.55))
    if tipo=='barras':return rasgo(tubo(barras(),R,T)*.85,R,corte*.7+max(0,(p-.8)*4)*.8)
    if tipo=='carta':
        f=np.full((H,W,3),7,np.uint8).astype(np.float32);f=escreve(f,nome,'SpecialElite.ttf',74,(W/2,H/2),sombra=False)
        f=tubo(np.clip(f,0,255).astype(np.uint8),R,T);k=max(0,1-u/.45)+max(0,(u-dur+.25)/.25)
        a=(T*.6%1.3-.15)*H;f+=(np.exp(-((yy-a)/45)**2)*R.random((H,1),dtype=np.float32)*34)[...,None]
        return rasgo(f,R,min(1,k)+(.18 if R.random()<.07 else 0))
    if tipo=='preto':return np.zeros((H,W,3),np.float32)
    if tipo=='chuva':
        b=cv2.resize(R.integers(0,150,(H//3,W//3),dtype=np.uint8),(W,H),interpolation=cv2.INTER_NEAREST);return rasgo(np.repeat(b[...,None],3,2).astype(np.float32)*(1-.5*p),R,.8)
    if tipo=='titulo':
        s=np.clip(u/1.1,0,1);f=tubo(np.clip(logo(.93+.05*p)*1.35,0,255).astype(np.uint8),R,T);c=f.mean(2,keepdims=True)
        f=(f*.75+c*.25)*s*(.45 if R.random()<.05 else 1);return rasgo(f,R,max(0,.6-u)+(.5 if 2.2<u<2.36 else 0)+max(0,(u-dur+.2)/.2)*.7)
    if tipo=='fim':
        f=np.full((H,W,3),5,np.uint8).astype(np.float32);f=escreve(f,'Em breve.','SpecialElite.ttf',110,(W/2,H*.46),sombra=False)
        f=escreve(f,"Fangame gratuito e não oficial, inspirado em Five Nights at Freddy's.",'ShareTechMono.ttf',38,(W/2,H*.84),(185,185,190),sombra=False)
        return rasgo(tubo(np.clip(f,0,255).astype(np.uint8),R,T),R,max(0,.4-u)*1.6)*np.clip((dur-u)/.7,0,1)
    f=tomada(nome,u);a,b,cx,cy=o.get('zoom',(1,1.03,.5,.5));z=a+(b-a)*p
    w,h=W/z,H/z;x0=np.clip(cx*W-w/2,0,W-w);y0=np.clip(cy*H-h/2,0,H-h)
    f=cv2.warpAffine(f,np.float32([[z,0,-x0*z],[0,z,-y0*z]]),(W,H),flags=cv2.INTER_CUBIC).astype(np.float32)
    f=255*np.clip(f/255*o.get('ganho',1.2),0,1)**.88
    if 'cam' in o:
        f=escreve(f,o['cam'],'ShareTechMono.ttf',50,(90,78),anc='lm');f=escreve(f,o['h']+' AM','ShareTechMono.ttf',50,(W-90,78),anc='rm')
        if T%1<.6:cv2.circle(f,(108,146),13,(40,40,215),-1)
        f=escreve(f,'REC','ShareTechMono.ttf',36,(136,146),anc='lm')
    if nome!='susto':f=rasgo(f,R,corte*(.75 if 'cam' in o else .5))
    s=legenda(T)
    if s:f=escreve(f,s,'ShareTechMono.ttf',44,(W/2,H*.875))
    return f
def fecha(f):return np.clip(f,0,255).astype(np.uint8)
def video(k,m):
    ns=range(TOTAL*k//m,TOTAL*(k+1)//m)
    p=subprocess.Popen(['ffmpeg','-y','-v','error','-f','rawvideo','-pix_fmt','bgr24','-s',f'{W}x{H}','-r',str(FPS),'-i','-','-c:v','libx264','-threads','1','-preset','veryfast','-crf','17','-pix_fmt','yuv420p','-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709','-vf','scale=out_color_matrix=bt709',T_+f'v{k}.mp4'],stdin=subprocess.PIPE)
    for n in ns:p.stdin.write(fecha(quadro(n)).tobytes())
    p.stdin.close();sys.exit(p.wait())
# ---------- som
def filt(x,f,t,o=3):return sosfilt(butter(o,np.array(f)/(SR/2),t,output='sos'),x,axis=0)
def ler(f,ini=0,dur=None):
    a=['ffmpeg','-v','error','-ss',str(ini)]+(['-t',str(dur)] if dur else [])+['-i',f,'-f','f32le','-ac','2','-ar',str(SR),'-'];return np.frombuffer(subprocess.run(a,capture_output=True,check=True).stdout,np.float32).reshape(-1,2).astype(np.float64)
def telefone(x,chiado=.006):
    """ligação boa o bastante para se entender: corta grave e agudo, comprime de leve, chiado baixo"""
    x=filt(x,[260,3800],'band',2);e=np.sqrt(np.maximum(filt((x**2).mean(1,keepdims=True),6,'low',1),1e-7));x=x*(.1/np.maximum(e,.03))**.35
    x=np.tanh(x*2.2)/2.2;x=x/np.sqrt((x**2).mean())*.1;R=np.random.default_rng(3);return x+filt(R.standard_normal((len(x),1)),[300,3400],'band')*chiado
def som():
    N=int(TOTAL/FPS*SR);M=np.zeros((N+SR*4,2));R=np.random.default_rng(1);fim=TOTAL/FPS
    def poe(x,t,g=1.):
        i=int(t*SR);x=x[:len(M)-i];M[i:i+len(x)]+=x*g
    def env(x,a=.02,b=.05):
        n,m=int(a*SR),int(b*SR);x=x.copy();x[:n]*=np.linspace(0,1,n)[:,None];x[-m:]*=np.linspace(1,0,m)[:,None];return x
    S=JOGO+'sons/'
    J=onde('jogo','porta_kiki')+1.45;A=onde('jogo','apagao');X=onde('jogo','susto');P=onde('preto','')
    poe(env(ler(ORIG,0,6.02),.01,.03),0,1.0)
    t=np.arange(int(1.25*SR))/SR;poe(np.repeat((np.sin(2*np.pi*1000*t)*.13)[:,None],2,1),onde('barras',''))
    # som das próprias tomadas
    for i,(tp,nm,d,o) in enumerate(V):
        if tp!='jogo':continue
        l=open(T_+f'c_{nm}.log').read();a=int(re.search(r'CORTE (\d+)',l)[1])+1;c=cv2.VideoCapture(T_+f'c_{nm}.avi').get(cv2.CAP_PROP_FPS)
        g={'susto':.4,'apagao':.9}.get(nm,.8);poe(env(ler(T_+f'c_{nm}.avi',a/c,d),.01,.02 if nm=='susto' else .06),INI[i]/FPS,g)
    # cama grave, que cresce até o apagão e cala
    c0=onde('carta','algumas');L=A+.6-c0;t=np.arange(int(L*SR))/SR;cr=(t/L)
    cama=sum(np.sin(2*np.pi*f*t+3*np.sin(2*np.pi*v*t))*g for f,v,g in((41,.07,.5),(61.5,.05,.3),(82.7,.09,.2),(123,.11,.10)))
    cama=np.stack([cama,np.roll(cama,int(.011*SR))],1)*(.05+.13*cr**1.5)[:,None];v=filt(R.standard_normal((len(t),2)),[120,700],'band',2)*(.004+.03*cr**3)[:,None]
    poe(env(cama+v,1.2,.05),c0)
    # coração, cada vez mais rápido
    q=np.arange(int(.22*SR))/SR;b=(np.sin(2*np.pi*(38*q+9*(1-np.exp(-q*30))/3))*np.exp(-q*17))[:,None].repeat(2,1);T0=onde('carta','você');s=T0
    while s<A:
        h=(s-T0)/(A-T0);poe(b,s,.38+.3*h);poe(b,s+.17,.26+.2*h);s+=1.05-.55*h
    # pancada nas cartelas e cortes secos nas câmeras
    q=np.arange(int(2.2*SR))/SR;boom=(np.sin(2*np.pi*(34*q+22*(1-np.exp(-q*14))/14*2))*np.exp(-q*2.3))[:,None].repeat(2,1)+filt(R.standard_normal((len(q),2)),220,'low')*np.exp(-q*6)[:,None]*.8
    for i,(tp,nm,d,o) in enumerate(V):
        T=INI[i]/FPS
        if tp=='carta':poe(boom,T,.55);poe(env(ler(S+'estatica.ogg',0,.5),.01,.3),T,.35)
        if 'cam' in o:poe(env(ler(S+'troca_camera.ogg'),.001,.02),T,.5);poe(env(ler(S+'estatica.ogg',.1,.22),.005,.15),T,.22)
    cz=onde('jogo','coruja2');poe(env(ler(S+'cantiga_coruja.ogg',0,4.2),.1,.1),cz,.75)
    # subida antes da porta
    a=onde('jogo','ed_corre');L=A+.6-a;t=np.arange(int(L*SR))/SR;k=t/L;f=180*2**(k*2.2);ph=np.cumsum(f)/SR*2*np.pi;s=(np.sin(ph)+np.sin(ph*1.06)+np.sin(ph*1.498))*.03*k**2.2
    poe(env(np.stack([s,np.roll(s,500)],1)+filt(R.standard_normal((len(t),2)),[900,5000],'band',2)*(.05*k**3)[:,None],.1,.02),a)
    D=np.ones(len(M)) # o resto abaixa enquanto ela fala
    for (fl,t0) in falas():a=int((t0-.05)*SR);D[a:a+len(ler(fl))]=.38
    M*=filt(D-1,6,'low',1)[:,None]+1
    for (fl,t0) in falas():poe(env(telefone(ler(fl)),.03,.12),t0,1.55)
    # um instante de silêncio de verdade antes do susto
    i0,i1=int(P*SR),int(X*SR);M[i0:i0+int(.05*SR)]*=np.linspace(1,0,int(.05*SR))[:,None];M[i0+int(.05*SR):i1]=0
    C=onde('chuva','');M[int(C*SR):]=0;poe(env(ler(S+'estatica.ogg',0,.6),.001,.3),C,.9)
    T=onde('titulo','');poe(boom,T+.1,.8);poe(env(ler(S+'caixinha.ogg',0,6.8),.6,2.2),T+.3,.55);poe(boom,onde('fim',''),.45)
    M=M[:N]
    # limitador: o susto salta, mas não estoura
    pk=np.abs(M).max(1);n=int(.004*SR);from_=np.maximum.reduceat(pk,np.arange(0,N,n));g=np.minimum(1,.72/np.maximum(from_,1e-6));g=np.minimum(g,np.minimum(np.roll(g,1),np.roll(g,-1)));G=np.interp(np.arange(N),np.arange(len(g))*n+n/2,g)
    M=M*G[:,None];sf.write(T_+'som.wav',M,SR,subtype='PCM_24')
    r=lambda a,b:round(20*np.log10(np.sqrt((M[int(a*SR):int(b*SR)]**2).mean())+1e-9),1);print({v[0]+' '+v[1][:14]:r(INI[i]/FPS,INI[i+1]/FPS) for i,v in enumerate(V)})
ORIG=ARTE+'anuncio.ogg'
if __name__=='__main__':
    cv2.setNumThreads(1);a=sys.argv
    if a[1]=='video':video(int(a[2]),int(a[3]))
    if a[1]=='som':som()
    if a[1]=='quadros':
        F=[cv2.resize(fecha(quadro(int(float(t)*FPS))),(640,360),interpolation=cv2.INTER_AREA) for t in a[2].split(',')]
        while len(F)%4:F.append(F[0]*0)
        cv2.imwrite(T_+'quadros.png',np.vstack([np.hstack(F[i:i+4]) for i in range(0,len(F),4)]))
    if a[1]=='lista':print(TOTAL/FPS);[print(round(INI[i]/FPS,2),v[:3]) for i,v in enumerate(V)]
