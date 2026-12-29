"""Monta as ligações da funcionária da Starlight (uma por noite) a partir da voz gravada, com som de telefone.
O texto é o do manual do vigia. Saída: jogo/sons/ligacao_N.ogg e jogo/dados/ligacoes/ligacao_N.tres (legendas).
uso: python ligacoes.py [2,5]                       refaz as ligações com a voz que está em ferramentas/voz (sem número, as cinco)
     python ligacoes.py cortar gravacao.mp3 [2,5]   troca a voz: acha no arquivo as frases do TEXTO e joga fora o que não for dele
A gravação pode ter uma noite ou todas, com títulos lidos no meio, mas sem efeito de telefone.
Precisa de: pip install scipy soundfile, ffmpeg e, para cortar, faster-whisper (baixa o modelo na primeira vez)"""
import difflib,json,os,re,subprocess,sys,unicodedata
import numpy as np, soundfile
from scipy.signal import butter,sosfilt,resample_poly
AQUI=os.path.dirname(os.path.abspath(__file__));JOGO=os.path.join(AQUI,'..','jogo');VOZ=os.path.join(AQUI,'voz');SR=24000
# noite: chiado da linha, distorção. A linha piora a cada noite.
JEITO={1:(.007,1.3),2:(.008,1.4),3:(.011,1.6),4:(.015,1.8),5:(.019,2.0)}
# Uma frase por linha. Linha em branco = pausa de parágrafo. "[1.2]" no fim = pausa de pelo menos isso, em segundos.
TEXTO={1:"""
Alô? Alô, alô!
Opa! Boa noite!
Se está ouvindo esta mensagem, chegou ao seu primeiro turno.

Seja bem-vindo à equipe do Lily's Dreamland!
Meu nome é... [0.9]
bom, pode me chamar de seu contato da administração.
Vou deixar algumas gravações para ajudar durante esta primeira semana.
Não se preocupe, depois de algumas noites você pega o jeito.

Como explicaram na contratação, o estabelecimento funciona durante o dia, recebendo famílias, festas e apresentações dos nossos mascotes.
Durante a madrugada, precisamos manter tudo em ordem.
Tivemos um pequeno problema de segurança recentemente, envolvendo uma invasão durante a noite.
Por isso, a administração decidiu reforçar a vigilância.

Seu trabalho é simples: permanecer no escritório, acompanhar as câmeras e garantir que ninguém entre no estabelecimento.
Nossos animatrônicos possuem sistemas de movimentação automática.
Eles podem apresentar pequenas alterações de posicionamento durante a madrugada.

Não precisa se assustar caso encontre algum deles fora do palco.
Você tem controles de iluminação nas laterais, portas de segurança e um monitor com as câmeras.

Acompanhe o consumo de energia: o sistema não foi projetado para manter tudo ligado ao mesmo tempo.
Se encontrar algum problema, não tente consertar por conta própria.
A manutenção é responsabilidade da equipe técnica.

Sua primeira noite deve ser tranquila.
Bom trabalho!
Nos falamos amanhã.
""",2:"""
Alô! Boa noite novamente!
Já estamos na segunda noite.
Espero que tenha conseguido descansar durante o dia.
Recebi algumas informações sobre seu primeiro turno.
Parece que tudo correu bem.

Quero falar um pouco mais sobre os personagens.
Lily e Lola costumam ficar no palco principal durante as apresentações.
São nossas duas mascotes mais conhecidas e, normalmente, não se afastam muito daquela área durante o funcionamento do estabelecimento. [0.9]
Pelo menos durante o dia. [1.0]

O Robby fica na área de jogos.
Ele possui um sistema de reconhecimento visual um pouco diferente dos outros.
Aparentemente, tende a interromper seus movimentos quando está sendo observado diretamente pelas câmeras.
Se perceber que mudou de posição, fique atento ao monitoramento.

Também temos a Kiki, nossa girafa!
Ela costuma circular pelo playground e pelos corredores próximos à área recreativa.
Como deve imaginar, é um personagem bastante alto, então não deve ser difícil reconhecê-la.

Sobre o escritório: não deixe as portas fechadas sem necessidade.
A energia é limitada e precisamos que os sistemas funcionem até o final do expediente.
Se escutar algum barulho próximo às áreas de armazenamento, não precisa sair para verificar.
Existem equipamentos antigos por lá e alguns podem produzir ruídos.

A administração está realizando um levantamento desses equipamentos.
Por enquanto, não mexa em nada que encontrar fora das áreas autorizadas. [1.0]
Ah, e se encontrar um personagem que não reconhece, consulte a identificação das câmeras antes de tentar qualquer coisa.
Boa noite!
""",3:"""
Alô? [0.6]
Boa noite! Chegamos à terceira noite.
Espero que esteja se acostumando com a rotina.
Recebi um relatório sobre algumas movimentações registradas nas câmeras. [0.7]
Nada que precise gerar preocupação, naturalmente.

Quero falar sobre uma área que ainda não mencionei: o depósito.
Você provavelmente já encontrou essa câmera no monitor.
É onde ficam armazenados alguns equipamentos antigos do estabelecimento.

Entre esses equipamentos está o Ed. [0.6]
Ele é um animatrônico de uma geração anterior de mascotes.
Foi utilizado antes da implementação dos personagens atuais e acabou retirado das apresentações.
Não sei exatamente quando isso aconteceu.
Quando comecei a trabalhar aqui, ele já estava guardado. [0.9]

De qualquer maneira, ele não faz parte das atrações atuais.
Não há motivo para se preocupar com ele.

Sobre a ventilação: recebemos reclamações de ruídos próximos aos dutos durante a madrugada.
A equipe técnica acredita que seja algum problema de pressão do ar.
Se perceber movimentação nas câmeras da ventilação, acompanhe a situação e utilize os controles disponíveis.
Não tente acessar os dutos.

A administração pediu para reforçar que os animatrônicos são equipamentos de alto valor e não devem ser manipulados sem autorização.
Isso inclui os personagens que estão fora de serviço. [1.1]
Especialmente os que estão fora de serviço. [1.0]
Boa sorte esta noite.
""",4:"""
Alô? [1.5]
Boa noite.
Hoje eu gostaria de conversar um pouco sobre algumas coisas que aconteceram por aqui.
Imagino que já tenha percebido que o comportamento dos animatrônicos está ficando... [1.0]
diferente. [0.8]
Não sou técnica, então não vou tentar explicar algo que não conheço.

Mas trabalho para a Starlight há alguns anos e posso garantir que a empresa leva esses assuntos muito a sério.
Você talvez tenha ouvido alguma coisa sobre o que aconteceu nos Estados Unidos. [1.0]

Em 1989, um dos estabelecimentos da empresa passou por uma situação bastante complicada.
Algumas pessoas desapareceram nas dependências daquele local.
Funcionários, visitantes... [1.0]
até hoje existem questões que não foram completamente esclarecidas.
A investigação recebeu bastante atenção da imprensa e, como pode imaginar, isso prejudicou muito a imagem da empresa.

A administração não gosta muito que esse assunto seja comentado. [0.8]
E eu também não deveria estar falando sobre isso com você. [1.2]

Quando anunciaram a abertura do Lily's Dreamland aqui no Brasil, muita gente acreditou que seria uma oportunidade de começar novamente.
Personagens novos, equipamentos novos, uma administração diferente... [0.9]
Tudo foi planejado para deixar os acontecimentos anteriores no passado. [0.8]
Pelo menos era o que diziam. [1.2]

Sobre o Ed... [1.1]
eu sei que você está vendo ele nas câmeras.
Não deveria haver motivo para ele estar se movimentando.
Ele foi desativado há bastante tempo.
E, até onde sei, não deveria ter energia suficiente para operar. [1.2]

Não quero te deixar preocupado.
Continue seguindo os procedimentos.
Não saia do escritório e não tente verificar pessoalmente qualquer movimentação.
A equipe técnica já foi informada. [0.9]
Boa noite.
""",5:"""
Alô? [1.6]
Alô? [0.9]
Bom, boa noite.
Essa deve ser nossa última gravação programada.
Se está ouvindo isso, chegou à quinta noite.
A administração recebeu seus registros e está satisfeita com o andamento do serviço.

Recebi uma ligação hoje mais cedo.
Alguns funcionários da manutenção encontraram inconsistências nos registros de funcionamento dos animatrônicos.
Não sei exatamente o que isso significa.
O que sei é que a administração está bastante preocupada. [1.1]

Quando comecei a trabalhar na Starlight, me disseram que esses personagens eram o futuro do entretenimento.
Máquinas capazes de interagir com as crianças, reconhecer movimentos, reproduzir apresentações e adaptar seus comportamentos.
Era realmente impressionante. [0.8]
Mas acho que algumas coisas foram longe demais. [1.2]

Encontrei documentos antigos enquanto organizava os arquivos da empresa.
Alguns registros do Lily's Dreamland possuem referências a equipamentos que deveriam pertencer à antiga unidade americana.
Não sei por que esses registros estão aqui.
Também encontrei referências ao ano de 1989 e uma observação sobre o comportamento dos animatrônicos durante o período noturno. [1.1]

Vou te pedir um favor: se encontrar alguma coisa diferente nas câmeras esta noite, não tente investigar.
Não abra nenhuma sala identificada como restrita.
E, principalmente, não tente entrar no depósito.
A administração já foi informada sobre o Ed. [1.2]

Sabe o que é estranho?
Quando cheguei aqui pela primeira vez, perguntei por que aquele alce estava guardado.
Me disseram que era uma peça antiga, sem utilidade.
Mas outro dia encontrei um documento com o nome dele.
Havia uma anotação escrita à mão: [0.7]
“Não remover. [0.5]
Não transportar. [0.5]
Manter no local.” [1.0]
Não sei quem escreveu aquilo. [1.4]

Enfim... [0.8]
acho que já falei demais.
Só mais algumas horas e estará livre desse turno.
Boa sorte. [0.9]
E... se tudo der certo, espero que nunca mais precise trabalhar aqui.
"""}

