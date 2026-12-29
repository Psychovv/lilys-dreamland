class_name BotaoPainel
extends TextureButton
## Botão de parede do escritório: chapa de metal com uma lâmpada que acende.

@export var texto := "Porta":
	set(v):
		texto = v
		queue_redraw()
@export var tecla := ""
@export var cor := Color(0.95, 0.18, 0.16):
	set(v):
		cor = v
		queue_redraw()
var ligado := false:
	set(v):
		ligado = v
		queue_redraw()

## A lâmpada fraca e falhando: tem alguém do outro lado da porta.
var fraco := false:
	set(v):
		if v != fraco:
			fraco = v
			queue_redraw()
## De 0 a 1: quanto falta para poder usar de novo. Cheio, a lâmpada acende.
var carga := -1.0:
	set(v):
		if v != carga:
			carga = v
			ligado = v >= 1.0

const FONTE := preload("res://ui/fontes/ShareTechMono.ttf")


func _ready() -> void:
	focus_mode = Control.FOCUS_NONE
	# age ao soltar: no modo "ao apertar", um toque no celular vale por dois (toque + mouse emulado)
	action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _process(_delta: float) -> void:
	if fraco and ligado and visible:
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var viva := is_hovered() and not DisplayServer.is_touchscreen_available()
	draw_rect(r, Color(0.02, 0.018, 0.025, 0.85))
	draw_rect(r.grow(-3), Color(0.17, 0.16, 0.19, 0.95) if not viva else Color(0.24, 0.22, 0.26, 0.97))
	draw_rect(Rect2(3, 3, size.x - 6, 3), Color(1, 1, 1, 0.14))
	draw_rect(Rect2(3, size.y - 7, size.x - 6, 4), Color(0, 0, 0, 0.45))
	for p: Vector2 in [Vector2(10, 10), Vector2(size.x - 10, 10), Vector2(10, size.y - 11), Vector2(size.x - 10, size.y - 11)]:
		draw_circle(p, 2.6, Color(0.05, 0.05, 0.06))
	var c := Vector2(size.x / 2, size.y * 0.40)
	var raio := minf(size.x, size.y) * 0.21
	var falha := 1.0
	if fraco:
		var seg := Time.get_ticks_msec() / 1000.0
		falha = 0.3 if Estado.menos_flashes else 0.2 + 0.4 * maxf(0.0, sin(seg * 9.0) * sin(seg * 23.0))
	if ligado and not fraco:
		for i in 6:
			draw_circle(c, raio * (1.2 + i * 0.22), Color(cor, 0.10))
	draw_circle(c, raio + 4, Color(0.03, 0.03, 0.04))
	draw_circle(c, raio, cor.darkened(0.78).lerp(cor, falha) if ligado else cor.darkened(0.78))
	if carga >= 0.0 and carga < 1.0:
		draw_arc(c, raio + 7, -PI / 2, -PI / 2 + TAU * carga, 32, cor, 3.0)
	draw_circle(c - Vector2(raio, raio) * 0.32, raio * 0.26, Color(1, 1, 1, 0.5 if ligado else 0.12))
	var letra := int(clampf(size.y * 0.17, 17, 26))
	draw_string(FONTE, Vector2(0, size.y - 15), texto, HORIZONTAL_ALIGNMENT_CENTER, size.x, letra, Color(1, 0.96, 0.9) if ligado else Color(0.78, 0.74, 0.72))
	if tecla != "" and not DisplayServer.is_touchscreen_available():
		draw_string(FONTE, Vector2(size.x - 22, 26), tecla, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1, 1, 1, 0.35))
