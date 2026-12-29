"""Desenha as texturas detalhadas das salas: papel de parede, reboco, forro, ladrilhos e madeira.
O canal A guarda a altura (e a lisura, no piso): é dele que o jogo tira o relevo e o brilho (jogo/efeitos/sala.gdshaderinc).
uso: python texturas_salas.py [papel,reboco,forro,madeira,ladrilho]      (sem nome, faz todas)"""
import sys,math
import numpy as np,cv2
from pinturas import nuvem,sobe,TEX
def grava(n,im,alt):
    a=np.dstack([im[...,::-1],(.06+.94*np.clip(alt,0,1))*255]).clip(0,255).astype(np.uint8);cv2.imwrite(TEX+n+'.webp',a,[cv2.IMWRITE_WEBP_QUALITY,90]);print(n,a.shape,flush=True)
def cinza(h,w):return np.zeros((h,w),np.float32)
def borra(a,s):return cv2.GaussianBlur(a,(0,0),s)
def mistura(im,cor,m):return im*(1-m[...,None])+np.asarray(cor,np.float32)*m[...,None]
def rachaduras(rg,H,W,n,passos=(20,70),esp=2,deitada=0):
    """linhas quebradas com galhos: 1 na rachadura"""
    a=np.zeros((H,W),np.uint8)
    def anda(p,an,k,e):
        for _ in range(k):
            an+=rg.normal()*.42;q=p+np.array([math.cos(an),math.sin(an)])*rg.integers(7,22);cv2.line(a,tuple(int(v) for v in p),tuple(int(v) for v in q),255,e,cv2.LINE_AA);p=q
            if rg.random()<.07 and k>8:anda(p,an+rg.choice([-1,1])*.9,k//3,max(1,e-1))
    for _ in range(n):anda(rg.random(2)*[W,H],(rg.normal()*.4 if deitada else rg.normal()*.5+math.pi/2),int(rg.integers(*passos)),esp)
    return a.astype(np.float32)/255
def escorridos(rg,H,W,n,topo,comp,larg=(3,16)):
    """manchas que descem de um ponto e somem"""
    a=cinza(H,W);yy=np.arange(H,dtype=np.float32)
    for _ in range(n):
        x=int(rg.integers(0,W));y0=rg.uniform(*topo)*H;c=rg.uniform(*comp)*H;l=int(rg.integers(*larg));f=np.where(yy>=y0,np.exp(-(yy-y0)/c*2.2),0)*rg.uniform(.35,1)
        g=np.exp(-((np.arange(-l*2,l*2+1))/l)**2*1.8).astype(np.float32);ix=(x+np.arange(-l*2,l*2+1))%W;a[:,ix]=np.maximum(a[:,ix],f[:,None]*g[None])
    return a*(.6+.6*nuvem(rg,H,W,5,1.5,4,2))
def estrela(R,r=.42,g=0,n=5):return np.array([[(R if i%2==0 else R*r)*math.sin(g+i*math.pi/n),-(R if i%2==0 else R*r)*math.cos(g+i*math.pi/n)] for i in range(2*n)])
def base_da_parede(H,W):
    """as medidas são as da wall.png: 6 x 3 m, faixa xadrez de 1,00 a 1,32 m e lambri embaixo"""
    k=H/512;return int(280*k),int(287*k),int(349*k),int(356*k),int(492*k),k
def faixa(rg,im,alt,cor_a,cor_b,friso,H,W):
    y0,y1,y2,y3,y4,k=base_da_parede(H,W);n=W//int(16*k)//2*2;l=W/n;yy,xx=np.mgrid[y1:y2,0:W].astype(np.float32);h=(y2-y1)/2
    c=np.floor(xx/l).astype(int);r=np.floor((yy-y1)/h).astype(int);u=xx-c*l;v=yy-y1-r*h;tom=rg.random((2,n)).astype(np.float32)[r,c];junta=np.minimum(np.minimum(u,l-u),np.minimum(v,h-v));dentro=sobe(1.5,5,junta)
    q=np.where(((c+r)%2)[...,None],np.array(cor_a,np.float32),np.array(cor_b,np.float32))*(.80+.32*tom)[...,None]
    q*=(1+.20*sobe(9,4,v)*(junta<9)-.25*sobe(9,4,h-v)*(junta<9))[...,None] # quina do azulejo
    q=mistura(q,np.array([58,52,48]),1-dentro)
    faltam=(rg.random((2,n))<.035)[r,c]&(junta>2);lascada=(rg.random((2,n))<.12)[r,c]&((u+v)<l*.42+6*np.sin(u*.7))
    fundo=np.array([112,100,88],np.float32)*(.5+.6*nuvem(rg,1024,W,6,1.4,5,2)[:y2-y1])[...,None];buraco=faltam|lascada;q=np.where(buraco[...,None],fundo,q)
    im[y1:y2]=q;alt[y1:y2]=np.where(buraco,.25,.35+.55*dentro)
    for a,b in((y0,y1),(y2,y3)):
        t=np.linspace(-1,1,b-a)[:,None];im[a:b]=np.array(friso,np.float32)*(1.15-.55*np.abs(t+.25))[...,None];alt[a:b]=.55+.4*(1-t*t)
def lambri(rg,im,alt,cor,H,W,larg=32):
    """tábuas em pé, com veio, lasca de tinta e rodapé"""
    y0,y1,y2,y3,y4,k=base_da_parede(H,W);l=larg*k;n=int(round(W/l));yy,xx=np.mgrid[y3:H,0:W].astype(np.float32);c=np.floor(xx/l).astype(int)%n;u=xx-np.floor(xx/l)*l;hh=H-y3
    tom=rg.random(n).astype(np.float32)[c];veio=cv2.resize(rg.random((12,W//3)).astype(np.float32),(W,hh),interpolation=cv2.INTER_CUBIC);veio=np.clip(borra(veio,1),0,1)
    q=np.array(cor,np.float32)*(.72+.40*tom)[...,None]*(.80+.38*veio)[...,None];z=nuvem(rg,H,W,6,1.4,3,2)[y3:H]
    lasca=sobe(.68,.72,z+.12*veio+.16*sobe(hh*.55,hh*.95,yy-y3));q=mistura(q,np.array([112,84,60])*1.0,lasca*.9);q*=(1-.55*np.clip(borra(lasca,2)-lasca,0,1))[...,None]
    sulco=np.minimum(u,l-u);q*=(.25+.75*sobe(1,7,sulco))[...,None];q*=(1+.22*(sobe(12,7,u)-sobe(5,1,u)))[...,None];a=.35+.5*sobe(1,10,sulco)-.12*lasca+.08*veio
    for y in(.10,.80):
        p=(np.abs(yy-y3-y*hh)<4)&(np.abs(u-l/2)<4);q[p]*=.35;a[p]=.2
    im[y3:H]=q;alt[y3:H]=a
    t=np.arange(H-y4,dtype=np.float32)[:,None]/(H-y4);r=np.array(cor,np.float32)*.42;im[y4:H]=(r*(1.5-1.1*t)[...,None])*(.7+.5*nuvem(rg,H,W,5,1.4,4,2)[y4:H])[...,None];alt[y4:H]=.95-.25*t
def acaba(rg,im,alt,H,W,mofo=.8,chao=.7):
    """sujeira que vale para a parede toda"""
    yy=np.repeat(np.linspace(0,1,H,dtype=np.float32)[:,None],W,1);z=nuvem(rg,H,W,7,1.45,2,2);z2=nuvem(rg,H,W,6,1.35,4,2)
    im*=(1-.62*np.clip(z*1.9-.80,0,1))[...,None]
    e=escorridos(rg,H,W,34,(-.05,.25),(.12,.55));im[:]=mistura(im,im*np.array([.42,.36,.28]),np.clip(e,0,1)*.85)
    m=sobe(.70,.92,z2+.34*sobe(.26,0,yy)*mofo);im[:]=mistura(im,np.array([24,28,22]),m*.75)
    im*=(1-chao*sobe(.86,1.0,yy+z*.10))[...,None];im+=(rg.random((H,W,1)).astype(np.float32)-.5)*9
def papel():
    """papel de parede do céu estrelado, desbotado e descolando do reboco"""
    H,W=2048,4096;rg=np.random.default_rng(31);y0,y1,y2,y3,y4,k=base_da_parede(H,W)
    fib=borra(rg.random((H,W)).astype(np.float32),1.2);fib=(fib-fib.min())/(fib.max()-fib.min());z=nuvem(rg,H,W,6,1.5,2,2)
    im=np.array([62,48,116],np.float32)*(.72+.42*z)[...,None]*(.86+.28*fib)[...,None];im*=(1+.05*np.sin(np.arange(W,dtype=np.float32)/W*2*np.pi*48))[None,:,None];alt=.62+.10*fib
    # nuvens e estrelas pintadas em outra camada, com sombra impressa
    def carimba(poli,cor,cheio=True,e=0):
        m=np.zeros((H,W),np.uint8)
        for dx in(-W,0,W):
            for P in poli:
                p=(P+[dx,0]).astype(np.int32)
                if cheio:cv2.fillPoly(m,[p],255,cv2.LINE_AA)
                else:cv2.polylines(m,[p],True,255,e,cv2.LINE_AA)
        return m.astype(np.float32)/255
    gasta=sobe(.28,.46,nuvem(rg,H,W,6,1.35,4,2))
    pos=[(int((i+.5)*W/7+rg.normal()*60),int(y0*(.20+.46*((i*3)%4)/3)+rg.normal()*30)) for i in range(7)]
    for x,y in pos[::2]+[(int(W*.64),int(y0*.28))]:
        c=[np.array([[x+ox+r*math.cos(t),y+oy+r*.86*math.sin(t)] for t in np.linspace(0,2*math.pi,40)]) for ox,oy,r in((-78,26,72),(0,-14,96),(82,20,78),(34,42,70),(-36,44,66))]
        m=carimba([p+[10,12] for p in c],0);im=mistura(im,im*.55,m*.8);m=carimba(c,0);im=mistura(im,np.array([176,168,186])*(.74+.4*z)[...,None],m*gasta*.95);b=np.clip(m-borra(m,9),0,1);im*=(1-.35*b)[...,None]
    for i in range(46):
        x,y=rg.random()*W,rg.uniform(.05,.93)*y0
        if any(abs(x-a)<170 and abs(y-b)<120 for a,b in pos):continue
        R=rg.choice([26,38,56,74]);p=estrela(R,.44,rg.uniform(-.35,.35))+[x,y];cheia=rg.random()<.5;m=carimba([p],0,cheia,7);im=mistura(im,np.array([206,152,52])*(.7+.45*z)[...,None],m*gasta);alt+=m*.05
    # emendas do papel
    for i in range(11):
        x=int((i+.5)*W/11+rg.normal()*4);im[:y0,x-1:x+2]*=.45;im[:y0,x+2:x+7]*=1.14;alt[:y0,x-1:x+2]=.4
    # rasgos: some o papel e aparece o reboco, com a beirada enrolada. Nascem do alto e das emendas
    yy=np.repeat(np.linspace(0,1,H,dtype=np.float32)[:,None],W,1);xx=np.repeat(np.arange(W,dtype=np.float32)[None],H,0);em=np.abs(((xx/W*11)%1)-.5)*2;r=nuvem(rg,H,W,7,1.7,2,2)
    tem=sobe(.735,.745,r+.16*sobe(.16,0,yy)+.10*sobe(.25,0,em)-.10*(em>.5));reb=np.array([122,110,98],np.float32)*(.55+.62*nuvem(rg,H,W,7,1.3,4,2))[...,None];ra=rachaduras(rg,H,W,26);reb*=(1-.7*ra)[...,None]
    tij=nuvem(rg,H,W,6,1.6,3,2);bh,bw=k*8,k*20;l=np.floor(yy*H/bh);u=(xx+(l%2)*bw/2)%bw;v=(yy*H)%bh;arg=(np.minimum(u,bw-u)<5)|(np.minimum(v,bh-v)<5);tj=np.where(arg[...,None],np.array([88,80,72],np.float32),np.array([116,60,44],np.float32)*(.6+.6*nuvem(rg,H,W,4,1.2,6,2))[...,None]);fund=sobe(.60,.62,tij)*tem;reb=reb*(1-fund[...,None])+tj*fund[...,None]
    s=borra(tem,10);beira=np.clip(s-tem,0,1)*2;im=im*(1-tem[...,None])+reb*(.58+.42*sobe(.3,.95,s))[...,None]*tem[...,None];im=mistura(im,np.array([196,182,160]),np.clip(borra(tem,3)-tem,0,1)*1.5*(1-tem));im*=(1+.25*beira)[...,None];alt=alt*(1-tem)+(.30-.12*fund*arg-.1*ra)*tem+.22*beira*(1-tem)
    # manchas de infiltração, com a borda mais escura
    for _ in range(9):
        c=(rg.random()*W,rg.uniform(-.05,.30)*y0);R=rg.uniform(120,380);d=np.hypot((xx-c[0]+W/2)%W-W/2,(yy*H-c[1])*.8)/R+(z-.5)*.9;im*=(1-.24*sobe(1,.9,d)-.30*np.exp(-((d-1)/.045)**2))[...,None]*np.array([1,.98,.90],np.float32)**(d<1)[...,None]
    lambri(rg,im,alt,(104,32,46),H,W);faixa(rg,im,alt,(206,192,174),(26,22,34),(122,34,40),H,W);acaba(rg,im,alt,H,W)
    # arranhões de garra, quatro riscos juntos
    for _ in range(3):
        x,y=rg.random()*W,rg.uniform(.35,.85)*H
        for i in range(4):
            p=np.array([[x+i*26+t*70+6*math.sin(t*5+i),y+t*rg.uniform(230,300)] for t in np.linspace(0,1,14)]).astype(np.int32);m=np.zeros((H,W),np.uint8);cv2.polylines(m,[p],False,255,5,cv2.LINE_AA);m=m.astype(np.float32)/255;im=mistura(im,np.array([150,130,110])*.7,m*.8);alt-=m*.3
    grava('papel',im,borra(alt,.7))
def reboco():
    """parede de corredor: tinta creme estufada em cima, reboco e tijolo aparecendo, lambri cinza"""
    H,W=2048,4096;rg=np.random.default_rng(47);y0,y1,y2,y3,y4,k=base_da_parede(H,W);yy=np.repeat(np.linspace(0,1,H,dtype=np.float32)[:,None],W,1);xx=np.repeat(np.arange(W,dtype=np.float32)[None],H,0)
    g=borra(rg.random((H,W)).astype(np.float32),1.6);g=(g-g.min())/(g.max()-g.min());z=nuvem(rg,H,W,6,1.5,2,2);rolo=nuvem(rg,H,W,4,1.2,6,2)
    im=np.array([134,126,108],np.float32)*(.74+.40*z)[...,None]*(.90+.20*g)[...,None];alt=.62+.10*rolo+.06*g
    r=nuvem(rg,H,W,7,1.62,3,2);ra=rachaduras(rg,H,W,44,(16,60),2);tem=sobe(.655,.662,r+.13*borra(ra,12)+.08*sobe(.12,0,yy));fino=sobe(.60,.66,r)
    reb=np.array([104,96,88],np.float32)*(.52+.62*nuvem(rg,H,W,7,1.25,4,2))[...,None];bh,bw=k*8,k*20;l=np.floor(yy*H/bh);u=(xx+(l%2)*bw/2)%bw;v=(yy*H)%bh;tr=(rolo-.5)*4;arg=(np.minimum(u,bw-u)+tr<5)|(np.minimum(v,bh-v)+tr<5)
    tj=np.where(arg[...,None],np.array([84,78,70],np.float32),np.array([120,64,46],np.float32)*(.6+.6*nuvem(rg,H,W,4,1.2,6,2))[...,None]);fund=sobe(.735,.742,r+.05*(rolo-.5));reb=reb*(1-fund[...,None])+tj*fund[...,None]
    s=borra(tem,9);b=np.clip(s-tem,0,1)*2;im=mistura(im,im*np.array([.86,.82,.74]),fino*.6);im=im*(1-tem[...,None])+reb*(.52+.48*sobe(.3,.95,s))[...,None]*tem[...,None];im*=(1+.22*b*(1-tem))[...,None];im*=(1-.75*ra*(1-tem*.4))[...,None]
    alt=alt*(1-tem)+(.32-.10*fund*arg+.05*fund-.05*rolo)*tem+.20*b*(1-tem)-.25*ra
    # ferrugem que escorre dos canos lá de cima e marcas de mão
    e=escorridos(rg,H,W,16,(.0,.05),(.25,.75),(4,12));im=mistura(im,np.array([98,50,22]),np.clip(e,0,1)*.62)
    for _ in range(2):
        x,y=rg.random()*W,rg.uniform(.26,.46)*H;m=np.zeros((H,W),np.uint8);cv2.ellipse(m,(int(x),int(y)),(34,42),0,0,360,255,-1,cv2.LINE_AA)
        for i in range(5):
            a=-1.9+i*.42 if i<4 else .25;L=(92,108,102,82,74)[i];cv2.line(m,(int(x+26*math.cos(a)),int(y+30*math.sin(a))),(int(x+L*math.cos(a)),int(y+L*math.sin(a))),255,17,cv2.LINE_AA)
        m=np.maximum(m.astype(np.float32)/255,0);d=np.zeros((H,W),np.float32);h=int(rg.integers(200,380));m2=m*sobe(.30,.55,rolo+.2);im=mistura(im,np.array([46,18,16]),m2*.72)
    lambri(rg,im,alt,(74,68,70),H,W);faixa(rg,im,alt,(196,186,170),(28,26,32),(110,34,36),H,W);acaba(rg,im,alt,H,W,1.0,.75);grava('reboco',im,borra(alt,.7))
def forro():
    """forro de placas de 60 cm: 2,4 x 2,4 m, com infiltração e perfil de metal"""
    T=1024;rg=np.random.default_rng(12);n=4;l=T/n;yy,xx=np.mgrid[0:T,0:T].astype(np.float32);c=(xx//l).astype(int);r=(yy//l).astype(int);u=xx%l;v=yy%l;j=np.minimum(np.minimum(u,l-u),np.minimum(v,l-v));tom=rg.random((n,n)).astype(np.float32)[r,c]
    im=np.array([112,106,96],np.float32)*(.62+.35*tom)[...,None]*(.86+.25*nuvem(rg,T,T,7,1.25,4))[...,None];f=borra((rg.random((T,T))<.022).astype(np.float32),1.1)*4;im*=(1-.6*np.clip(f,0,1))[...,None]
    for _ in range(5):
        p=rg.random(2)*T;d=np.hypot((xx-p[0]+T/2)%T-T/2,(yy-p[1]+T/2)%T-T/2)/rg.uniform(60,170)+(nuvem(rg,T,T,5,1.5)-.5)*.8;im*=np.array([.80,.66,.46],np.float32)**(sobe(1.02,.9,d)*.8)[...,None];im*=(1-.45*np.exp(-((d-1)/.05)**2))[...,None]
    m=sobe(9,7,j);im=mistura(im,np.array([78,76,74])*(.7+.5*nuvem(rg,T,T,5,1.3,4))[...,None],m);im*=(1-.6*np.exp(-((j-11)/3)**2))[...,None];grava('forro',im,.45-.25*np.clip(f,0,1)+.4*m)
def madeira():
    """tábuas gastas, 2 x 2 m"""
    T=1024;rg=np.random.default_rng(14);n=6;l=T/n;yy,xx=np.mgrid[0:T,0:T].astype(np.float32);r=(yy//l).astype(int)%n;v=yy%l;tom=rg.random(n).astype(np.float32)[r]
    ond=(nuvem(rg,T,T,4,1.6,2)-.5)*40;fx=cv2.resize(rg.random((T,10)).astype(np.float32),(T,T),interpolation=cv2.INTER_CUBIC);ve=.5+.5*np.sin((yy+ond+tom*300)*.55+3*fx);j=np.minimum(v,l-v)
    im=np.array([112,70,44],np.float32)*(.70+.4*tom)[...,None]*(.70+.34*ve+.18*fx)[...,None];z=nuvem(rg,T,T,6,1.5);im=mistura(im,np.array([140,112,84])*(.7+.4*fx)[...,None],sobe(.60,.75,z)*.7)
    for _ in range(26):
        p=rg.random(2)*T;cv2.line(im,tuple(int(a) for a in p),(int(p[0]+rg.normal()*160),int(p[1]+rg.normal()*20)),(52,34,24),int(rg.integers(1,3)),cv2.LINE_AA)
    im*=(.3+.7*sobe(1,5,j))[...,None];im*=(1-.5*np.clip(nuvem(rg,T,T,5,1.6)*1.8-.8,0,1))[...,None];grava('madeira',im,.4+.25*ve+.3*sobe(1,6,j)-.1*sobe(.60,.75,z))
def ladrilho(nome,a,b,semente):
    """8 x 8 ladrilhos. O A é a lisura: encerado onde ainda tem brilho, fosco no rejunte, nos riscos e na sujeira"""
    T=2048;rg=np.random.default_rng(semente);n=8;l=T/n;yy,xx=np.mgrid[0:T,0:T].astype(np.float32);c=(xx//l).astype(int);r=(yy//l).astype(int);u=xx%l;v=yy%l;j=np.minimum(np.minimum(u,l-u),np.minimum(v,l-v));tom=rg.random((n,n)).astype(np.float32)[r,c];par=(c+r)%2
    im=np.where(par[...,None]==1,np.array(b,np.float32),np.array(a,np.float32))*(.78+.34*tom)[...,None]
    # pedra: veios diferentes em cada ladrilho
    dx=rg.integers(0,T,(n,n))[r,c];dy=rg.integers(0,T,(n,n))[r,c];g=nuvem(rg,T,T,7,1.45,3);g=g[(yy.astype(int)+dy)%T,(xx.astype(int)+dx)%T];ve=np.exp(-((g-.5)/.022)**2);im*=(.80+.36*g)[...,None];im=np.where(par[...,None]==1,im+ve[...,None]*16,im*(1-.22*ve)[...,None])
    liso=np.ones((T,T),np.float32)*(.86+.12*tom)
    ra=rachaduras(rg,T,T,10,(14,46),2);q=(rg.random((n,n))<.34)[r,c];ra=ra*q;canto=((rg.random((n,n))<.13)[r,c])&(u+v+14*np.sin(u*.13)<l*.34);falta=(rg.random((n,n))<.03)[r,c]&(j>4)
    base=np.array([70,62,56],np.float32)*(.5+.7*nuvem(rg,T,T,6,1.25,5))[...,None];bur=canto|falta;im=np.where(bur[...,None],base,im);im*=(1-.8*ra)[...,None];liso=np.where(bur,.12,liso*(1-.8*ra))
    rej=sobe(6,3.2,j);im=mistura(im,np.array([30,27,26]),rej);liso*=1-rej*.95;im*=(1+.16*np.exp(-((j-8)/2.4)**2))[...,None]
    # riscos de arrastar cadeira, passagem gasta e sujeira
    ri=np.zeros((T,T),np.uint8)
    for _ in range(170):
        p=rg.random(2)*T;an=rg.random()*6.28;L=rg.integers(30,300);cv2.ellipse(ri,(int(p[0]),int(p[1])),(int(L),int(L*.6)),math.degrees(an),0,int(rg.integers(8,40)),int(rg.integers(60,200)),1,cv2.LINE_AA)
    ri=ri.astype(np.float32)/255;im*=(1-.34*ri)[...,None];liso*=1-.5*ri;z=nuvem(rg,T,T,7,1.5,2);su=np.clip(z*2.0-.72,0,1);im=mistura(im,im*np.array([.34,.29,.24]),su*.9);liso*=1-.80*su
    for _ in range(12):
        p=rg.random(2)*T;d=np.hypot((xx-p[0]+T/2)%T-T/2,(yy-p[1]+T/2)%T-T/2)/rg.uniform(40,130)+(z-.5)*3.2;m=sobe(1,.93,d);im*=(1-.5*m)[...,None];liso=liso*(1-m)+m*rg.choice([.15,.95])
    im+=(rg.random((T,T,1)).astype(np.float32)-.5)*7;grava(nome,im,borra(liso,.8))
LADRILHOS={'ladrilho_salao':((184,172,156),(26,23,31),3),'ladrilho_corredor':((158,146,128),(62,28,34),5),'ladrilho_escritorio':((158,146,130),(50,28,36),9)}
if __name__=='__main__':
    q=sys.argv[1].split(',') if len(sys.argv)>1 else ['papel','reboco','forro','madeira','ladrilho']
    for n in q:
        if n=='ladrilho':[ladrilho(k,*v) for k,v in LADRILHOS.items()]
        else:globals()[n]()
