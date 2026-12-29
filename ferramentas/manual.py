"""Monta as páginas 13 a 16 do manual (sistemas novos, coruja, mapa e anotações) com o papel, a polaroid e o bilhete das outras.
As demais são artes prontas, em jogo/ui/manual/paginas. Para mudar um texto, mexa em PAGINAS e rode: python manual.py"""
import os,math,warnings
import numpy as np,cv2
from PIL import Image,ImageDraw,ImageFont
AQUI=os.path.dirname(os.path.abspath(__file__));PAG=os.path.join(AQUI,'..','jogo','ui','manual','paginas','');RET=os.path.join(AQUI,'..','jogo','ui','personalizada','retratos','')
L,A=1241,1755;VERM=(196,6,10);TINTA=(28,18,14)
le=lambda n:np.asarray(Image.open(PAG+f'{n:02d}.webp').convert('RGB'))
fonte=lambda n,t:ImageFont.truetype(os.path.join(AQUI,'fontes',n+'.ttf'),t)
# o que tapa o papel em cada página pronta
TAPA={2:[(100,880,1130,1210)],4:[(800,620,L,1400)],6:[(180,880,1140,1210)],8:[(730,400,L,1230),(80,1420,900,1700)],10:[(730,400,L,1230),(80,1420,900,1700)],12:[(230,1420,1060,1700)],18:[(80,130,1160,1740)],20:[(360,1170,960,1710)],
      3:[(440,1440,L,A)],5:[],7:[(720,400,L,1230),(80,1420,900,1700)],9:[(720,400,L,1230),(80,1420,900,1700)],11:[(720,400,L,1230),(80,1420,900,1700)],17:[(110,910,L,1680)],19:[(80,130,L,1740)],21:[(140,630,1140,1520)]}
def papel(par):
    """o papel limpo: em cada ponto, a mediana das páginas em que não há nada escrito ali. O que sobrar vem do resto da linha da pauta"""
    N=[n for n in TAPA if n%2==par];P=np.stack([le(n) for n in N]).astype(np.float32);k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(21,21))
    for i,n in enumerate(N):
        a=P[i];m=(a.mean(-1)<158)|(a[...,0]-a[...,1]>52)|(a[...,0]-a[...,2]>80);m=cv2.dilate(m.astype(np.uint8),k)>0
        for x0,y0,x1,y1 in TAPA[n]:m[y0:y1,x0:x1]=True
        P[i][m]=np.nan
    with warnings.catch_warnings():
        warnings.simplefilter('ignore');o=np.nanmedian(P,0);n=(~np.isnan(P[...,0])).sum(0)
    ok=n>1;ok=cv2.erode(ok.astype(np.uint8),np.ones((5,5),np.uint8))>0;ok[:,:60]|=n[:,:60]>0;ok[:40]|=n[:40]>0;ok[-60:]|=n[-60:]>0
    v=ok.astype(np.float32);o=np.nan_to_num(o).astype(np.float32);g=lambda a:cv2.GaussianBlur(a,(0,0),28)
    baixo=g(o*v[...,None])/np.maximum(g(v),1e-4)[...,None];r=np.where(ok[...,None],o-baixo,np.nan)
    with warnings.catch_warnings():
        warnings.simplefilter('ignore');linha=np.nan_to_num(np.nanmedian(r,1))[:,None]
    k=cv2.GaussianBlur(v,(0,0),2)[...,None]*v[...,None];grao=np.random.default_rng(1).normal(0,1.6,o.shape[:2]+(1,))
    return (o*k+(baixo+linha+grao)*(1-k)).clip(0,255).astype(np.uint8)
def recorte(pag,fundo,x0,y0,x1,y1,cor=None):
    """tira um objeto da página: o que difere do papel, com a sombra"""
    a=le(pag)[y0:y1,x0:x1];d=np.abs(a.astype(int)-fundo[y0:y1,x0:x1]).max(-1)
    m=(cor(a.astype(int)) if cor else d>14).astype(np.uint8);m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8));n,r,s,_=cv2.connectedComponentsWithStats(m);g=(r==1+np.argmax(s[1:,4])).astype(np.uint8)
    c,_=cv2.findContours(g,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE);g[:]=0;cv2.drawContours(g,[max(c,key=cv2.contourArea)],-1,255,-1);return a.copy(),cv2.GaussianBlur(g,(0,0),.8)