def filt(x,f,t):return sosfilt(butter(3,np.array(f)/(SR/2),t,output='sos'),x)
def frases(noite):return [(m[1],float(m[2] or 0)) for m in (re.match(r'(.*?)(?: \[([\d.]+)\])?$',l) for l in TEXTO[noite].strip().split('\n') if l)]
def letras(s):return re.sub('[^a-z0-9]','',unicodedata.normalize('NFD',s.lower()).encode('ascii','ignore').decode())
def ogg(x,sr,saida,q):subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-c:a','libvorbis','-q:a',str(q),saida],input=x.astype(np.float32).tobytes(),check=True)

def legendas(frase,limite=96):
    """Quebra a frase comprida em pedaços que cabem na tela, de preferência depois de vírgula."""
    if len(frase)<=limite:return [frase]
    meio=len(frase)/2
    cortes=[m.end() for m in re.finditer(r'[,:] ',frase)] or [m.end() for m in re.finditer(' ',frase)]
    c=min(cortes,key=lambda i:abs(i-meio))
    if min(c,len(frase)-c)<len(frase)*.25:c=min((m.end() for m in re.finditer(' ',frase)),key=lambda i:abs(i-meio))
    return legendas(frase[:c].strip(),limite)+legendas(frase[c:].strip(),limite)

