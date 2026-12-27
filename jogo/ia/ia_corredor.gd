class_name IACorredor
extends IA
## O Ed: fica no estoque acumulando raiva enquanto ninguém olha. Quando enche, corre
## pelo corredor e bate na porta (ou entra).

signal correu(ia: IA)
signal bateu(ia: IA)

## Sala onde ele espera. Com raiva, passa para o segundo estágio dela (o nome com 2 no fim).
@export var casa: StringName = &"estoque"
## Lado por onde ele corre: "E" ou "D".
@export_enum("E", "D") var lado := "D"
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
		return StringName("corredor_" + lado.to_lower())
	if corrida > 0.0:
		return porta()
	return StringName(casa + "2") if raiva > 50.0 else casa


func porta() -> StringName:
	return StringName("porta_" + lado.to_lower())


func nivel() -> float:
	return agressividade + 0.4 * maxf(0.0, turno.hora - 1)


## Só corre com o corredor e a porta livres, para não atravessar quem está lá.
func _livre() -> bool:
	return not turno.ocupado(StringName("corredor_" + lado.to_lower())) and not turno.ocupado(porta())


func tique(delta: float) -> void:
	var de := local()
	if corrida > 0.0:
		corrida -= delta
		if corrida <= 0.0:
			corrida = 0.0
			if turno.fechado(lado):
				raiva = 0.0
				bateu.emit(self)
			else:
				atacou.emit(self)
				return
	else:
		var visto := turno.sendo_visto(casa)
		raiva = clampf(raiva + (-calma if visto else nivel() * 0.55) * delta, 0.0, 100.0)
		if raiva >= 100.0 and _livre():
			corrida = tempo_corrida
			correu.emit(self)
	if local() != de:
		moveu.emit(self, de, local())
