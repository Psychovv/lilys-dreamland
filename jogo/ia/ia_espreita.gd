class_name IAEspreita
extends IA
## A coruja: fica na oficina e vai saindo da passagem enquanto ninguém olha.
## Quando sai, pia do lado por onde vem e aparece direto naquela porta.
## Voa sem barulho: o pio é o único aviso.

signal piou(ia: IA, lado: String)
signal arranhou(ia: IA, lado: String)

## Segundos entre o pio e a chegada na porta.
@export var tempo_voo := 5.0
## Segundos que ela espera na porta antes de decidir.
@export var espera := 4.0
## Energia perdida quando ela acha a porta fechada.
@export var custo := 4.0
## Quanto a curiosidade dela sobe por segundo para cada ponto de nível.
@export var ritmo := 0.45
## Quanto cai por segundo quando a câmera está nela.
@export var recuo := 6.0

## Curiosidade a partir da qual ela passa para cada estágio na oficina: longe da vista, um olho no escuro, metade da cara, meio corpo.
const ESTAGIOS := [[74.0, &"oficina4"], [48.0, &"oficina3"], [22.0, &"oficina2"], [-1.0, &"oficina"]]
const PORTAS := {"E": &"porta_e", "D": &"porta_d"}

var curiosidade := 0.0 ## 0 a 100
var lado := ""         ## "" em casa, "E" ou "D" depois do pio
var voo := 0.0
var _tempo := 0.0


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	curiosidade = 0.0
	lado = ""


func local() -> StringName:
	if lado == "":
		for e: Array in ESTAGIOS:
			if curiosidade > e[0]:
				return e[1]
	return &"fora" if voo > 0.0 else PORTAS[lado]


func nivel() -> float:
	return agressividade + 0.4 * maxf(0.0, turno.hora - 1)


func tique(delta: float) -> void:
	if agressividade <= 0.0: # ainda não acordou nesta noite
		return
	var de := local()
	if lado == "":
		_espreitar(delta)
	elif voo > 0.0:
		_voar(delta)
	else:
		_tempo -= delta
		if _tempo <= 0.0:
			if not turno.fechado(lado):
				atacou.emit(self)
				return
			arranhou.emit(self, lado)
			lado = ""
			curiosidade = 0.0
	if local() != de:
		moveu.emit(self, de, local())


func _espreitar(delta: float) -> void:
	var visto := turno.sendo_visto(&"oficina")
	curiosidade = clampf(curiosidade + (-recuo if visto else nivel() * ritmo) * delta, 0.0, 100.0)
	if curiosidade < 100.0:
		return
	var livres: Array = PORTAS.keys().filter(func(l: String) -> bool: return not turno.ocupado(PORTAS[l]))
	if livres.is_empty():
		return
	lado = livres.pick_random()
	voo = tempo_voo
	piou.emit(self, lado)


func _voar(delta: float) -> void:
	voo -= delta
	if voo > 0.0:
		return
	voo = 0.5 # ainda no ar enquanto confere, para não contar a si mesma como ocupante
	if turno.ocupado(PORTAS[lado]): # espera o outro sair da porta
		return
	voo = 0.0
	_tempo = espera
