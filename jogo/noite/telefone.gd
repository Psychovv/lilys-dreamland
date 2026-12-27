class_name Telefone
extends AudioStreamPlayer
## A ligação do começo da noite: toca, atende sozinho, fala e desliga.
## Fica parado junto com o jogo na pausa, por isso não usa o Som.

signal falou(texto: String) ## legenda nova; vazia quando a ligação acaba
signal desligou

const TOQUE := preload("res://sons/telefone.ogg")
const GANCHO := preload("res://sons/telefone_gancho.ogg")

var ligacao: Ligacao
var chamando := false ## tocando ou falando
var _dizendo := ""


func ligar(l: Ligacao) -> void:
	ligacao = l
	chamando = true
	volume_db = -7.0
	stream = TOQUE
	play()


## O jogador desligou, ou a noite acabou no meio da ligação.
func desligar(com_som := true) -> void:
	if not chamando:
		return
	chamando = false
	stop()
	if com_som:
		volume_db = -6.0
		stream = GANCHO
		play()
	_dizer("")
	desligou.emit()


func _ready() -> void:
	finished.connect(_ao_acabar)


func _ao_acabar() -> void:
	if not chamando:
		return
	if stream == TOQUE:
		volume_db = 0.0
		stream = ligacao.voz
		play()
	else:
		desligar()


func _process(_delta: float) -> void:
	if chamando and stream != TOQUE:
		_dizer(ligacao.fala_em(get_playback_position()))


func _dizer(t: String) -> void:
	if t != _dizendo:
		_dizendo = t
		falou.emit(t)