def volume(x,sr):
    """100 medidas por segundo."""
    h=sr//100;return np.sqrt(np.maximum(np.convolve(x**2,np.ones(h*2)/(h*2),'same')[::h],1e-12))
def silencio(e,a,b):
    """O maior silêncio entre a e b (ou, se não houver, o ponto mais baixo), em segundos. `e` vem de volume()."""
    i0=max(0,int(a*100));i1=min(len(e),int(b*100)+1);i=i0+int(e[i0:i1].argmin());lim=max(.0035,e[i]*2.5);maior=(0,i,i);q=i0
    while q<i1:
        if e[q]<lim:
            c=d=q
            while c>0 and e[c-1]<lim and q-c<300:c-=1
            while d<len(e)-1 and e[d+1]<lim and d-q<300:d+=1
            maior=max(maior,(d-c,c,d));q=d
        q+=1
    return maior[1]/100,maior[2]/100

def cortar(arquivo,noites):
    """Ouve a gravação, casa as palavras com o TEXTO e guarda cada noite limpa, com os tempos de cada frase e legenda."""
    from faster_whisper import WhisperModel
    ler=lambda sr:np.frombuffer(subprocess.run(['ffmpeg','-loglevel','error','-i',arquivo,'-f','f32le','-ac','1','-ar',str(sr),'-'],capture_output=True,check=True).stdout,np.float32)
    m=WhisperModel('deepdml/faster-whisper-large-v3-turbo-ct2',device='cpu',compute_type='int8',download_root=os.environ.get('MODELO_VOZ'))
    ditas=[(w.start,w.end,letras(w.word)) for s in m.transcribe(ler(16000),language='pt',word_timestamps=True,beam_size=2,condition_on_previous_text=False)[0] for w in s.words]
    roteiro=[(n,i,j,letras(p)) for n in noites for i,(f,_) in enumerate(frases(n)) for j,p in enumerate(f.split()) if letras(p)]
    tempo={}
    for a,b,n in difflib.SequenceMatcher(None,[d[2] for d in ditas],[r[3] for r in roteiro],autojunk=False).get_matching_blocks():
        for k in range(n):tempo[roteiro[b+k][:3]]=ditas[a+k][:2]
    sr=44100;x=ler(sr);e=volume(x,sr);os.makedirs(VOZ,exist_ok=True)
    for n in noites:
        F=frases(n);P=[sorted((j,t) for (q,i,j),t in tempo.items() if (q,i)==(n,k)) for k in range(len(F))]
        falta=[f for (f,_),p in zip(F,P) if len(p)<.6*len([w for w in f.split() if letras(w)])]
        if falta:print(f'noite {n}: não achei',falta);continue
        ini=P[0][0][1][0];fim=P[-1][-1][1][1];s=[silencio(e,ini-.45,ini+.05)]
        for a,b in zip(P,P[1:]):s.append(silencio(e,a[-1][1][1]-.12,max(b[0][1][0]+.22,b[0][1][1]-.1))) # a transcrição costuma pôr a pausa dentro da palavra seguinte
        s.append(silencio(e,fim,fim+.45));z=max(0,s[0][1]-.06);dados=[]
        for (f,_),p,a,b in zip(F,P,s,s[1:]):
            leg=[a[1]];pal=0
            for c in legendas(f)[:-1]:
                pal+=len(c.split());leg.append(next((t[0] for j,t in p if j>=pal),p[-1][1][0]))
            dados.append(dict(inicio=round(a[1]-z,2),fim=round(b[0]-z,2),legendas=[round(t-z,2) for t in leg]))
        ogg(x[int(z*sr):int((s[-1][0]+.12)*sr)],sr,os.path.join(VOZ,f'noite_{n}.ogg'),6)
        json.dump(dados,open(os.path.join(VOZ,f'noite_{n}.json'),'w'));print(f'noite {n}: {len(F)} frases, {s[-1][0]-z:.1f} s')

