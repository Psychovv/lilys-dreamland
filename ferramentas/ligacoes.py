"""Grava as ligações da funcionária da Starlight (uma por noite), com voz sintética e som de telefone.
O texto é o do manual do vigia. Saída: jogo/sons/ligacao_N.ogg e jogo/dados/ligacoes/ligacao_N.tres (legendas).
uso: python ligacoes.py [2,5]   (sem número, refaz as cinco)
Precisa de: pip install kokoro-onnx scipy, ffmpeg, e os dois arquivos do modelo em ferramentas/saida/voz
(kokoro-v1.0.onnx e voices-v1.0.bin, de github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0)"""
import os,re,subprocess,sys
import numpy as np
from scipy.signal import butter,sosfilt,resample_poly
AQUI=os.path.dirname(os.path.abspath(__file__));JOGO=os.path.join(AQUI,'..','jogo');MODELO=os.environ.get('MODELO_VOZ',os.path.join(AQUI,'saida','voz'))
VOZ='pf_dora';SR=24000
# Como ela fala os nomes em inglês. A legenda continua com a escrita certa.
FALA={"Lily's Dreamland":"Lílis Drímilêndi","Lily's Gameland":"Lílis Guêimilêndi","Starlight":"Istarláiti","Lily":"Líli","Lola":"Lóla","Robby":"Róbi","Kiki":"Kíki","Ed":"Édi","E...":"e, "}
# Símbolos que o modelo aprendeu no lugar dos pares do espeak.
PARES={'dʒ':'ʤ','tʃ':'ʧ','eɪ':'A','aɪ':'I','aʊ':'W','ɔɪ':'Y','oʊ':'O'}
# noite: ritmo da fala, pausa entre frases, chiado da linha, distorção
JEITO={1:(1.05,.32,.010,1.6),2:(1.04,.34,.012,1.8),3:(1.01,.40,.016,2.2),4:(.95,.55,.024,2.8),5:(.92,.62,.034,3.4)}
# Uma frase por linha. Linha em branco = pausa de parágrafo. "[1.2]" no fim = pausa própria, em segundos.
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
Não sou técnico, então não vou tentar explicar algo que não conheço.

Mas trabalho para a Starlight há alguns anos e posso garantir que a empresa leva esses assuntos muito a sério.
Você talvez tenha ouvido alguma coisa sobre o que aconteceu nos Estados Unidos. [1.0]

Em 1989, um dos estabelecimentos da empresa passou por uma situação bastante complicada.
Algumas pessoas desapareceram nas dependências daquele local.
Funcionários, visitantes... [1.0]
até hoje existem questões que não foram completamente esclarecidas.
A investigação recebeu bastante atenção da imprensa e, como pode imaginar, isso prejudicou muito a imagem da empresa.

A administração não gosta muito que esse assunto seja comentado. [0.8]
E eu também não deveria estar falando sobre isso com você. [1.2]

Quando anunciaram a abertura do Lily's Gameland aqui no Brasil, muita gente acreditou que seria uma oportunidade de começar novamente.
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
Alguns registros do Lily's Gameland possuem referências a equipamentos que deveriam pertencer à antiga unidade americana.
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

def dizer(k,frase,ritmo):
    fala='Alô? Boa noite.' if frase=='Alô?' else frase
    for a,b in FALA.items():fala=re.sub(rf"\b{re.escape(a)}(?!\w)",b,fala)
    f=k.tokenizer.phonemize(re.sub('[“”]','',fala),'pt-br')
    for a,b in PARES.items():f=f.replace(a,b)
    x,_=k.create(f,voice=VOZ,speed=ritmo,is_phonemes=True)
    # tira o silêncio das pontas: quem manda nas pausas é o roteiro
    v=np.where(np.abs(x)>.012)[0];x=x[max(0,v[0]-600):v[-1]+1200].astype(float)
    if frase=="Alô?": # sozinha, a palavra ganha um sopro no fim: vem de uma frase maior, cortada na pausa
        i=min(range(int(.24*SR/ritmo),int(.46*SR/ritmo),240),key=lambda i:(x[i:i+960]**2).mean());x=x[:i+480]
    n=240 if len(x)>SR*.6 else 480;x[:n]*=np.linspace(0,1,n);x[-n:]*=np.linspace(1,0,n)
    return x/np.sqrt((x**2).mean())*.09

def legendas(frase,limite=96):
    """Quebra a frase comprida em pedaços que cabem na tela, de preferência depois de vírgula."""
    if len(frase)<=limite:return [frase]
    meio=len(frase)/2
    cortes=[m.end() for m in re.finditer(r'[,:] ',frase)] or [m.end() for m in re.finditer(' ',frase)]
    c=min(cortes,key=lambda i:abs(i-meio))
    if min(c,len(frase)-c)<len(frase)*.25:c=min((m.end() for m in re.finditer(' ',frase)),key=lambda i:abs(i-meio))
    return legendas(frase[:c].strip(),limite)+legendas(frase[c:].strip(),limite)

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

def gravar(k,noite):
    ritmo,pausa,chiado,sat=JEITO[noite];R=np.random.default_rng(noite)
    partes=[np.zeros(int(SR*.9))];t=.9;inicios=[];falas=[]
    for linha in TEXTO[noite].strip().split('\n'):
        if not linha:
            p=np.zeros(int(SR*pausa*1.1));partes.append(p);t+=len(p)/SR;continue
        m=re.match(r'(.*?)(?: \[([\d.]+)\])?$',linha);frase=m[1];p=float(m[2] or pausa)
        x=dizer(k,frase,ritmo);cada=legendas(frase);total=sum(map(len,cada));u=t
        for c in cada:inicios.append(round(u,2));falas.append(c);u+=len(x)/SR*len(c)/total
        partes+=[x,np.zeros(int(SR*p))];t+=len(x)/SR+int(SR*p)/SR
    y=telefone(np.concatenate(partes+[np.zeros(int(SR*.4))]),chiado,sat,R);y=y/np.abs(y).max()*.85
    saida=os.path.join(JOGO,'sons',f'ligacao_{noite}.ogg')
    subprocess.run(['ffmpeg','-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','4',saida],input=y.astype(np.float32).tobytes(),check=True)
    esc=lambda s:'"'+s.replace('"','\\"')+'"'
    os.makedirs(os.path.join(JOGO,'dados','ligacoes'),exist_ok=True)
    with open(os.path.join(JOGO,'dados','ligacoes',f'ligacao_{noite}.tres'),'w',encoding='utf8',newline='\n') as f:
        f.write('[gd_resource type="Resource" script_class="Ligacao" format=3]\n\n[ext_resource type="Script" path="res://dados/ligacao.gd" id="1"]\n'
            f'[ext_resource type="AudioStream" path="res://sons/ligacao_{noite}.ogg" id="2"]\n\n[resource]\nscript = ExtResource("1")\nvoz = ExtResource("2")\n'
            f'inicios = PackedFloat32Array({", ".join(map(str,inicios))})\nfalas = PackedStringArray({", ".join(map(esc,falas))})\n')
    print(f'ligacao_{noite}',round(len(y)/SR,1),'s')

if __name__=='__main__':
    from kokoro_onnx import Kokoro
    k=Kokoro(os.path.join(MODELO,'kokoro-v1.0.onnx'),os.path.join(MODELO,'voices-v1.0.bin'))
    for n in (map(int,sys.argv[1].split(',')) if len(sys.argv)>1 else TEXTO):gravar(k,n)
