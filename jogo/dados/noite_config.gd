class_name NoiteConfig
extends Resource
## Dificuldade de uma noite. Agressividade vai de 0 (parado) a 20 (anda sempre que pode).
## -10 deixa o personagem fora da noite.

## O Ed e a coruja enchem uma barra em vez de sortear a cada passo, e por isso os números deles são menores.
## Na noite personalizada o jogador escolhe de 0 a 20 para todos, e o nível deles é multiplicado por isto.
const ESCALA := {"ed": 0.3, "coruja": 0.25}
const FORA := -10.0
## A noite 5 em níveis de 0 a 20.
const NOITE_5 := {"lily": 7, "lola": 9, "kiki": 8, "ed": 12, "cao": 5, "coruja": 12}
## Gasto de energia na personalizada: vai do normal, com todos no 0, até isto, com todos perto do 20.
const GASTO_MINIMO := 0.74

@export_range(-10, 20) var lily := 0.0
@export_range(-10, 20) var lola := 0.0
@export_range(-10, 20) var kiki := 0.0
@export_range(-10, 20) var ed := 0.0
@export_range(-10, 20) var cao := 0.0
## 0 = ainda não acordou.
@export_range(-10, 20) var coruja := 0.0
## Hora em que ela começa a se mexer.
@export_range(0, 5) var coruja_acorda := 0
## Vezes que o disjuntor cai.
@export_range(0, 4) var quedas := 0
## Segundos antes de alguém se mexer.
@export var folga := 0.0
## Multiplica o gasto de energia do Turno.
@export var gasto := 1.0
## Energia no começo da noite.
@export_range(10, 100) var carga := 100.0
## Multiplica o tempo que o áudio leva para poder tocar de novo.
@export var espera_audio := 1.0
## Recados que aparecem no começo da noite.
@export var recados: PackedStringArray = []


func agressividade(id: String) -> float:
	return get(id)


## Os desafios da personalizada: [nome, o que muda].
const DESAFIOS := {
	"bateria": ["Bateria velha", "A noite começa com 92% de energia"],
	"fiacao": ["Fiação ruim", "O disjuntor cai 4 vezes"],
	"alto_falante": ["Alto-falante gasto", "O áudio demora 12 segundos para voltar"]}


## A noite personalizada. Nível 0 deixa o personagem fora.
static func dos_niveis(niveis: Dictionary, desafios := {}) -> NoiteConfig:
	var c := NoiteConfig.new()
	for id: String in niveis:
		c.set(id, float(niveis[id]) * float(ESCALA.get(id, 1.0)) if niveis[id] > 0 else FORA)
	var soma: int = niveis.values().reduce(func(a: int, b: int) -> int: return a + b)
	c.quedas = 0 if soma == 0 else 2
	if desafios.get("fiacao", false):
		c.quedas = 4
	if desafios.get("bateria", false):
		c.carga = 92.0
	if desafios.get("alto_falante", false):
		c.espera_audio = 1.5
	c.gasto = lerpf(1.0, GASTO_MINIMO, minf(1.3 * soma / float(Estado.NIVEL_MAXIMO * niveis.size()), 1.0))
	return c