def cola(im,peca,m,x,y):
    h,w=m.shape;a=np.asarray(im).copy();k=(m/255.)[...,None];a[y:y+h,x:x+w]=a[y:y+h,x:x+w]*(1-k)+peca*k;return Image.fromarray(a)
def titulo(im,xy,t,tam=116,cor=VERM,e=1):ImageDraw.Draw(im).text(xy,t,font=fonte('allison-400',tam),fill=cor,anchor='ls',stroke_width=e,stroke_fill=cor)
def texto(im,x,y,larg,t,tam=41,passo=70,marca=False):
    """parágrafos justificados, com **negrito** no começo. Devolve onde parou"""
    d=ImageDraw.Draw(im);f={0:fonte('alegreya-400',tam),1:fonte('alegreya-700',tam)}
    for par in t:
        x0=x+(44 if marca else 0)
        if marca:d.ellipse((x+8,y-20,x+20,y-8),fill=TINTA)
        P=[];b=0
        for i,q in enumerate(par.split('**')):P+=[(w,i%2) for w in q.split()]
        ls=[[]];we=lambda w:f[w[1]].getlength(w[0]);esp=f[0].getlength(' ')*1.15;lg=larg-(x0-x)
        for w in P:
            if ls[-1] and sum(map(we,ls[-1]))+esp*len(ls[-1])+we(w)>lg:ls.append([])
            ls[-1].append(w)
        for i,l in enumerate(ls):
            s=(lg-sum(map(we,l)))/(len(l)-1) if i<len(ls)-1 and len(l)>1 and not marca else esp;cx=x0
            for w in l:d.text((cx,y),w[0],font=f[w[1]],fill=TINTA,anchor='ls');cx+=we(w)+s
            y+=passo
    return y
def bilhete(im,fundo,par,x,y,linhas,tam=74,cor=(24,20,20),bolas=None):
    a,m=recorte(10 if par==0 else 9,fundo,60,1420,900,1700,lambda a:a[...,0]-a[...,2]>95)
    r=(a[...,1].astype(int)<150)&(a[...,0]>120);r=cv2.dilate(r.astype(np.uint8),np.ones((9,9)))>0;a[r]=(254,236,122)
    im=cola(im,a,m,x,y);d=ImageDraw.Draw(im);f=fonte('allison-400',tam)
    if bolas is None:
        for i,l in enumerate(linhas):d.text((x+400,y+118+i*68-(len(linhas)-1)*10),l,font=f,fill=cor,anchor='ms',stroke_width=1,stroke_fill=cor)
    else:
        titulo(im,(x+70,y+108),linhas[0],82,VERM,1);b,_=recorte(11,papel_[1],60,1420,900,1700,lambda a:a[...,0]-a[...,2]>95);c=b[125:235,90:480];k=(c[...,1].astype(int)<150);z=np.asarray(im).copy();v=z[y+125:y+235,x+90:x+480];v[k]=c[k];im=Image.fromarray(z)
    return im
