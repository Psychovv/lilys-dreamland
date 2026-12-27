# Lily's Dreamland

Fangame gratuito e não oficial, inspirado em Five Nights at Freddy's. Você cuida de uma pizzaria de madrugada e precisa aguentar até as 6h.

Feito em **Godot 4.7.2** com GDScript. Roda no Windows e no Android.

| | |
| --- | --- |
| ![Menu](docs/menu.jpg) | ![Escritório com a Lola na porta](docs/escritorio.jpg) |
| ![Câmera do salão](docs/cameras.jpg) | ![Susto da Lily](docs/susto.jpg) |
| ![Coruja escondida no depósito](docs/coruja.jpg) | |

## Abrir e jogar

1. Baixe o [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (versão padrão, sem .NET).
2. No Godot, clique em **Importar** e escolha `jogo/project.godot`.
3. Aperte **F5**.

| Tecla | O que faz |
| --- | --- |
| Mouse | Vira a cabeça |
| Q / E | Porta esquerda / direita |
| A / D | Luz esquerda / direita |
| W | Grade do duto |
| Espaço | Abre e fecha as câmeras |
| 1 a 7 | Troca de câmera |
| Esc | Pausa |

No celular, use os botões e arraste para virar a cabeça. Funciona deitado ou em pé.

## Personagens

| Nome | Animal | Como ataca |
| --- | --- | --- |
| Lily | Gata | Rasteja pelo duto. Vem também quando a energia acaba. |
| Lola | Coelha | Corredor e porta da esquerda. |
| Kiki | Girafa | Corredor e porta da direita. |
| Ed | Alce | Fica na oficina e corre se ninguém olhar a câmera 5. |
| (sem nome) | Cachorro | Só anda quando ninguém está olhando. |
| (sem nome) | Coruja | Fica no depósito, câmera 7. Se ninguém olhar, ela pia de um lado e ataca por aquela porta. Fechada, arranha e gasta energia. |

## Onde mexer

| Quero mudar... | Arquivo |
| --- | --- |
| Dificuldade e recados de uma noite | `jogo/dados/noites/noite_N.tres` |
| Nome, descrição e dica de um personagem | `jogo/dados/personagens/*.tres` |
| Posição de cada personagem no mapa | `jogo/dados/lugares.gd` |
| Poses, a cara em cada lugar e o bote do susto | `jogo/personagens/poses.gd` |
| Expressões do rosto | `jogo/personagens/expressoes.gd` |
| Caminho e velocidade de cada um | `jogo/noite/noite.tscn`, nós dentro de `Turno` |
| Duração da hora e gasto de energia | `jogo/noite/noite.tscn`, nó `Turno` |
| Cores e fontes da interface | `jogo/ui/tema.tres` |
| Claridade das salas | `jogo/salas/*.tscn`, propriedade `exposicao` |

Os `.tres` e `.tscn` abrem no inspetor do Godot, sem precisar programar.

## Organização

```
jogo/             projeto do Godot
  nucleo/         salvamento, sons e troca de telas
  dados/          fichas dos personagens e das noites, e posições no mapa
  personagens/    modelos 3D, boneco articulado e poses
  ia/             comportamento: ia.gd (base), ia_rota.gd, ia_corredor.gd, ia_espreita.gd
  noite/          turno.gd (regras), noite.gd (imagem e som), susto.gd
  salas/          as 8 salas em 3D, com luz pré-calculada
  ui/             menu, HUD, personagens, opções e telas de fim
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

# percorre menu, noite, derrota e vitória com cliques de verdade
godot --headless --path jogo --fixed-fps 60 --scene res://testes/fluxo.tscn

# salva fotos das telas em /tmp (noite, menu, extras, susto ou apagao)
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- noite /tmp

# corpo, costas, rosto e perfil dos bonecos, com luz de estúdio
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- modelos /tmp lily,ed

# as peças do rosto nos extremos (com nome, também as expressões), e a cara em cada parada do caminho
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- caras /tmp lily
godot --path jogo --fixed-fps 60 --scene res://testes/foto.tscn -- rota /tmp lily
```

O jogador "atento" do simulador reage na hora e nunca se distrai, então uma pessoa acha as noites mais difíceis do que os números mostram.

## Exportar

Em **Projeto > Exportar** já existem os perfis Windows e Android. O Godot pede para baixar os modelos de exportação na primeira vez. O Android precisa também do SDK configurado no editor.

## Refazer modelos, salas e sons

Só é preciso se for mudar a forma de um personagem ou de uma sala. Requer Python 3.13.

```bash
pip install bpy numpy scipy scikit-image opencv-python pillow
cd ferramentas
python modelar.py                 # forma dos personagens (ou: python modelar.py lily,ed)
python modelar_coruja.py          # as três versões da coruja (com "a" no fim, só a do jogo)
python previa.py lily foto.png    # foto rápida da forma, sem exportar (rosto, perfil, corpo ou costas)
python exportar_personagens.py    # texturas e .glb (ou: python exportar_personagens.py lily,ed)
python salas.py 64 1024           # salas e iluminação (cerca de 12 min)
python gerar_cenas_salas.py       # cenas das salas; apaga ajustes feitos no editor
python sons.py                    # sons (precisa do ffmpeg)
```

| Quero mudar... | Arquivo em `ferramentas/` |
| --- | --- |
| Forma e cores de um personagem | `modelar.py` (tabela `C` no começo) |
| Rachaduras, sujeira, brilho e ferrugem | `materiais.py` (tabela `MAT`) |
| Peso da malha e tamanho da textura | `exportar_personagens.py` (`leve` e `TAM`) |

## Versões guardadas da coruja

A versão A está no jogo. A B ("Cabeça virada") e a C ("O ninho") ficam em `arte/coruja/`, com imagem e modelo `.glb` pronto. As três saem de `ferramentas/modelar_coruja.py`. Para usar outra, copie o `.glb` para `jogo/personagens/modelos/`, troque o modelo em `jogo/personagens/coruja.tscn` e ajuste as poses.

## Regras de fangame

O criador da série pede que fangames sejam gratuitos, sem anúncios nem vendas, e deixem claro que não são oficiais. O texto que encontramos, de 2015, também pede para não lançar versão para celular. Use a versão Android só para testes entre vocês e confira as regras atuais antes de publicar.

## Créditos

- Personagens e arte original: primo do Psychovv.
- Sons: gerados por código em `ferramentas/sons.py`.
- Fontes: Rubik Dirt, Special Elite e Share Tech Mono, com as licenças em `jogo/ui/fontes`.
