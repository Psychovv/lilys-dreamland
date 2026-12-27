class_name Ligacao
extends Resource
## Gravação que toca no começo de uma noite, com as legendas.
## Os .tres são escritos por ferramentas/ligacoes.py: para mudar uma fala, mude lá e rode de novo.

@export var voz: AudioStream
## Segundo em que cada fala começa.
@export var inicios: PackedFloat32Array = []
@export var falas: PackedStringArray = []


## O que ela está dizendo neste segundo.
func fala_em(t: float) -> String:
	var i := inicios.bsearch(t, false) - 1
	return falas[i] if i >= 0 else ""
