class_name IACorredor
extends IA
## O Ed: fica na oficina acumulando raiva enquanto ninguém olha. Quando enche, corre
## pelo corredor esquerdo e bate na porta (ou entra).

signal correu(ia: IA)
signal bateu(ia: IA)

## Segundos entre começar a correr e chegar na porta.
@export var tempo_corrida := 4.2
## Energia perdida quando ele bate na porta fechada.
@export var custo_batida := 4.0
## Quanto a raiva cai por segundo quando a câmera está nele.
@export var calma := 26.0

var raiva := 0.0
var corrida := 0.0


func local() -> StringName:
	if corrida > 1.1:
		return &"corredor_e"
	if corrida > 0.0:
		return &"porta_e"
	return &"oficina2" if raiva > 50.0 else &"oficina"


func nivel() -> float:
	return agressividade + 0.4 * maxf(0.0, turno.hora - 1)


func tique(delta: float) -> void:
	var de := local()
	if corrida > 0.0:
		corrida -= delta
		if corrida <= 0.0:
			corrida = 0.0
			if turno.fechado("E"):
				raiva = 0.0
				bateu.emit(self)
			else:
				atacou.emit(self)
				return
	else:
		var visto := turno.sendo_visto(&"oficina")
		raiva = clampf(raiva + (-calma if visto else nivel() * 0.55) * delta, 0.0, 100.0)
		if raiva >= 100.0:
			corrida = tempo_corrida
			correu.emit(self)
	if local() != de:
		moveu.emit(self, de, local())
