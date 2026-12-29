# Lily's Dreamland

Fangame gratuito e não oficial, inspirado em Five Nights at Freddy's. Você cuida de uma pizzaria de madrugada e precisa aguentar até as 6h.

Feito em **Godot 4.7.2** com GDScript. Roda no Windows e no Android.

| | |
| --- | --- |
| ![Menu](docs/menu.jpg) | ![Escritório com a Lola na porta](docs/escritorio.jpg) |
| ![Câmera do salão](docs/cameras.jpg) | ![Susto da Lily](docs/susto.jpg) |
| ![Coruja saindo da passagem da oficina](docs/coruja.jpg) | ![Robby na sala de jogos](docs/sala_jogos.jpg) |
| ![Kiki na câmera do playground](docs/playground.jpg) | ![Lola na câmera da cozinha](docs/cozinha.jpg) |
| ![Coruja atrás do vidro trincado](docs/vidro.jpg) | ![Coruja no corredor dos fundos](docs/corredor_fundos.jpg) |
| ![Robby na sala de festas](docs/festas.jpg) | ![Coruja respirando no vidro](docs/bafo.jpg) |
| ![Manual de sobrevivência](docs/manual.jpg) | ![Ligação com legenda](docs/ligacao.jpg) |

## Abrir e jogar

