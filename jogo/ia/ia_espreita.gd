class_name IAEspreita
extends IA
## A coruja: fica na oficina e vai saindo da passagem enquanto ninguém olha.
## Quando sai, se arrasta de sala em sala até uma das portas. Enquanto se arrasta, a câmera dali fica sem sinal
## e só dá para ouvir; quando a imagem volta, ela está lá, parada.

signal saiu(ia: IA, lado: String)
signal arrastou(ia: IA, lugar: StringName)
signal arranhou(ia: IA, lado: String)

## Segundos que ela leva se arrastando de um lugar para o outro. A câmera fica sem sinal esse tempo.
@export var tempo_arrasto := 3.6
## Segundos que ela fica parada em cada sala, à vista.
@export var parada := 3.2
## Segundos que ela espera na porta antes de decidir.
@export var espera := 4.0
## Energia perdida quando ela acha a porta fechada.
@export var custo := 4.0
## Quanto a curiosidade dela sobe por segundo para cada ponto de nível.
@export var ritmo := 0.50
## Quanto cai por segundo quando a câmera está nela.
@export var recuo := 6.0

## Curiosidade a partir da qual ela passa para cada estágio na oficina: longe da vista, um olho no escuro, metade da cara, meio corpo.
const ESTAGIOS := [[74.0, &"oficina4"], [48.0, &"oficina3"], [22.0, &"oficina2"], [-1.0, &"oficina"]]
const PORTAS := {"E": &"porta_e", "D": &"porta_d"}
## Por onde ela passa para cada lado. Fica longe da sala de jogos e do depósito: lá a câmera é o que segura o Robby e o Ed.
const CAMINHOS := {
	"E": [&"cozinha", &"salao", &"corredor_e", &"porta_e"],
	"D": [&"corredor_d", &"porta_d"],
}

var curiosidade := 0.0 ## 0 a 100
var lado := ""         ## "" em casa, "E" ou "D" depois que sai
var indice := -1       ## em que ponto do caminho está; -1 é a oficina
var arrasto := 0.0     ## segundos que faltam para terminar de se arrastar
var _tempo := 0.0


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	_voltar()


func local() -> StringName:
	if indice < 0:
		for e: Array in ESTAGIOS:
			if curiosidade > e[0]:
				return e[1]
	return CAMINHOS[lado][indice]


func na_porta() -> bool:
	return lado != "" and local() == PORTAS[lado]


## A câmera desta sala está sem sinal porque ela se arrasta por ali? Vale para a sala de onde sai e para a que entra.
func atrapalha(sala: StringName) -> bool:
	if arrasto <= 0.0:
		return false
	var antes: StringName = CAMINHOS[lado][indice - 1] if indice > 0 else &"oficina"
	return sala == antes or sala == local()


func nivel() -> float:
	return agressividade + 0.4 * maxf(0.0, turno.hora - 1)


func tique(delta: float) -> void:
	if agressividade <= 0.0: # ainda não acordou nesta noite
		return
	var de := local()
	if lado == "":
		_espreitar(delta)
	elif arrasto > 0.0:
		arrasto -= delta
	else:
		_tempo -= delta
		if _tempo <= 0.0:
			if not na_porta():
				_avancar()
			elif not turno.fechado(lado):
				atacou.emit(self)
				return
			else:
				arranhou.emit(self, lado)
				_voltar()
	if local() != de:
		moveu.emit(self, de, local())


func _espreitar(delta: float) -> void:
	var visto := turno.sendo_visto(&"oficina")
	curiosidade = clampf(curiosidade + (-recuo if visto else nivel() * ritmo) * delta, 0.0, 100.0)
	if curiosidade < 100.0:
		return
	var livres: Array = PORTAS.keys().filter(func(l: String) -> bool: return _cabe(CAMINHOS[l][0]))
	if livres.is_empty():
		return
	lado = livres.pick_random()
	_avancar()
	saiu.emit(self, lado)


func _cabe(lugar: StringName) -> bool:
	return not Turno.so_cabe_um(lugar) or not turno.ocupado(lugar)


## Vai para o próximo ponto do caminho, se tiver lugar; senão espera onde está.
func _avancar() -> void:
	if not _cabe(CAMINHOS[lado][indice + 1]):
		return
	indice += 1
	arrasto = tempo_arrasto
	_tempo = espera if na_porta() else parada
	arrastou.emit(self, local())


func _voltar() -> void:
	curiosidade = 0.0
	lado = ""
	indice = -1
	arrasto = 0.0