def foto_coruja(w,h):
    """a única foto dela: escura, granulada e torta"""
    rg=np.random.default_rng(3);r=Image.open(RET+'coruja.webp').convert('RGBA');e=h*1.02/r.height;r=r.resize((int(r.width*e),int(r.height*e)),Image.LANCZOS);yy,xx=np.mgrid[0:h,0:w]
    b=np.array([58,20,22])*(1.1-.9*np.hypot((xx-w/2)/w,(yy-h*.4)/h))[...,None].clip(.1,1);o=Image.fromarray(b.clip(0,255).astype(np.uint8));o.paste(r,((w-r.width)//2,int(h*.04)),r)
    a=np.asarray(o,np.float32);a=cv2.GaussianBlur(a,(0,0),1.1);a=(a*1.45+6)*(1-.45*np.hypot((xx-w/2)/w,(yy-h/2)/h))[...,None]*np.array([1.05,.98,.88]);return (a+rg.normal(0,13,(h,w,1))).clip(0,255).astype(np.uint8)
def polaroid(im,fundo):
    a,_=recorte(10,fundo,700,390,L,1235);m=np.zeros(a.shape[:2],np.uint8);cv2.fillPoly(m,[np.int32([(84,78),(160,76),(162,38),(480,62),(474,96),(530,98),(505,812),(54,794)])],255);m=cv2.GaussianBlur(m,(0,0),3);q=a.copy();x0,y0=700,390;f=foto_coruja(400,570);P=np.float32([(102,100),(508,120),(480,687),(75,671)]);M=cv2.getPerspectiveTransform(np.float32([(0,0),(400,0),(400,570),(0,570)]),P)
    w=cv2.warpPerspective(f,M,(a.shape[1],a.shape[0]),flags=cv2.INTER_AREA);k=cv2.warpPerspective(np.full((570,400),255,np.uint8),M,(a.shape[1],a.shape[0]));a[k>127]=w[k>127]
    t=np.zeros(m.shape,np.uint8);cv2.fillPoly(t,[np.int32([(160,30),(478,53),(464,121),(155,97)])],255);a[t>0]=q[t>0];return cola(im,a,m,x0,y0)
MAPA={5:(.338,.003,.660,.297),11:(.865,.304,.133,.540),1:(0,.485,.106,.247),2:(.106,.432,.396,.412),8:(.106,.849,.396,.151),3:(.505,.741,.356,.103),12:(.505,.849,.356,.151),9:(.505,.435,.242,.304),4:(.505,.304,.356,.126),10:(.106,.210,.231,.220),7:(.340,.210,.162,.220)}
NOMES=['Palco','Salão','Corredor esquerdo','Corredor direito','Oficina','Ventilação','Depósito','Sala de jogos','Playground','Cozinha','Corredor dos fundos','Sala de festas']
def risco(im,P,cor,e=5,sem=1,treme=2.2):
    """linha de caneta, com a mão tremendo"""
    rg=np.random.default_rng(sem);q=[]
    for a,b in zip(P,P[1:]):
        n=max(2,int(math.dist(a,b)/26));q+=[(a[0]+(b[0]-a[0])*i/n+rg.normal()*treme*.5,a[1]+(b[1]-a[1])*i/n+rg.normal()*treme*.5) for i in range(n)]
    q.append(P[-1]);a=np.asarray(im).copy();cv2.polylines(a,[np.int32(np.array(q)*16)],False,cor,e,cv2.LINE_AA,4);return Image.fromarray(a)
def mapa(im,x,y,w,h):
    c={}
    for n,(a,b,l,t) in MAPA.items():
        x0,y0,x1,y1=x+a*w+3,y+b*h+3,x+(a+l)*w-3,y+(b+t)*h-3;xa,ya=x+.502*w+3,y+.210*h-3 # a oficina contorna o depósito
        im=risco(im,[(x0,y0),(x1,y0),(x1,y1),(xa,y1),(xa,ya),(x0,ya),(x0,y0)] if n==5 else [(x0,y0),(x1,y0),(x1,y1),(x0,y1),(x0,y0)],TINTA,4,n);c[n]=((x0+x1)/2,(y0+y1)/2)
    x0,y0,x1,y1=x+.753*w+3,y+.435*h+3,x+.861*w-3,y+.739*h-3;im=risco(im,[(x0,y0),(x1,y0),(x1,y1),(x0,y1),(x0,y0)],TINTA,7,99);voce=((x0+x1)/2,(y0+y1)/2)
    im=risco(im,[(x+.512*w,y+.60*h),(x+.745*w,y+.60*h)],(120,110,104),4,6);c[6]=(x+.565*w,y+.665*h);c[9]=(x+.60*w,y+.50*h);c[5]=(x+.86*w,y+.12*h);c[11]=(c[11][0],y+.77*h)
    d=ImageDraw.Draw(im);f=fonte('alegreya-700',44)
    for n,p in c.items():d.text(p,str(n),font=f,fill=TINTA,anchor='mm')
    titulo(im,(voce[0]-38,voce[1]+14),'você',62,TINTA,1)
    # o caminho dela, em vermelho: cozinha, oficina, fundos, vidro
    R=[(c[10][0]+34,c[10][1]-26),(x+.335*w,y+.225*h),(x+.42*w,y+.15*h),(x+.70*w,y+.15*h),(x+.93*w,y+.24*h),(x+.935*w,y+.55*h),(x+.872*w,y+.585*h)];im=risco(im,R,VERM,7,5,4);p=R[-1];return risco(im,[(p[0]+32,p[1]-30),(p[0]-4,p[1]),(p[0]+34,p[1]+24)],VERM,7,8)
def p13(im,f):
    titulo(im,(76,128),'O que o folheto não explica')
    texto(im,80,212,1100,['**Áudio das salas:** Cada câmera tem um alto-falante que toca uma cantiga. Gasta energia e leva oito segundos para voltar. Na terceira vez seguida no mesmo lugar, já não engana ninguém.',
        '**Vidraça:** Atrás da sua cadeira há um vidro para o corredor dos fundos. Vire-se de vez em quando. Unhas no vidro não são o vento.',
        '**Disjuntor:** Da segunda noite em diante ele cai sozinho. Portas, luzes e grade travam como estavam. A chave fica na parede de trás: vire-se e religue.',
        '**Ar:** Com a grade fechada, o ar acaba em uns vinte segundos. Se a vista embaçar, abra antes que ela abra sozinha.',
        '**Luz fraca:** Porta fechada e lâmpada do corredor falhando: ainda tem alguém ali. Espere para abrir.',
        '**Passos:** São todos iguais. Dizem que alguém andou. Não dizem quem, nem para onde.'],passo=70)
    return bilhete(im,f,1,300,1455,['Escutar não basta.','Vá olhar.'])
def p14(im,f):
    titulo(im,(76,128),'Fora da lista:',92);titulo(im,(76,262),'A Coruja',150,e=2);im=polaroid(im,f)
    texto(im,86,400,630,['**Local:** oficina. Função: nenhuma registrada. Ela contava histórias na hora de dormir. O cartaz dela ainda está nos fundos, com o nome e a cara raspados. A empresa diz que nunca existiu. Acorda na terceira noite e se arrasta pelos fundos até o vidro atrás de você.',
        '**Mecânica:** porta não segura. Ela segue a cantiga: toque o áudio na sala vizinha de onde ela está. No vidro, use a câmera 11. Encarar faz ela demorar mais. Na terceira pancada, o vidro quebra.'],passo=70)
    return bilhete(im,f,0,60,1420,['Ameaça estimada: Muito alta'],bolas=4)
def p15(im,f):
    titulo(im,(76,128),'Mapa das câmeras');im=mapa(im,96,190,1070,640);d=ImageDraw.Draw(im);b=fonte('alegreya-700',40);r=fonte('alegreya-400',40)
    for i,n in enumerate(NOMES):
        x=100+(i//6)*560;y=930+(i%6)*62;d.text((x+48,y),str(i+1),font=b,fill=TINTA,anchor='rs');d.text((x+66,y),n,font=r,fill=TINTA,anchor='ls')
    texto(im,84,1330,1100,['**Em vermelho, o caminho da Coruja.** Ela só escuta a sala vizinha. Puxe uma sala por vez: 11, depois 5, depois 10.'],passo=62)
    return bilhete(im,f,1,300,1455,['Errou a sala? Então você','acabou de chamar ela.'])
def p16(im,f):
    titulo(im,(76,128),'O que eu aprendi olhando')
    texto(im,84,232,1100,['**Lily:** na grade, só dá para ver os olhos. Procure por eles.','**Lola:** também gosta da cantiga. Cuidado com o lado para onde você chama.','**Kiki:** vem sempre pela direita. Pelo menos nisso ela é honesta.',
        '**Robby:** tem dois caminhos para a esquerda, pelo salão ou pela sala de festas. Olhe a câmera 12.','**Ed:** a corrida dele é o único som que tem lado. Ouviu, feche a porta direita. Não pense.',
        '**Câmera sem sinal:** a Coruja está passando por ali.','**Relatório:** depois das seis, a empresa dá uma nota para o seu turno. Ninguém nunca me disse para quê.'],passo=70,marca=True)
    titulo(im,(76,1096),'Painel do escritório');d=ImageDraw.Draw(im);b=fonte('alegreya-700',41);r=fonte('alegreya-400',41)
    for i,(k,v) in enumerate([('S','vira de costas'),('C','religa o disjuntor'),('R','toca o áudio'),('W','grade'),('Q / E','portas'),('A / D','luzes'),('Espaço','câmeras'),('F','desliga o telefone')]):
        x=100+(i//4)*560;y=1182+(i%4)*62;d.text((x,y),k,font=b,fill=TINTA,anchor='ls');d.text((x+(60 if i<4 else 150),y),v,font=r,fill=TINTA,anchor='ls')
    return bilhete(im,f,0,330,1430,['Os cartazes mudam sozinhos.','Não sou eu.'])
PAGINAS={13:p13,14:p14,15:p15,16:p16}
if __name__=='__main__':
    papel_=[papel(0),papel(1)]
    for n,f in PAGINAS.items():f(Image.fromarray(papel_[n%2]),papel_[n%2]).save(PAG+f'{n}.webp',quality=88,method=6);print(n,flush=True)
