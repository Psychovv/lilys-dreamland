"""Desenha as texturas dos fundos: tijolo, concreto, papéis do escritório e as trincas do vidro. As de sala só nascem se faltarem.
uso: python pinturas.py [nome,nome]      (com nomes, refaz: tijolo, concreto, cortica, calendario, tensao, p5, trincas, vazios, encara)"""
import os,sys,math,random
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
AQUI=os.path.dirname(os.path.abspath(__file__));TEX=os.path.join(AQUI,'texturas','');JOGO=os.path.join(AQUI,'..','jogo','');FONTES=os.path.join(JOGO,'ui','fontes','')
def nuvem(rg,h,w,k=6,q=1.6,f0=2,prop=1):
    """ruído em nuvem de 0 a 1, que emenda dos lados"""
    z=np.zeros((h,w),np.float32)
    for o in range(k):
        f=2**(o+f0);v=np.pad(rg.random((f,f*prop)).astype(np.float32),((0,1),(0,1)),mode='wrap');z+=cv2.resize(v,(w+w//(f*prop),h+h//f),interpolation=cv2.INTER_CUBIC)[:h,:w]/q**o
    return (z-z.min())/(z.max()-z.min())
def sobe(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def grava(n,im,rgb=True):cv2.imwrite(TEX+n+'.png',(im[...,::-1] if rgb else im).clip(0,255).astype(np.uint8))
def fonte(n,t):return ImageFont.truetype(FONTES+n,t)
def tijolo():
    """parede de 6 x 3 m: tijolo à vista em cima, tinta verde descascando até a altura do ombro"""
    rg=np.random.default_rng(21);H,W=1024,2048;nl,nc=36,24;bh=H/nl;bw=W/nc;yy,xx=np.mgrid[0:H,0:W].astype(np.float32);l=np.floor(yy/bh).astype(int);dx=(xx+(l%2)*bw/2)%W;c=np.floor(dx/bw).astype(int)
    tom=rg.random((nl,nc)).astype(np.float32)[l,c%nc];qual=rg.random((nl,nc)).astype(np.float32)[l,c%nc];u=dx-c*bw;v=yy-l*bh;tremor=(nuvem(rg,H,W,4,1.4,6,2)-.5)*5
    junta=np.minimum(np.minimum(u,bw-u),np.minimum(v,bh-v))+tremor*.6;arg=1-sobe(1.2,3.4,junta)
    im=np.array([118,66,50],np.float32)*(.55+.75*tom)[...,None];im=np.where((qual>.88)[...,None],np.array([84,72,68],np.float32)*(.6+.5*tom)[...,None],im)
    im*=(.72+.5*nuvem(rg,H,W,3,1.3,7,2))[...,None];im*=(1+.25*(v<4)-.3*(v>bh-5))[...,None]
    im=im*(1-arg[...,None])+np.array([92,86,78],np.float32)*(.55+.5*nuvem(rg,H,W,3,1.3,7,2))[...,None]*arg[...,None]
    # tinta: some primeiro nas juntas e nas manchas de umidade
    z=nuvem(rg,H,W,6,1.55,2,2);alto=1-yy/H*1.0;tem=sobe(.40,.43,z+.10*(1-arg)-.22*sobe(.30,.05,alto))*(alto*3<1.32+.02*tremor*.2)
    tinta=np.array([74,92,78],np.float32)*(.72+.4*nuvem(rg,H,W,5,1.5,3,2))[...,None]*(1-.22*arg)[...,None];beira=np.clip(cv2.GaussianBlur(tem,(0,0),2.2)-tem,0,1);im=im*(1-tem[...,None])+tinta*tem[...,None];im*=(1-1.1*beira)[...,None]
    faixa=(np.abs(alto*3-1.335)<.022)&(z>.36);im[faixa]=np.array([40,36,34])+rg.random((int(faixa.sum()),1))*10
    # umidade escorrendo e sujeira perto do chão
    esc=cv2.resize(rg.random((1,220)).astype(np.float32),(W,1),interpolation=cv2.INTER_CUBIC);esc=np.repeat(sobe(.62,.95,esc),H,0)*sobe(1.05,.25,yy/H+nuvem(rg,H,W,3,1.5,3,2)*.35);im*=(1-.5*esc)[...,None]
    im*=(1-.55*sobe(.22,.0,alto))[...,None]*(1-.62*np.clip(nuvem(rg,H,W,5,1.6,2,2)*1.8-.75,0,1))[...,None];grava('tijolo',im)
def concreto():
    """piso de 4 x 4 m, com trincas, manchas de óleo e emendas"""
    rg=np.random.default_rng(8);T=1024;im=np.array([112,108,102],np.float32)*(.62+.5*nuvem(rg,T,T,7,1.35))[...,None];z=nuvem(rg,T,T,5,1.6);im*=(1-.75*np.clip(z*2-.95,0,1))[...,None];im+=np.array([10,3,-6])*np.clip(nuvem(rg,T,T,4,1.6)*2-1,0,1)[...,None]*2
    im=np.ascontiguousarray(im)
    for a in(0,512):im[a:a+5]*=.35;im[:,a:a+5]*=.35
    for _ in range(9):
        p=rg.random(2)*T;an=rg.random()*6.28
        for _ in range(rg.integers(10,34)):
            an+=rg.normal()*.45;q=p+np.array([math.cos(an),math.sin(an)])*rg.integers(8,26);cv2.line(im,tuple(int(v) for v in p),tuple(int(v) for v in q),(26,24,22),int(rg.integers(1,3)),cv2.LINE_AA);p=q
    g=rg.random((T,T,1))*22-11;grava('concreto',im+g)
def suja(im,rg,f=.45):
    h,w=im.shape[:2];return im*(1-f*np.clip(nuvem(rg,h,w,5,1.6)*1.9-.7,0,1))[...,None]
def retrato(n,l):
    a=Image.open(JOGO+f'ui/personalizada/retratos/{n}.webp').convert('RGB');return a.resize((l,int(l*a.height/a.width)),Image.LANCZOS)
def mao(d,xy,t,tam,c=(30,28,60),e=2):
    """letra de mão, sem acento"""
    a=np.zeros((90,900),np.uint8);cv2.putText(a,t,(8,60),cv2.FONT_HERSHEY_SCRIPT_SIMPLEX,1.5,255,e+1,cv2.LINE_AA);x=np.flatnonzero(a.max(0));a=a[:,x[0]:x[-1]+4];m=Image.fromarray(a).resize((int(a.shape[1]*tam),int(90*tam)),Image.LANCZOS);d.paste(Image.new('RGB',m.size,c),xy,m)
def cortica():
    """quadro de cortiça do vigia, 1,1 x 0,8 m: escala, fotos dos bonecos e recados"""
    rg=np.random.default_rng(5);random.seed(5);W,H=1100,800;im=np.array([150,104,62],np.float32)*(.62+.6*rg.random((H//3+1,W//3+1)).astype(np.float32).repeat(3,0).repeat(3,1)[:H,:W]*nuvem(rg,H,W,4,1.3,5))[...,None]*1.25;q=Image.fromarray(im.clip(0,255).astype(np.uint8))
    def papel(l,a,c=(214,204,176)):return Image.fromarray(suja(np.ones((a,l,3),np.float32)*np.array(c),rg,.35).clip(0,255).astype(np.uint8))
    def prega(p,x,y,g,alfinete=(190,40,40)):
        m=Image.new('L',p.size,255).rotate(g,expand=True,resample=Image.BICUBIC);r=p.rotate(g,expand=True,resample=Image.BICUBIC);s=Image.new('L',r.size,0);s.paste(120,(0,0),m);q.paste((20,12,8),(x+7,y+9),s);q.paste(r,(x,y),m)
        d=ImageDraw.Draw(q);cx,cy=x+r.width//2,y+16;d.ellipse((cx-9,cy-9,cx+9,cy+9),fill=alfinete);d.ellipse((cx-5,cy-6,cx,cy-1),fill=(250,200,190))
    p=papel(300,390);d=ImageDraw.Draw(p);d.text((150,34),'VIGIA NOTURNO',font=fonte('SpecialElite.ttf',30),fill=(40,34,40),anchor='mm');d.text((150,66),'escala da semana',font=fonte('SpecialElite.ttf',20),fill=(40,34,40),anchor='mm')
    for i,t in enumerate(('seg','ter','qua','qui','sex')):
        y=100+i*54;d.rectangle((22,y,278,y+44),outline=(60,50,56),width=2);d.text((34,y+12),t,font=fonte('SpecialElite.ttf',24),fill=(40,34,40))
        d.line((110,y+14+i*2,258,y+30-i*2),fill=(160,30,30),width=5) if i<4 else mao(p,(110,y-4),'voce',.55,(30,40,120))
    prega(p,46,40,3)
    for n,x,y,g in(('lola',392,46,-4),('kiki',556,30,5),('ed',420,268,3)):
        p=papel(140,176,(226,220,206));f=retrato(n,120).crop((0,6,120,136));p.paste(f,(10,10));prega(p,x,y,g,(200,170,60))
    # a coruja: a foto riscada
    p=papel(180,226,(226,220,206));f=retrato('coruja',160).crop((0,14,160,184));p.paste(f,(10,10));d=ImageDraw.Draw(p)
    for i in range(26):a=(20+random.random()*140,20+random.random()*140);d.line((a[0]-46,a[1]+random.uniform(-16,16),a[0]+46,a[1]+random.uniform(-16,16)),fill=(12,10,14) if i%3 else (150,24,24),width=4)
    prega(p,790,64,-6)
    p=papel(330,190,(222,206,120));mao(p,(18,12),'ela segue o som',.95,(120,20,20),3);mao(p,(18,80),'NAO dorme',.95,(30,28,60),3);prega(p,690,350,-3)
    p=papel(240,150);d=ImageDraw.Draw(p)
    for i in range(6):d.line((20,30+i*20,random.randint(150,220),30+i*20),fill=(90,84,96),width=4)
    prega(p,120,520,-5)
    p=papel(210,210,(170,196,206));mao(p,(14,20),'trocar',.8);mao(p,(14,76),'lampada',.8);mao(p,(14,132),'do fundo',.8);prega(p,450,500,6);p=papel(250,140,(206,196,176));mao(p,(16,30),'vidro novo',.8,(30,28,60),2);prega(p,770,590,4)
    d=ImageDraw.Draw(q)
    d.line((905,92,520,300),fill=(150,20,24),width=4);d.line((905,92,850,372),fill=(150,20,24),width=4)
    grava('cortica',suja(np.asarray(q,np.float32),rg,.4))
def calendario():
    rg=np.random.default_rng(4);W,H=420,600;q=Image.fromarray(suja(np.ones((H,W,3),np.float32)*np.array([216,206,180]),rg,.4).clip(0,255).astype(np.uint8));d=ImageDraw.Draw(q);f=retrato('lily',420).crop((0,60,420,330));q.paste(f,(0,0));d.rectangle((0,262,W,330),fill=(120,26,40));d.text((W/2,300),'NOVEMBRO 1991',font=fonte('SpecialElite.ttf',38),fill=(236,220,180),anchor='mm')
    for i in range(30):
        x=36+(i+5)%7*52;y=350+(i+5)//7*42;d.text((x,y),str(i+1),font=fonte('SpecialElite.ttf',26),fill=(160,30,30) if (i+5)%7==0 else (40,34,40))
        if i<15:d.line((x-4,y+2,x+30,y+24),fill=(150,20,24),width=4);d.line((x+30,y+2,x-4,y+24),fill=(150,20,24),width=4)
    grava('calendario',suja(np.asarray(q,np.float32),rg,.35))
def tensao():
    rg=np.random.default_rng(9);W=H=320;q=Image.new('RGB',(W,H),(196,150,36));d=ImageDraw.Draw(q);d.rectangle((8,8,W-9,H-9),outline=(20,18,18),width=8);d.polygon(((178,34),(96,150),(150,150),(128,226),(224,112),(166,112)),fill=(20,18,18));d.text((W/2,268),'PERIGO',font=fonte('RubikDirt.ttf',62),fill=(20,18,18),anchor='mm');grava('tensao',suja(np.asarray(q,np.float32),rg,.8))
def p5(vazio=False):
    """cartaz velho da coruja, de quando ela contava histórias. Alguém raspou o nome e a cara. `vazio`: ela saiu do cartaz"""
    rg=np.random.default_rng(17);random.seed(17);W,H=600,800;z=nuvem(rg,H,W,5,1.6);im=np.array([44,58,112],np.float32)*(.7+.7*z)[...,None];q=Image.fromarray(im.clip(0,255).astype(np.uint8));d=ImageDraw.Draw(q)
    for i in range(34):x,y,r=random.randint(0,W),random.randint(0,H),random.randint(2,6);d.ellipse((x-r,y-r,x+r,y+r),fill=(214,200,130))
    d.ellipse((410,190,540,320),fill=(226,210,140));d.ellipse((446,176,560,300),fill=(48,62,118))
    f=np.asarray(retrato('coruja',560),np.float32);cz=f.mean(-1,keepdims=True);f=(f*.5+cz*.5)*1.5+14;b=np.asarray(q,np.float32).copy();y0=H-f.shape[0];a=cv2.morphologyEx(np.clip((cv2.GaussianBlur(cz[...,0],(0,0),2)-17)/5,0,1),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(61,61)),borderType=cv2.BORDER_REPLICATE);a=cv2.GaussianBlur(a,(0,0),2.5)[...,None];a=a*(not vazio);b[y0:,20:20+f.shape[1]]=b[y0:,20:20+f.shape[1]]*(1-a)+f*a;q=Image.fromarray(b.clip(0,255).astype(np.uint8));d=ImageDraw.Draw(q)
    d.text((W/2,62),'HORA DE',font=fonte('RubikDirt.ttf',84),fill=(232,214,150),anchor='mm');d.text((W/2,138),'DORMIR',font=fonte('RubikDirt.ttf',96),fill=(232,214,150),anchor='mm')
    im=np.ascontiguousarray(np.asarray(q,np.float32))
    for i in range(70):x,y=rg.normal(330,70),rg.normal(560,36);an=rg.normal(-.5,.35);l=rg.integers(30,130);cv2.line(im,(int(x-l*math.cos(an)),int(y-l*math.sin(an))),(int(x+l*math.cos(an)),int(y+l*math.sin(an))),(196,188,170) if i%4 else (30,26,30),int(rg.integers(1,5)),cv2.LINE_AA)
    # rasgos nas beiradas
    yy,xx=np.mgrid[0:H,0:W];bd=np.minimum(np.minimum(xx,W-xx),np.minimum(yy,H-yy))+(nuvem(rg,H,W,5,1.4,4)-.5)*60;im[bd<4]=(150,142,126);im=suja(im,rg,.75);grava('p5_vazio' if vazio else 'p5',im)
def refaz_fundo(q,rg,y0,y1,cor):
    """cobre uma faixa do cartaz com o mesmo fundo manchado, sem emenda aparente"""
    im=np.asarray(q,np.float32);H,W=im.shape[:2];z=nuvem(rg,H,W,5,1.5,1);f=np.array(cor,np.float32)*np.clip(1.08-.72*sobe(.40,.90,z),.34,1)[...,None]
    y=np.arange(H,dtype=np.float32)[:,None]+(nuvem(rg,H,W,3,1.5,2)-.5)*50;k=(sobe(y0-14,y0+34,y)*(1-sobe(y1-16,y1+16,y) if y1<H else 1))[...,None];return im*(1-k)+f*k
def estrela(d,x,y,r,g,c):d.polygon([(x+(r if i%2==0 else r*.45)*math.sin(g+i*math.pi/5),y-(r if i%2==0 else r*.45)*math.cos(g+i*math.pi/5)) for i in range(10)],fill=c)
FUNDOS=dict(p1=((160,34,40),(214,60,70),205),p2=((50,96,156),(84,140,214),215),p3=((112,56,152),(156,90,214),212),p4=((172,58,108),(200,84,136),222)) # cor do papel, das estrelas e onde o bicho começa
def vazios():
    """os mesmos cartazes sem o bicho: ele saiu para andar."""
    for i,(n,(c,e,y)) in enumerate(FUNDOS.items()):
        rg=np.random.default_rng(60+i);random.seed(60+i);o=Image.open(TEX+n+'.png').convert('RGB');W,H=o.size;im=refaz_fundo(o,rg,y,H,c)
        q=Image.fromarray(im.clip(0,255).astype(np.uint8));d=ImageDraw.Draw(q)
        for k in np.linspace(.62,.92,7):estrela(d,random.randint(20,W-20),random.randint(y+40,H-10),random.randint(22,46),random.random()*2,tuple(int(v*k) for v in e))
        grava(n+'_vazio',suja(np.asarray(q,np.float32),rg,.3))
    p5(True)
def encara():
    """o cartaz da Lily depois de apertarem demais o nariz dela"""
    rg=np.random.default_rng(77);q=Image.open(TEX+'p4.png').convert('RGB');W,H=q.size;q=Image.fromarray(refaz_fundo(q,rg,133,216,FUNDOS['p4'][0]).clip(0,255).astype(np.uint8));d=ImageDraw.Draw(q)
    d.text((W/2,172),'VÊ VOCÊ',font=fonte('RubikDirt.ttf',72),fill=(232,214,150),anchor='mm');im=np.ascontiguousarray(np.asarray(q,np.float32));yy,xx=np.mgrid[0:H,0:W]
    for x,y in((304,343),(368,355)):
        r=np.hypot((xx-x)/25,(yy-y)/27);im*=(1-.97*(1-sobe(.82,1.08,r)))[...,None];im+=(235*(1-sobe(2.2,4.2,np.hypot(xx-x,yy-y))))[...,None]
    im*=(1-.45*sobe(140,430,np.hypot(xx-335,yy-380)))[...,None];grava('p4_encara',im)
def trincas():
    """vidro de 2,6 x 1,6 m. jogo/efeitos/trincas.png: linhas da 1a, 2a e 3a pancada (R, G, B) e o buraco (A). lascas.png: um tom por pedaço de vidro em cada estágio"""
    W,H=1664,1024;rg=np.random.default_rng(12);acc=np.zeros((H,W),np.uint8);L=[];F=[];furo=np.full((H,W),255,np.uint8)
    def raio(im,p,an,l,e,ramos=True):
        P=[p];v=an;s=0
        while s<l:
            k=rg.uniform(14,46);v+=rg.normal()*(.035 if rg.random()<.75 else .22);v+=(an-v)*.3;q=P[-1]+np.array([math.cos(v),math.sin(v)])*k;s+=k
            g=max(1,int(round(e*(1-.75*s/l))));cv2.line(im,tuple(int(a*8) for a in P[-1]),tuple(int(a*8) for a in q),255,g,cv2.LINE_AA,3);P.append(q)
            if not(-20<q[0]<W+20 and -20<q[1]<H+20):break
            if ramos and rg.random()<.13 and s>70:raio(im,q,v+rg.choice((-1,1))*rg.uniform(.3,.75),(l-s)*rg.uniform(.3,.7),e*.6,False)
        return P
    def em(P,r,p):
        for q in P:
            if math.dist(q,p)>=r:return q
        return None
    for i,(p,n,lo,hi,aneis,e) in enumerate((((560,470),15,150,560,(26,58,104,170),6),((1120,330),19,240,820,(30,66,120,190,280,390),7),((850,500),25,420,1500,(34,80,140,210,300,410,540,700),8))):
        im=np.zeros((H,W),np.uint8);p=np.array(p,float);A=np.sort((np.arange(n)+rg.uniform(-.32,.32,n))/n*2*math.pi);R=[raio(im,p,a,rg.uniform(lo,hi) if k%4 else hi,e) for k,a in enumerate(A)]
        for j,r in enumerate(aneis):
            for k in range(n):
                a,b=em(R[k],r*rg.uniform(.86,1.16),p),em(R[(k+1)%n],r*rg.uniform(.86,1.16),p)
                if a is not None and b is not None and rg.random()<.92-.09*j:cv2.line(im,tuple(int(v*8) for v in a),tuple(int(v*8) for v in b),225,max(1,int(e*.55-j*.35)),cv2.LINE_AA,3)
        for _ in range(60+40*i):a=rg.uniform(0,6.28);r=abs(rg.normal())*(13+5*i);q=p+np.array([math.cos(a),math.sin(a)])*r;s=rg.uniform(3,13);b=rg.uniform(0,6.28);cv2.line(im,tuple(int(v) for v in q),(int(q[0]+s*math.cos(b)),int(q[1]+s*math.sin(b))),255,1,cv2.LINE_AA)
        L.append(im)
        if i==2: # pedaços que caíram: a estrela do meio, umas fatias em volta e uma lasca comprida até a moldura
            pts=[]
            for k in range(n):
                r=rg.uniform(170,260) if k%2 else rg.uniform(105,170);q=em(R[k],r,p);q=R[k][-1] if q is None else q;pts.append(q);z=em(R[(k+1)%n],r*rg.uniform(.7,.95),p)
                if z is not None:pts.append((q+z)/2)
            cv2.fillPoly(furo,[np.array(pts).astype(np.int32)],0,cv2.LINE_AA)
            for k,r0,r1 in((3,230,420),(8,190,380),(13,200,470),(16,240,360),(20,180,340)):
                o=[em(R[k],r0,p),em(R[k],r1,p),em(R[(k+1)%n],r1*.9,p),em(R[(k+1)%n],r0*1.05,p)];o=[q for q in o if q is not None]
                if len(o)>2:cv2.fillPoly(furo,[np.array(o).astype(np.int32)],0,cv2.LINE_AA)
        acc=np.maximum(acc,(im>90).astype(np.uint8)*255);nn,lab=cv2.connectedComponents((acc==0).astype(np.uint8),connectivity=4);t=rg.integers(30,226,nn);t[0]=128;t[np.argmax(np.bincount(lab.ravel())[1:])+1]=128 if i<2 else 100;F.append(cv2.resize(t[lab].astype(np.uint8),(W//2,H//2),interpolation=cv2.INTER_AREA))
    for im in L:im[furo<128]=np.minimum(im[furo<128],255)
    cv2.imwrite(JOGO+'efeitos/trincas.png',np.dstack([L[2],L[1],L[0],furo]));cv2.imwrite(JOGO+'efeitos/lascas.png',np.dstack([F[2],F[1],F[0]]))
SALAS=dict(tijolo=tijolo,concreto=concreto,cortica=cortica,calendario=calendario,tensao=tensao,p5=p5)
def faltam():
    for n,f in SALAS.items():
        if not os.path.exists(TEX+n+'.png'):f()
if __name__=='__main__':
    for n in(sys.argv[1].split(',') if len(sys.argv)>1 else []):{**SALAS,'trincas':trincas,'vazios':vazios,'encara':encara}[n]()
    faltam()
