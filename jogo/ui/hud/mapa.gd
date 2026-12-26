class_name Mapa
extends Control
## Planta da pizzaria com um botão por câmera.

signal escolheu(sala: StringName)

const FONTE := preload("res://ui/fontes/ShareTechMono.ttf")
## sala: [número, nome, retângulo em proporção do mapa]
const SALAS := {
	&"palco": [1, "Palco", Rect2(0.34, 0.02, 0.32, 0.19)],
	&"salao": [2, "Salão", Rect2(0.27, 0.27, 0.46, 0.27)],
	&"deposito": [7, "Depósito", Rect2(0.0, 0.02, 0.24, 0.19)],
	&"oficina": [5, "Oficina", Rect2(0.0, 0.27, 0.22, 0.22)],
	&"duto": [6, "Duto", Rect2(0.78, 0.27, 0.22, 0.17)],
	&"corredor_e": [3, "Corr. E", Rect2(0.10, 0.60, 0.22, 0.26)],
	&"corredor_d": [4, "Corr. D", Rect2(0.68, 0.60, 0.22, 0.26)],
}
const VOCE := Rect2(0.38, 0.72, 0.24, 0.20)
const LIGACOES := [[Vector2(0.11, 0.21), Vector2(0.11, 0.27)], [Vector2(0.5, 0.21), Vector2(0.5, 0.27)], [Vector2(0.22, 0.38), Vector2(0.27, 0.38)], [Vector2(0.73, 0.36), Vector2(0.78, 0.36)],
	[Vector2(0.30, 0.54), Vector2(0.24, 0.60)], [Vector2(0.70, 0.54), Vector2(0.76, 0.60)], [Vector2(0.32, 0.80), Vector2(0.38, 0.80)], [Vector2(0.62, 0.80), Vector2(0.68, 0.80)],
	[Vector2(0.95, 0.44), Vector2(0.95, 0.95)], [Vector2(0.95, 0.95), Vector2(0.5, 0.95)], [Vector2(0.5, 0.95), Vector2(0.5, 0.92)]]

var atual: StringName = &"palco"
var _t := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		for id: StringName in SALAS:
			if _ret(SALAS[id][2]).grow(9).has_point(ev.position):
				escolheu.emit(id)
				accept_event()
				return


func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not ev.is_pressed() or ev.is_echo():
		return
	var n: int = ev.keycode - KEY_0
	for id: StringName in SALAS:
		if SALAS[id][0] == n:
			escolheu.emit(id)


func _ret(r: Rect2) -> Rect2:
	return Rect2(r.position * size, r.size * size)


func _draw() -> void:
	var tinta := Color(0.92, 0.9, 0.86, 0.85)
	for l: Array in LIGACOES:
		draw_line(l[0] * size, l[1] * size, Color(tinta, 0.5), 3.0)
	var letra := int(clampf(size.x * 0.045, 15, 26))
	for id: StringName in SALAS:
		var r := _ret(SALAS[id][2])
		var sel := id == atual
		draw_rect(r, Color(0.02, 0.02, 0.03, 0.72))
		if sel:
			draw_rect(r, Color(0.35, 0.75, 0.32, 0.55 + 0.2 * sin(_t * 6.0)))
		draw_rect(r, tinta, false, 2.5)
		draw_string(FONTE, r.position + Vector2(0, r.size.y / 2 - 2), "CAM %d" % SALAS[id][0], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, letra, Color.WHITE)
		draw_string(FONTE, r.position + Vector2(0, r.size.y / 2 + letra - 4), SALAS[id][1], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(letra * 0.82), Color(tinta, 0.8))
	var v := _ret(VOCE)
	draw_rect(v, Color(0.45, 0.06, 0.09, 0.75))
	draw_rect(v, tinta, false, 2.5)
	draw_string(FONTE, v.position + Vector2(0, v.size.y / 2 + letra * 0.35), "Você", HORIZONTAL_ALIGNMENT_CENTER, v.size.x, letra, Color.WHITE)
