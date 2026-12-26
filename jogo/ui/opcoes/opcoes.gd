extends Control
## Painel de opções, aberto por cima do menu.

signal fechou

var _apagar := false

@onready var volume: HSlider = $Centro/Painel/Lista/Volume
@onready var sens: HSlider = $Centro/Painel/Lista/Sensibilidade
@onready var flashes: Button = $Centro/Painel/Lista/Flashes
@onready var apagar: Button = $Centro/Painel/Lista/Apagar


func _ready() -> void:
	volume.value_changed.connect(func(v: float) -> void:
		Estado.volume = v
		Som.aplicar_volume())
	volume.drag_ended.connect(func(_m: bool) -> void: Som.tocar("clique"))
	sens.value_changed.connect(func(v: float) -> void: Estado.sensibilidade = v)
	flashes.pressed.connect(func() -> void:
		Estado.menos_flashes = not Estado.menos_flashes
		_mostrar_flashes())
	apagar.pressed.connect(_ao_apagar)
	$Centro/Painel/Lista/Voltar.pressed.connect(fechar)


func abrir() -> void:
	visible = true
	volume.value = Estado.volume
	sens.value = Estado.sensibilidade
	_mostrar_flashes()
	_apagar = false
	apagar.text = "Apagar progresso"
	$Centro/Painel/Lista/Voltar.grab_focus()


func _mostrar_flashes() -> void:
	flashes.text = "Menos flashes e tremor: %s" % ("sim" if Estado.menos_flashes else "não")


func fechar() -> void:
	Estado.salvar()
	visible = false
	fechou.emit()


func _ao_apagar() -> void:
	if not _apagar:
		_apagar = true
		apagar.text = "Toque de novo para apagar"
		return
	Estado.noite_atual = 1
	Estado.venceu_tudo = false
	Estado.salvar()
	apagar.text = "Progresso apagado"


func _unhandled_input(ev: InputEvent) -> void:
	if visible and ev.is_action_pressed("ui_cancel"):
		fechar()
