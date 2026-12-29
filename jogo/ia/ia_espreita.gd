class_name IAEspreita
extends IA
## A coruja: vem por trás. Sai da oficina, se arrasta pelo corredor dos fundos e bate no vidro atrás do jogador.
## Na terceira pancada o vidro quebra. Porta não segura: o que leva ela embora é o áudio, tocado na câmera do lado de onde ela está.
## Enquanto se arrasta, a câmera dali fica sem sinal e só dá para ouvir; quando a imagem volta, ela está lá, parada.

signal saiu(ia: IA)
signal arrastou(ia: IA, lugar: StringName)
signal bateu(ia: IA, trincas: int)

## Segundos que ela leva se arrastando de um lugar para o outro. A câmera fica sem sinal esse tempo.
@export var tempo_arrasto := 3.6
## Segundos que ela fica no corredor dos fundos antes de seguir para o vidro, no nível 0.
@export var parada := 15.0
## Segundos que ela espera no vidro antes de bater, no nível 0.
@export var paciencia := 17.0
## Quanto o tempo no vidro anda enquanto o jogador encara ela. Dá para esperar o áudio recarregar.
@export var encarada := 0.35
## A cozinha distrai: ela demora isto a mais por lá, mexendo nas panelas.
@export var distracao := 2.2
## Quanto a curiosidade dela sobe por segundo para cada ponto de nível, na oficina.
@export var ritmo := 0.95
## E quanto disso sobra com a câmera nela. Olhar atrasa, mas não segura.
@export var olhada := 0.4
## Curiosidade com que ela volta para a oficina quando é chamada de lá.
@export var volta := 30.0

const TRINCAS := 3 ## pancadas que o vidro aguenta
## Um lugar é vizinho do outro. O áudio só puxa ela para o do lado.
const ROTA: Array[StringName] = [&"cozinha", &"oficina", &"corredor_f", &"vidro"]
const CASA := 1
const VIDRO := 3
## Curiosidade a partir da qual ela passa para cada estágio na oficina: longe da vista, um olho no escuro, metade da cara, meio corpo.
const ESTAGIOS := [[74.0, &"oficina4"], [48.0, &"oficina3"], [22.0, &"oficina2"], [-1.0, &"oficina"]]

var curiosidade := 0.0 ## 0 a 100
var indice := CASA
var arrasto := 0.0     ## segundos que faltam para terminar de se arrastar
var trincas := 0
var _antes := CASA
var _tempo := 0.0


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	curiosidade = 0.0
	indice = CASA
	_antes = CASA
	arrasto = 0.0
	trincas = 0


## Já está solta nesta noite?
func acordada() -> bool:
	return agressividade > 0.0 and turno.tempo >= turno.config.coruja_acorda * turno.segundos_por_hora


func local() -> StringName:
	if indice == CASA:
		for e: Array in ESTAGIOS:
			if curiosidade > e[0]:
				return e[1]
	return ROTA[indice]


## Parada do outro lado do vidro?
func no_vidro() -> bool:
	return indice == VIDRO and arrasto <= 0.0


## A câmera desta sala está sem sinal porque ela se arrasta por ali? Vale para a sala de onde sai e para a que entra.
func atrapalha(sala: StringName) -> bool:
	return arrasto > 0.0 and sala in [ROTA[_antes], ROTA[indice]]


func nivel() -> float:
	return agressividade + 0.4 * maxf(0.0, turno.hora - 1)


## Tocou áudio nesta sala. Devolve se ela foi atrás.
func ouvir(sala: StringName) -> bool:
	if not acordada() or arrasto > 0.0 or absi(ROTA.find(sala) - indice) != 1 or sala not in ROTA:
		return false
	_ir(ROTA.find(sala))
	return true


func tique(delta: float) -> void:
	if not acordada():
		return
	if arrasto > 0.0:
		arrasto -= delta
	elif indice == CASA:
		_espreitar(delta)
	else:
		_tempo -= delta * (encarada if indice == VIDRO and turno.costas else 1.0)
		if _tempo > 0.0:
			return
		if indice == VIDRO:
			_bater()
		else:
			_ir(indice + 1)


func _espreitar(delta: float) -> void:
	var de := local()
	curiosidade = minf(curiosidade + nivel() * ritmo * (olhada if turno.sendo_visto(&"oficina") else 1.0) * delta, 100.0)
	if curiosidade >= 100.0:
		_ir(CASA + 1)
		saiu.emit(self)
	elif local() != de:
		moveu.emit(self, de, local())


func _bater() -> void:
	trincas += 1
	if trincas >= TRINCAS:
		atacou.emit(self)
		return
	bateu.emit(self, trincas)
	_ir(indice - 1) # toma distância para a próxima


func _ir(novo: int) -> void:
	var de := local()
	_antes = indice
	indice = novo
	arrasto = tempo_arrasto
	_tempo = (paciencia if novo == VIDRO else parada) / (1.0 + 0.22 * nivel())
	if novo < CASA:
		_tempo *= distracao
	elif novo == CASA:
		curiosidade = volta
	arrastou.emit(self, ROTA[novo])
	moveu.emit(self, de, local())