1. Baixe o [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (versão padrão, sem .NET).
2. No Godot, clique em **Importar** e escolha `jogo/project.godot`.
3. Aperte **F5**.

| Tecla | O que faz |
| --- | --- |
| Mouse | Vira a cabeça |
| Q / E | Porta esquerda / direita |
| A / D | Luz esquerda / direita |
| W | Grade da ventilação |
| S, ou subir o mouse pela barra Virar | Vira de costas, para o vidro de trás, e volta |
| Espaço, ou subir o mouse pela barra Câmeras | Abre e fecha as câmeras |
| 1 a 9, 0, - e = | Troca de câmera (0 é a câmera 10, - é a 11 e = é a 12) |
| R | Toca o áudio na câmera aberta |
| C | Religa o disjuntor, de costas |
| Arrastar, A / D ou setas | Vira a câmera de lado |
| F | Desliga o telefone |
| Esc | Pausa |

As barras também funcionam com clique. Para só clicar, desligue "Abrir câmeras sem clicar" nas opções.

No celular, use os botões e arraste para virar a cabeça. Funciona deitado ou em pé.

## Depois da noite 5

Ao passar da noite 5, o vigia recebe o envelope de agradecimento da Starlight, com uma música. A carta fica 5 segundos em tela cheia (Esc pula) e depois vêm os botões. Ao vencer a noite personalizada, em qualquer nível, chega o comunicado de desligamento. As imagens e as músicas ficam em `jogo/ui/resultado/` (`carta.webp` e `desligamento.webp`) e em `ferramentas/sons.py`.

Quem passa da noite 5 também ganha dois itens no menu:

- **Noite personalizada**: escolha o nível de cada personagem, de 0 (fora) a 20, ou use os atalhos. Segurar o + ou o − corre os números. O jogo guarda os níveis e a maior dificuldade vencida, e vencer com todos no 20 dá mais uma estrela no menu. Sem energia, a Lily vem mesmo no 0.
- **Desafios** da noite personalizada: bateria velha (começa com 92% de energia), fiação ruim (o disjuntor cai 4 vezes) e alto-falante gasto (o áudio demora 12 segundos para voltar).
- **Extras**: os bonecos de perto. Arraste para girar, use a roda do mouse ou dois dedos para aproximar, troque a pose, ouça o som de cada um e veja os sustos (a Lily tem dois).

| | |
| --- | --- |
| ![Noite personalizada](docs/personalizada.jpg) | ![Extras](docs/extras.jpg) |

## História e ligações

O **Manual**, no menu, é o Manual de Sobrevivência do vigia, com 21 páginas para folhear. Toque em uma página para aproximar.

No começo de cada noite uma funcionária da Starlight Attractions telefona e deixa uma gravação, com legenda. São cinco, com o texto do manual. Dá para desligar no botão ou na tecla F. Os recados da noite aparecem depois da ligação.

## Como o jogo dá as pistas

O jogo não escreve na tela o que está acontecendo. Quem quer saber, olha:

- **Passos**: o som é igual para todos, sem lado e sem distância, chegando ou indo embora. Só diz que alguém andou.
- **Luz do corredor**: com a porta aberta, mostra quem está lá. Com a porta fechada, a lâmpada fica fraca e falhando se ainda tem alguém do outro lado.
- **Metal**: a Lily se mexeu na ventilação, para mais perto ou para mais longe. Na grade, só dá para ver os olhos dela.
- **Ar**: com a grade fechada o ar acaba em 22 segundos. A vista embaça e, no fim, a grade abre sozinha.
- **Vidro de trás**: unhas no vidro são a coruja. Três pancadas e ele quebra. As trincas ficam até o fim da noite.
- **Áudio**: toca uma cantiga no alto-falante da câmera aberta e puxa a coruja, se ela estiver na sala vizinha. Gasta 1% de energia, leva 8 segundos para recarregar e falha na terceira vez seguida no mesmo lugar. Encarar ela pelo vidro faz ela demorar mais para bater.

Outras coisas que acontecem na noite:

- **Disjuntor**: da noite 2 em diante ele cai sozinho, uma ou duas vezes por noite, com um estalo e o escuro. Portas, luzes e grade ficam travadas como estavam até alguém virar de costas e religar. Nunca cai com alguém na entrada.
- **Cartazes**: os do escritório às vezes mudam quando ninguém está olhando.
- **Relatório**: depois das 6h a Starlight mostra os números do turno e dá uma nota.

O Ed é a exceção das pistas: a corrida dele tem som próprio e lado, porque quase não dá tempo de reagir.

## Personagens

| Nome | Animal | Como ataca |
| --- | --- | --- |
| Lily | Gata | Sai do palco e rasteja pela ventilação. Vem também quando a energia acaba. |
| Lola | Coelha | Sai do palco, às vezes passa na cozinha e vem pelo corredor e porta da esquerda. Gosta da cantiga: o áudio na sala vizinha chama ela também. |
| Kiki | Girafa | Sai do playground e vem pelo corredor e porta da direita. |
| Ed | Alce | Fica no depósito e corre pelo corredor direito se ninguém olhar a câmera 7. |
| Robby | Cachorro | Começa na sala de jogos e vem pela esquerda, pelo salão ou pela sala de festas. Só anda quando ninguém está olhando. |
| (sem nome) | Coruja | Fica na oficina, câmera 5, onde toca uma cantiga de ninar, e vai saindo do escuro em quatro estágios. Olhar atrasa, mas não segura. Depois se arrasta pelo corredor dos fundos até o vidro atrás do jogador. Porta não resolve: só o áudio leva ela embora, uma sala por vez, até a cozinha. Enquanto se arrasta, a câmera dali fica sem sinal. |

Quem entra em cada noite: Lola e Kiki na 1, Robby na 2, Lily, Ed e a coruja na 3 (ela só acorda às 2h). A noite dura 6 minutos. Sem energia, a Lily ataca em qualquer noite.

## Mapa

| Câmera | Sala | Quem começa lá |
| --- | --- | --- |
| 1 | Palco | Lily e Lola |
| 2 | Salão | |
| 3 | Corredor esquerdo | |
| 4 | Corredor direito | |
| 5 | Oficina | Coruja |
| 6 | Ventilação | |
| 7 | Depósito | Ed |
| 8 | Sala de jogos | Robby |
| 9 | Playground | Kiki |
| 10 | Cozinha | |
| 11 | Corredor dos fundos, atrás do escritório | |
| 12 | Sala de festas | |

## Onde mexer

| Quero mudar... | Arquivo |
| --- | --- |
| Dificuldade e recados de uma noite | `jogo/dados/noites/noite_N.tres` |
| Noite personalizada: força do Ed e da coruja (`ESCALA`), energia no nível alto (`GASTO_MINIMO`) e o atalho da noite 5 | `jogo/dados/noite_config.gd` |
| Outros atalhos da noite personalizada (`PRONTOS`) | `jogo/ui/personalizada/personalizada.gd` |
| Nome em caracteres quebrados: quem tem (`nome_ilegivel`, na ficha) e quais caracteres | `jogo/dados/personagens/*.tres` e `jogo/ui/nome.gd` |
| Poses, zoom e botões dos extras | `jogo/ui/extras/extras.gd` |
| Animal, estreia e som de cada um nos extras | `jogo/dados/personagens/*.tres` |
| Falas das ligações, voz, ritmo e chiado | `ferramentas/ligacoes.py` (veja abaixo) |
| Páginas do manual | `jogo/ui/manual/paginas/*.webp` |
| Nome, descrição e dica de um personagem | `jogo/dados/personagens/*.tres` |
| Posição de cada personagem no mapa | `jogo/dados/lugares.gd` |
| Outro jeito de aparecer no mesmo lugar | repita o lugar com `.b`, `.c`... em `jogo/dados/lugares.gd` e em `jogo/personagens/poses.gd`. A noite sorteia um a cada visita, e ele fica assim até sair do lugar |
| Pose, luz e cara de cada um em cada lugar | `jogo/personagens/poses.gd` |
| Barulhos de fundo: quais tocam e o volume de cada um (`FUNDO`), e de quanto em quanto tempo (`_animar_fundo`) | `jogo/noite/noite.gd` |
| Quanto o jogo é mais baixo que o grito do susto (`JOGO_DB`) | `jogo/nucleo/som.gd` |
| Susto de cada um: entrada, duração, mandíbula, sacudida (o grito está em `ferramentas/sons.py`) | `jogo/personagens/sustos.gd` |
| Luz, volume do grito e borrão de movimento do susto | `jogo/noite/susto.gd` |
| Som de quando a luz pega alguém na porta (`flagra`) | `_luz` em `jogo/noite/noite.gd` |
| Tamanho do corpo e da cabeça, cor gasta e rasgos de cada um (esvazie para voltar ao modelo original) | `jogo/personagens/corpos.gd` |
| Cor e tamanho da íris | cenas em `jogo/personagens/*.tscn` |
| Chance de os olhos virarem dois pontos brancos nas câmeras | `CHANCE_OCO` em `jogo/noite/noite.gd` |
| Tremedeira: quem treme e onde (`TREMEM`), a pose do tranco (`tranco`) e o ritmo (`_trancar`) | `jogo/noite/noite.gd`, `jogo/personagens/poses.gd` e `animatronico.gd` |
| Expressões do rosto | `jogo/personagens/expressoes.gd` |
| Desenho do mapa e botões das câmeras | `jogo/ui/hud/mapa.gd` |
| Caminho, desvio e velocidade de cada um | `jogo/noite/noite.tscn`, nós dentro de `Turno` |
| Tempo mínimo em cada lugar | `permanencia` (noite 5) e `sossego` (a mais por noite antes dela) em `jogo/ia/ia_rota.gd` |
| Quantas vezes o disjuntor cai | `quedas` em `jogo/dados/noites/noite_N.tres` |
| Desafios da noite personalizada | `DESAFIOS` e `dos_niveis` em `jogo/dados/noite_config.gd` |
| Chance de um cartaz do escritório mudar (`CHANCE_CARTAZ`) | `jogo/noite/noite.gd` |
| Segredos da noite: chances (`CHANCE_…`), quantos apertos, notas, caminho da pelúcia | `jogo/noite/segredos.gd` (tem spoiler) |
| Feixes de luz das lâmpadas e poeira no ar (`feixes` e `poeira`, em cada sala) | `jogo/salas/sala.gd` |
| Relevo das paredes, brilho, reflexo e poças do piso (`relevo`, `brilho`, `reflexo` e `pocas`, em cada sala; 0 desliga) | `jogo/salas/sala.gd` |
| Duração da hora e gasto de energia | `jogo/noite/noite.tscn`, nó `Turno` |
| Cores e fontes da interface | `jogo/ui/tema.tres` |
| Claridade das salas | `jogo/salas/*.tscn`, propriedades `exposicao` e `contraste` |
| Filtro da imagem (cor, grão, sombras, curvatura) | `jogo/efeitos/pos.gdshader` |
| Escuridão, borrão e estática das câmeras | `escuridao`, `teto`, `lente` e `estatica` em `jogo/efeitos/pos.gdshader` |
| Luz dos bonecos nas câmeras | `LUZ_CAMERA`, `LUZ_COLADO` e `FOCO_CAMERA` em `jogo/personagens/poses.gd` |
| Sujeira e sombra das dobras dos bonecos | `jogo/efeitos/boneco.gdshader` |
| Quanto cada câmera vira | `jogo/salas/*.tscn`, propriedade `vira` (graus para a esquerda e para a direita) |
| Estágios da coruja | `ESTAGIOS` em `jogo/ia/ia_espreita.gd` |
| Caminho da coruja, tempo em cada parada e pancadas que o vidro aguenta | `ROTA`, `parada`, `paciencia`, `TRINCAS` em `jogo/ia/ia_espreita.gd` |
| Preço, recarga e repetições do áudio, e tempo de ar | `custo_audio`, `recarga_audio`, `repeticoes`, `folego` e `respiro` no nó `Turno` |
| Hora em que a coruja acorda | `coruja_acorda` em `jogo/dados/noites/noite_N.tres` |
| Volume da cantiga da coruja | `_animar_cantiga` em `jogo/noite/noite.gd` |
| Nitidez do 3D | `LINHAS_3D` em `jogo/nucleo/tela.gd` |

Os `.tres` e `.tscn` abrem no inspetor do Godot, sem precisar programar.

## Organização

```
jogo/             projeto do Godot
  nucleo/         salvamento, sons e troca de telas
  dados/          fichas dos personagens e das noites, e posições no mapa
  personagens/    modelos 3D, boneco articulado e poses
  ia/             comportamento: ia.gd (base), ia_rota.gd, ia_corredor.gd, ia_espreita.gd
  noite/          turno.gd (regras), noite.gd (imagem e som), segredos.gd, susto.gd
  salas/          as 12 salas em 3D e o fundo do escritório, com luz pré-calculada
  ui/             menu, HUD, manual, opções, noite personalizada, extras e telas de fim
  efeitos/        shaders
  testes/         simulador de partidas e fotos automáticas
ferramentas/      scripts Python que geram modelos, salas, luzes e sons
arte/             desenho original, recortes e versões guardadas
```

`turno.gd` guarda só as regras e avisa o que aconteceu por sinais. `noite.gd` ouve e mostra. Para mudar o jogo, comece pelo primeiro; para mudar a aparência, pelo segundo.

## Testar

```bash
# joga 30 partidas de cada noite, sem imagem, e mostra a dificuldade
godot --headless --path jogo --scene res://testes/simular.tscn -- 30

# conta quantas vezes por noite cada um chega na porta: rode antes e depois de mexer em alguém
godot --headless --path jogo --scene res://testes/equilibrio.tscn -- 60

# confere se alguém atravessa porta ou grade fechada e se dois ocupam o mesmo corredor ou porta
godot --headless --path jogo --scene res://testes/sobrepor.tscn

# percorre menu, noite, derrota e vitória com cliques de verdade
godot --headless --path jogo --fixed-fps 60 --scene res://testes/fluxo.tscn

# salva fotos das telas em /tmp (noite, cameras, menu, manual, ligacao, susto ou apagao)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- noite /tmp

# a luz fraca com alguém atrás da porta, o ar abafado e a Lily na grade
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- sinais /tmp

# menu liberado, noite personalizada e extras (aceita em_pe no fim)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- personalizada /tmp
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- extras /tmp lily,ed

# refaz os retratos da noite personalizada, depois de mudar a forma de alguém
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- retratos "$PWD/jogo/ui/personalizada/retratos" lily

# cada câmera virada até o fim dos dois lados (aceita nomes de salas)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- virar /tmp
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- cenario /tmp salao,corredor_e   # cenário vazio (com "cru", sem o filtro)

# cada personagem em cada lugar do mapa, sozinho e sem a interface (aceita nomes e lugares)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- lugares /tmp lola,ed
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- segredos /tmp nariz,pelucia   # os easter eggs

# o susto quadro a quadro (lily2 é o segundo da Lily)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- serie /tmp kiki,lily2

# corpo, costas, rosto e perfil dos bonecos, com luz de estúdio
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- modelos /tmp lily,ed

# as peças do rosto nos extremos (com nome, também as expressões), e a cara em cada parada do caminho
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- caras /tmp lily
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- rota /tmp lily
```

O jogador "atento" do simulador reage na hora e nunca se distrai, então uma pessoa acha as noites mais difíceis do que os números mostram.

## Exportar

Em **Projeto > Exportar** já existem os perfis Windows e Android. O Godot pede para baixar os modelos de exportação na primeira vez. O Android precisa também do SDK configurado no editor.

### Release no GitHub

Publicar uma release com a tag no formato `v0.3.0` gera o `.exe` e o `.apk` e anexa os dois nela em alguns minutos. O número da tag vira a versão do jogo. Quem faz isso é `.github/workflows/release.yml`, com `ferramentas/exportar_jogo.sh`.

O APK precisa de uma chave de assinatura, criada uma vez só. No Git Bash, numa pasta fora do projeto:

```bash
MSYS_NO_PATHCONV=1 openssl req -x509 -newkey rsa:2048 -sha256 -days 10000 -nodes -subj "/CN=Lilys Dreamland" -keyout lily.pem -out lily.crt
```

```bash
openssl pkcs12 -export -name lily -inkey lily.pem -in lily.crt -out lily.keystore
```

```bash
base64 -w0 lily.keystore > lily.txt
```

O segundo comando pede para você inventar uma senha. Em **Settings > Secrets and variables > Actions** do repositório, crie:

- `ANDROID_KEYSTORE_BASE64`: o conteúdo de `lily.txt`
- `ANDROID_KEYSTORE_PASSWORD`: a senha

Guarde `lily.keystore` e a senha num lugar seguro e apague `lily.pem`, `lily.crt` e `lily.txt`. Sem essa chave, quem já instalou o jogo precisa desinstalar para receber uma versão nova.

Para testar sem publicar, use **Actions > Gerar jogo > Run workflow**. Sem os segredos, o APK de teste sai com uma chave descartável.

## Refazer modelos, salas e sons

Só é preciso se for mudar a forma de um personagem ou de uma sala. Requer Python 3.13.

```bash
pip install bpy numpy scipy scikit-image opencv-python pillow
cd ferramentas
python modelar.py                 # forma dos personagens (ou: python modelar.py lily,ed)
python modelar_coruja.py          # as três versões da coruja (com "a" no fim, só a do jogo)
python previa.py lily foto.png    # foto rápida da forma, sem exportar (rosto, perfil, corpo ou costas)
python pinturas.py cortica         # quadros e placas pintados do fundo do escritório (sem nome, faz os que faltam)
python texturas_salas.py papel     # papel de parede, reboco, forro, madeira e ladrilhos (sem nome, faz todas)
python manual.py                   # páginas 13 a 16 do manual (as outras são artes prontas)
python exportar_personagens.py    # texturas e .glb (ou: python exportar_personagens.py lily,ed)
python salas.py 64 1024           # salas e iluminação (uma só: python salas.py 64 1024 cozinha)
                                  # as detalhadas pedem mais: 24 2048 salao; 24 1536 corredor_e,corredor_d,escritorio,escritorio_tras
python gerar_cenas_salas.py       # cenas das salas; apaga ajustes feitos no editor
python sons.py                    # sons (precisa do ffmpeg)
```

### Fotos das câmeras (teste, só no palco)

> Desligado por enquanto (`sem_fotos` em `noite.gd`): as poses mudaram e as fotos do palco precisam ser refeitas.

Como no FNaF 1, a câmera pode mostrar uma foto renderizada no Blender no lugar do 3D. O jogo procura `jogo/salas/fotos/<sala>_<quem>.webp`, com os nomes na ordem de `Elenco.ORDEM` (`palco_vazio`, `palco_lily`, `palco_lily_lola`). Sem a foto, mostra o 3D. Mudou a pose, o modelo ou a sala, rode de novo:

```bash
cd ferramentas
mkdir -p saida/poses
godot --headless --path ../jogo --fixed-fps 60 --scene res://testes/foto.tscn -- poses "$PWD/saida/poses" lily,lola palco
python fotos.py palco 48 16             # final, alguns minutos por foto
python fotos.py palco 24 8 lily+lola    # prévia de uma só
```

A luz de cada sala fica na tabela `LUZ`, em `fotos.py`. Para comparar com o 3D: `foto.tscn -- palco /tmp` e `foto.tscn -- palco /tmp 3d`.

A voz das ligações foi gerada no ElevenLabs e está limpa, sem efeito, em `ferramentas/voz`. O efeito de telefone, as pausas e as legendas saem daqui:

```bash
pip install scipy soundfile faster-whisper
python ligacoes.py                          # as cinco ligações e as legendas (uma só: python ligacoes.py 4)
python ligacoes.py cortar gravacao.mp3 4    # troca a voz da noite 4 (sem número, as cinco)
```

O `cortar` procura no arquivo as frases do roteiro (`TEXTO`) e joga fora o resto, como títulos lidos sem querer. Se faltar uma frase, ele avisa e não mexe naquela noite.

| Quero mudar... | Arquivo em `ferramentas/` |
| --- | --- |
| Forma e cores de um personagem | `modelar.py` (tabela `C` no começo) |
| Rachaduras, sujeira, brilho e ferrugem | `materiais.py` (tabela `MAT`) |
| Peso da malha e tamanho da textura | `exportar_personagens.py` (`leve` e `TAM`) |

## Versões guardadas da coruja

A versão A está no jogo. A B ("Cabeça virada") e a C ("O ninho") ficam em `arte/coruja/`, com imagem e modelo `.glb` pronto. As três saem de `ferramentas/modelar_coruja.py`. Para usar outra, copie o `.glb` para `jogo/personagens/modelos/`, troque o modelo em `jogo/personagens/coruja.tscn` e ajuste as poses.

## Regras de fangame

O criador da série pede que fangames sejam gratuitos, sem anúncios nem vendas, e deixem claro que não são oficiais. O texto que encontramos, de 2015, também pede para não lançar versão para celular. Use a versão Android só para testes entre vocês e confira as regras atuais antes de publicar.

