class_name IARota
extends IA
## Segue um caminho fixo até a porta (ou grade). No fim, ataca se estiver aberta
## e volta para o segundo lugar do caminho se estiver fechada.

## Lugares por onde passa. O último precisa ser porta_e, porta_d ou grade.
@export var caminho: Array[StringName] = []
## Segundos entre uma tentativa de andar e outra.
@export var passo := 4.6
## Segundos que fica em cada lugar antes de poder sair, na noite 5 e na personalizada.
@export var permanencia := 6.0
## Segundos a mais em cada lugar por noite antes da 5: com 2, são 14 s na noite 1.
@export var sossego := 2.0
## Só anda quando ninguém está vendo (o Robby).
@export var timido := false
## Segundos que o tímido ainda espera depois que param de olhar.
@export var disfarce := 2.5
## Quanto a agressividade cresce por hora, a partir das 2h.
@export var pressa := 1.0
## Horas em que ela cresce. Depois para de subir.
@export var horas_subindo := 3.0
## Sala onde às vezes entra antes de seguir para a porta. Vazio: nunca desvia.
@export var desvio: StringName
## Chance de desviar cada vez que passa.
@export_range(0.0, 1.0) var chance_desvio := 0.35

## Sala que às vezes usa no lugar da segunda do caminho. Vazio: vai sempre pela mesma.
@export var outra_volta: StringName
## Chance de ir por ela, a cada passagem.
@export_range(0.0, 1.0) var chance_outra := 0.5
## Gosta de música: o áudio na sala vizinha chama (a Lola). Só não larga a porta por isso.
@export var musical := false

const PORTAS := {&"porta_e": "E", &"porta_d": "D", &"grade": "V"}
const VOLTA := 1 ## lugar do caminho para onde volta, e de onde sai o desvio

var indice := 0
var tempo := 0.0
var desviado := false
var _pode_desviar := true
var _por_fora := false ## está usando a outra sala nesta passagem


func preparar(t: Turno, valor: float, folga: float) -> void:
	super(t, valor, folga)
	indice = 0
	desviado = false
	_pode_desviar = true
	tempo = minimo() + randf_range(0.0, 3.0) + folga


func local() -> StringName:
	if desviado:
		return desvio
	return outra_volta if _por_fora and indice == VOLTA else caminho[indice]


func nivel() -> float:
	return agressividade + pressa * clampf(turno.hora - 1, 0.0, horas_subindo)


func na_porta() -> bool:
	return indice == caminho.size() - 1


## O mínimo em cada lugar. Quem aparece numa câmera ainda está lá na olhada seguinte.
func minimo() -> float:
	return permanencia + sossego * (Estado.TOTAL_NOITES - mini(turno.numero, Estado.TOTAL_NOITES))


## Chance de andar em cada tentativa. Quem só tentasse de passo em passo ficaria em média 20 / nível passos no lugar:
## o mínimo já cumprido é descontado daí, e a pressão nas portas continua a mesma.
func chance() -> float:
	if nivel() <= 0.0:
		return 0.0
	return 1.0 / (1.0 + maxf(0.0, 20.0 / nivel() - minimo() / passo))


func ouvir(sala: StringName) -> bool:
	if not musical or na_porta() or agressividade <= 0.0 or turno.ocupado(sala) and Turno.so_cabe_um(sala):
		return false
	if desviado:
		if sala == caminho[VOLTA]:
			_desviar(false)
			return true
		return false
	if sala == desvio and indice == VOLTA:
		_desviar(true)
		return true
	for i: int in [indice - 1, indice + 1]:
		if i >= 0 and i < caminho.size() - 1 and caminho[i] == sala:
			_ir(i)
			return true
	return false


func tique(delta: float) -> void:
	tempo -= delta
	if timido and turno.sendo_visto(local()):
		tempo = maxf(tempo, disfarce)
	if tempo > 0.0:
		return
	if na_porta():
		_decidir_na_porta()
		return
	tempo = passo
	if randf() >= chance():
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
		tempo = minimo() # recomeça a espera, para não entrar assim que o outro sai
		return
	_ir(indice + 1)


func _decidir_na_porta() -> void:
	if not turno.fechado(PORTAS[local()]):
		atacou.emit(self)
	elif randf() < 0.72:
		_ir(VOLTA)
		tempo = maxf(tempo, passo + 2.0)
	else:
		tempo = 2.2


func _desviar(valor: bool) -> void:
	var de := local()
	desviado = valor
	tempo = minimo()
	moveu.emit(self, de, local())


func _ir(novo: int) -> void:
	var de := local()
	indice = novo
	if novo == VOLTA:
		_pode_desviar = true
		_por_fora = outra_volta != &"" and randf() < chance_outra
	# tempo que o jogador tem para reagir quando ele chega na porta: 10 s na noite 1, 6 s na noite 5 e na personalizada
	tempo = 11.0 - mini(turno.numero, Estado.TOTAL_NOITES) if na_porta() else minimo()
	moveu.emit(self, de, local())
