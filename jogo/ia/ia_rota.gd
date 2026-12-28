class_name IARota
extends IA
## Segue um caminho fixo até a porta (ou grade). No fim, ataca se estiver aberta
## e volta para o segundo lugar do caminho se estiver fechada.

## Lugares por onde passa. O último precisa ser porta_e, porta_d ou grade.
@export var caminho: Array[StringName] = []
## Segundos entre uma tentativa de andar e outra.
@export var passo := 4.6
## Só anda quando ninguém está vendo (o Robby).
@export var timido := false
## Quanto a agressividade cresce por hora, a partir das 2h.
@export var pressa := 1.0
## Horas em que ela cresce. Depois para de subir.
@export var horas_subindo := 3.0
## Sala onde às vezes entra antes de seguir para a porta. Vazio: nunca desvia.
@export var desvio: StringName
## Chance de desviar cada vez que passa.
@export_range(0.0, 1.0) var chance_desvio := 0.35

const PORTAS := {&"porta_e": "E", &"porta_d": "D", &"grade": "V"}
const VOLTA := 1 ## lugar do caminho para onde volta, e de onde sai o desvio

var indice := 0
var tempo := 0.0
var desviado := false
var _pode_desviar := true


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	indice = 0
	desviado = false
	_pode_desviar = true
	tempo = randf_range(4.0, 8.0) + folga


func local() -> StringName:
	return desvio if desviado else caminho[indice]


func nivel() -> float:
	return agressividade + pressa * clampf(turno.hora - 1, 0.0, horas_subindo)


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
	if desviado:
		_desviar(false)
		return
	if indice == VOLTA and desvio != &"" and _pode_desviar:
		_pode_desviar = false # só sorteia uma vez a cada passagem
		if randf() < chance_desvio:
			_desviar(true)
			return
	var proximo := caminho[indice + 1]
	if Turno.so_cabe_um(proximo) and turno.ocupado(proximo):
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


func _desviar(valor: bool) -> void:
	var de := local()
	desviado = valor
	moveu.emit(self, de, local())


func _ir(novo: int) -> void:
	var de := local()
	indice = novo
	if novo == VOLTA:
		_pode_desviar = true
	# tempo que o jogador tem para reagir quando ele chega na porta: 10 s na noite 1, 6 s na noite 5 e na personalizada
	tempo = 11.0 - mini(turno.numero, Estado.TOTAL_NOITES) if na_porta() else passo
	moveu.emit(self, de, local())
