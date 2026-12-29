class_name BarraMonitor
extends TextureButton
## Barra larga na base da tela: uma abre as câmeras, a outra vira de costas.
## Com o mouse, basta passar por cima (veja Hud._input). Para valer de novo, ele precisa sair da barra e voltar.

@export var texto := "Câmeras"
@export var texto_aberto := "Fechar"

var aberto := false:
	set(v):
		aberto = v
		queue_redraw()

const ESPERA_CLIQUE := 500 ## milésimos depois de passar o mouse em que o clique não conta, para não desfazer

var armada := false ## o mouse já esteve fora dela
var _passou := -ESPERA_CLIQUE

const FONTE := preload("res://ui/fontes/ShareTechMono.ttf")


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	# age ao soltar: no modo "ao apertar", um toque no celular vale por dois (toque + mouse emulado)
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


## O mouse passou por aqui. Devolve true se é para agir.
func passar(dentro: bool) -> bool:
	var vale := dentro and armada
	armada = not dentro
	if vale:
		_passou = Time.get_ticks_msec()
	return vale


## O clique logo depois de passar o mouse é de quem ia clicar de qualquer jeito.
func clique_vale() -> bool:
	return Time.get_ticks_msec() - _passou >= ESPERA_CLIQUE


func _draw() -> void:
	var viva := is_hovered() and not DisplayServer.is_touchscreen_available()
	var c := Color(0.92, 0.88, 0.82, 0.95 if viva else 0.62)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.025, 0.04, 0.72))
	draw_rect(Rect2(Vector2.ZERO, size), c, false, 2.0)
	var m := size.y / 2
	for lado: float in [-1.0, 1.0]:
		for i in 2:
			var x := size.x / 2 + lado * (size.x * 0.33 + i * 0.0)
			var y := m - 9 + i * 12
			var s := 1.0 if aberto else -1.0
			draw_polyline(PackedVector2Array([Vector2(x - 34, y - 5 * s + 3), Vector2(x, y + 5 * s + 3), Vector2(x + 34, y - 5 * s + 3)]), c, 3.0, true)
	draw_string(FONTE, Vector2(0, m + 9), texto_aberto if aberto else texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, c)
