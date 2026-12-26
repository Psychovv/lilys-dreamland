class_name IARota
extends IA
## Segue um caminho fixo até a porta (ou grade). No fim, ataca se estiver aberta
## e volta para o salão se estiver fechada.

## Lugares por onde passa. O último precisa ser porta_e, porta_d ou grade.
@export var caminho: Array[StringName] = []
## Segundos entre uma tentativa de andar e outra.
@export var passo := 4.6
## Só anda quando ninguém está vendo (o cachorro).
@export var timido := false
## Quanto a agressividade cresce por hora.
@export var pressa := 1.0

const PORTAS := {&"porta_e": "E", &"porta_d": "D", &"grade": "V"}
const VOLTA := 1 ## posição do salão no caminho

var indice := 0
var tempo := 0.0


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	indice = 0
	tempo = randf_range(4.0, 8.0) + folga


func local() -> StringName:
	return caminho[indice]


func nivel() -> float:
	return agressividade + pressa * maxf(0.0, turno.hora - 1)


func na_porta() -> bool:
	return indice == caminho.size() - 1


func tique(delta: float) -> void:
	tempo -= delta
	if tempo > 0.0:
		return
	if na_porta():
		_decidir_na_porta()
		return
	tempo = passo
	if timido and turno.sendo_visto(local()):
		return
	if randf() * 20.0 >= nivel():
		return
	var proximo := caminho[indice + 1]
	if PORTAS.has(proximo) and turno.ocupado(proximo):
		return
	_ir(indice + 1)


func _decidir_na_porta() -> void:
	if not turno.fechado(PORTAS[local()]):
		atacou.emit(self)
	elif randf() < 0.72:
		_ir(VOLTA)
		tempo = passo + 2.0
	else:
		tempo = 2.2


func _ir(novo: int) -> void:
	var de := local()
	indice = novo
	# tempo que o jogador tem para reagir quando ele chega na porta
	tempo = 6.0 - turno.numero * 0.4 if na_porta() else passo
	moveu.emit(self, de, local())
