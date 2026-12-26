# Lily's Dreamland

Fangame gratuito e não oficial, inspirado em Five Nights at Freddy's. Você cuida de uma pizzaria de madrugada e precisa aguentar até as 6h.

Feito em **Godot 4.7.2** com GDScript. Roda no Windows e no Android.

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
| 1 a 6 | Troca de câmera |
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

## Onde mexer

| Quero mudar... | Arquivo |
| --- | --- |
| Dificuldade e recados de uma noite | `jogo/dados/noites/noite_N.tres` |
| Nome, descrição e dica de um personagem | `jogo/dados/personagens/*.tres` |
| Poses, posições e o bote do susto | `jogo/personagens/poses.gd` |
| Caminho e velocidade de cada um | `jogo/noite/noite.tscn`, nós dentro de `Turno` |
| Duração da hora e gasto de energia | `jogo/noite/noite.tscn`, nó `Turno` |
| Cores e fontes da interface | `jogo/ui/tema.tres` |
| Claridade das salas | `jogo/salas/*.tscn`, propriedade `exposicao` |

Os `.tres` e `.tscn` abrem no inspetor do Godot, sem precisar programar.

## Organização

```
jogo/             projeto do Godot
  nucleo/         salvamento, sons e troca de telas
  dados/          fichas dos personagens e das noites
  personagens/    modelos 3D, boneco articulado e poses
  ia/             comportamento: ia.gd (base), ia_rota.gd, ia_corredor.gd
  noite/          turno.gd (regras), noite.gd (imagem e som), susto.gd
  salas/          as 7 salas em 3D, com luz pré-calculada
  ui/             menu, HUD, personagens, opções e telas de fim
  efeitos/        shaders
  testes/         simulador de partidas e fotos automáticas
ferramentas/      scripts Python que geram modelos, salas, luzes e sons
arte/             desenho original e recortes
```

`turno.gd` guarda só as regras e avisa o que aconteceu por sinais. `noite.gd` ouve e mostra. Para mudar o jogo, comece pelo primeiro; para mudar a aparência, pelo segundo.
