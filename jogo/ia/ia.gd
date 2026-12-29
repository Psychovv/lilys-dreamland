class_name IA
extends Node
## Base do comportamento de um animatrônico. O Turno chama `tique` a cada passo.
## Não mexe em nada visual: só diz onde o personagem está.

signal moveu(ia: IA, de: StringName, para: StringName)
signal atacou(ia: IA)

@export var id := ""

var turno: Turno
var agressividade := 0.0


func preparar(t: Turno, valor: float, _folga: float) -> void:
	turno = t
	agressividade = valor


func local() -> StringName:
	return &""


func tique(_delta: float) -> void:
	pass


## Tocou áudio nesta sala. Devolve se este foi atrás.
func ouvir(_sala: StringName) -> bool:
	return false


## Fica mais agressivo a cada hora a partir das 2h.
func nivel() -> float:
	return agressividade + maxf(0.0, turno.hora - 1)