def telefone(x,chiado,sat,R):
    """Linha ruim de 1991: só os médios, compressão, distorção, chiado, zumbido e estalos."""
    x=filt(x,[330,3300],'band')
    e=np.sqrt(np.maximum(sosfilt(butter(1,8/(SR/2),output='sos'),x**2),1e-7));x=x*(.09/np.maximum(e,.03))**.5
    x=np.tanh(x*sat*3)/np.tanh(sat*3*.35)*.35
    n=len(x);t=np.arange(n)/SR
    onda=1+.45*np.sin(2*np.pi*.11*t)+.3*np.sin(2*np.pi*.37*t+1)
    x=x+filt(R.standard_normal(n),[300,3400],'band')*chiado*onda+chiado*.35*np.sin(2*np.pi*120*t)
    for i in R.integers(0,n-400,int(n/SR*chiado*22)):x[i:i+400]+=R.standard_normal(400)*np.exp(-np.arange(400)/60)*chiado*6
    return filt(x,[260,3600],'band')

def gravar(noite):
    chiado,sat=JEITO[noite];R=np.random.default_rng(noite);x,sr=soundfile.read(os.path.join(VOZ,f'noite_{noite}.ogg'));x=resample_poly(x,80,147) if sr==44100 else resample_poly(x,SR,sr)
    D=json.load(open(os.path.join(VOZ,f'noite_{noite}.json')));F=frases(noite);T=lambda t:int(t*SR);alto=[np.sqrt((x[T(d['inicio']):T(d['fim'])]**2).mean()) for d in D];media=np.median(alto)
    partes=[np.zeros(T(.9))];t=.9;inicios=[];falas=[]
    for i,(d,(f,pausa)) in enumerate(zip(D,F)):
        # o ar em volta da frase vai junto: metade do silêncio de cada lado
        a=(D[i-1]['fim']+d['inicio'])/2 if i else max(0,d['inicio']-.05);b=(d['fim']+D[i+1]['inicio'])/2 if i+1<len(D) else d['fim']+.1
        y=x[T(a):T(b)]*(.09/media)*(media/alto[i])**.55;n=120;y[:n]*=np.linspace(0,1,n);y[-n:]*=np.linspace(1,0,n)
        inicios+=[round(t+l-a,2) for l in d['legendas']];falas+=legendas(f)
        resto=max(0,pausa-(D[i+1]['inicio']-d['fim'])) if i+1<len(D) else 0
        partes+=[y,np.zeros(T(resto))];t+=(len(y)+T(resto))/SR
    y=telefone(np.concatenate(partes+[np.zeros(T(.4))]),chiado,sat,R);y=y/np.abs(y).max()*.85
    ogg(y,SR,os.path.join(JOGO,'sons',f'ligacao_{noite}.ogg'),4)
    esc=lambda s:'"'+s.replace('"','\\"')+'"'
    os.makedirs(os.path.join(JOGO,'dados','ligacoes'),exist_ok=True)
    with open(os.path.join(JOGO,'dados','ligacoes',f'ligacao_{noite}.tres'),'w',encoding='utf8',newline='\n') as f:
        f.write('[gd_resource type="Resource" script_class="Ligacao" format=3]\n\n[ext_resource type="Script" path="res://dados/ligacao.gd" id="1"]\n'
            f'[ext_resource type="AudioStream" path="res://sons/ligacao_{noite}.ogg" id="2"]\n\n[resource]\nscript = ExtResource("1")\nvoz = ExtResource("2")\n'
            f'inicios = PackedFloat32Array({", ".join(map(str,inicios))})\nfalas = PackedStringArray({", ".join(map(esc,falas))})\n')
    print(f'ligacao_{noite}',round(len(y)/SR,1),'s')

if __name__=='__main__':
    a=sys.argv[1:];num=lambda i:list(map(int,a[i].split(','))) if len(a)>i else list(TEXTO)
    if a[:1]==['cortar']:cortar(a[1],num(2));a=a[2:]
    for n in num(0):gravar(n)
