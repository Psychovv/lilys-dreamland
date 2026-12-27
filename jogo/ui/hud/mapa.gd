class_name Mapa
extends Control
## Planta da pizzaria com um botão por câmera.

signal escolheu(sala: StringName)

const FONTE := preload("res://ui/fontes/ShareTechMono.ttf")
## sala: [número, nome, retângulo da sala, lugar da câmera], tudo em proporção do mapa.
## A ordem é a do desenho: a ventilação passa por cima do playground.
const SALAS := {
	&"oficina": [5, "Oficina", Rect2(0.392, 0.700, 0.606, 0.297), Vector2(0.973, 0.932)],
	&"palco": [1, "Palco", Rect2(0.000, 0.268, 0.123, 0.247), Vector2(0.151, 0.347)],
	&"salao": [2, "Salão", Rect2(0.123, 0.156, 0.459, 0.412), Vector2(0.216, 0.489)],
	&"sala_jogos": [8, "Sala de jogos", Rect2(0.123, 0.000, 0.459, 0.151), Vector2(0.155, 0.086)],
	&"corredor_e": [3, "Corredor esquerdo", Rect2(0.586, 0.156, 0.413, 0.103), Vector2(0.981, 0.212)],
	&"playground": [9, "Playground", Rect2(0.586, 0.261, 0.281, 0.304), Vector2(0.722, 0.539)],
	&"duto": [6, "Ventilação", Rect2(0.586, 0.378, 0.260, 0.046), Vector2(0.856, 0.403)],
	&"corredor_d": [4, "Corredor direito", Rect2(0.586, 0.570, 0.413, 0.126), Vector2(0.978, 0.635)],
	&"cozinha": [10, "Cozinha", Rect2(0.123, 0.570, 0.268, 0.220), Vector2(0.175, 0.756)],
	&"estoque": [7, "Estoque", Rect2(0.394, 0.570, 0.188, 0.220), Vector2(0.551, 0.604)],
}
## onde escrever o nome de cada sala, longe dos botões
const NOMES := {&"palco": Vector2(0.061, 0.462), &"salao": Vector2(0.357, 0.330), &"sala_jogos": Vector2(0.357, 0.078), &"corredor_e": Vector2(0.736, 0.206), &"playground": Vector2(0.725, 0.320), &"duto": Vector2(0.699, 0.400), &"corredor_d": Vector2(0.736, 0.634), &"cozinha": Vector2(0.257, 0.650), &"estoque": Vector2(0.487, 0.712), &"oficina": Vector2(0.669, 0.867)}
## a oficina faz um L em volta do estoque
const PAREDE_OFICINA := [Vector2(0.586, 0.700), Vector2(0.998, 0.700), Vector2(0.998, 0.998), Vector2(0.392, 0.998), Vector2(0.392, 0.794), Vector2(0.586, 0.794), Vector2(0.586, 0.700)]
const VOCE := Rect2(0.874, 0.261, 0.125, 0.304)
const PROPORCAO := 0.81 ## altura do mapa para cada 1 de largura

var atual: StringName = &"palco"
var _t := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		queue_redraw()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var id := _sala_em(ev.position)
		if id != &"":
			escolheu.emit(id)
			accept_event()


## O botão de câmera mais perto do toque; longe de todos, vale a sala tocada.
func _sala_em(p: Vector2) -> StringName:
	var achou: StringName = &""
	var perto := _botao().x * 0.62
	for id: StringName in SALAS:
		var d := (_ret_botao(id).get_center()).distance_to(p)
		if d < perto:
			perto = d
			achou = id
	if achou == &"":
		for id: StringName in SALAS:
			if _ret(SALAS[id][2]).has_point(p):
				achou = id
	return achou


## Teclas 1 a 9 e 0 para a câmera 10.
func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not ev.is_pressed() or ev.is_echo():
		return
	var n: int = ev.keycode - KEY_0
	for id: StringName in SALAS:
		if SALAS[id][0] % 10 == n:
			escolheu.emit(id)


func _ret(r: Rect2) -> Rect2:
	return Rect2(r.position * size, r.size * size)


func _botao() -> Vector2:
	return Vector2(size.x * 0.098, size.x * 0.064)


## Botão da câmera, no lugar dela mas sem passar da parede da sala. O da ventilação fica em cima da parede, como na planta.
func _ret_botao(id: StringName) -> Rect2:
	var b := _botao()
	if id == &"duto":
		return Rect2(SALAS[id][3] * size - b / 2.0, b)
	var r := _ret(SALAS[id][2])
	var folga := (r.size - b - Vector2(8, 8)).max(Vector2.ZERO)
	var p := (SALAS[id][3] * size - b / 2.0 as Vector2).clamp(r.get_center() - b / 2.0 - folga / 2.0, r.get_center() - b / 2.0 + folga / 2.0)
	return Rect2(p, b)


func _draw() -> void:
	var tinta := Color(0.92, 0.9, 0.86, 0.85)
	var letra := int(clampf(size.x * 0.030, 11, 22))
	for id: StringName in SALAS:
		var r := _ret(SALAS[id][2])
		var pontos := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), r.position])
		if id == &"oficina":
			pontos.clear()
			for p: Vector2 in PAREDE_OFICINA:
				pontos.append(p * size)
		var duto := id == &"duto"
		draw_colored_polygon(pontos.slice(0, -1), Color(0.02, 0.05, 0.03, 0.85) if duto else Color(0.02, 0.02, 0.03, 0.72))
		if id == atual:
			draw_colored_polygon(pontos.slice(0, -1), Color(0.35, 0.75, 0.32, 0.30 + 0.12 * sin(_t * 6.0)))
		draw_polyline(pontos, Color(0.35, 0.68, 0.38, 0.95) if duto else tinta, 2.0)
	var v := _ret(VOCE)
	draw_rect(v, Color(0.45, 0.06, 0.09, 0.75))
	draw_rect(v, tinta, false, 2.0)
	_escrever("Você", v.position + v.size * Vector2(0.5, 0.78), v.size.x, letra + 2, Color.WHITE)
	for id: StringName in SALAS:
		_escrever(SALAS[id][1], NOMES[id] * size, size.x, letra, Color(tinta, 0.9))
	for id: StringName in SALAS:
		var b := _ret_botao(id)
		var sel := id == atual
		draw_rect(b, Color(0.30, 0.72, 0.28) if sel else Color(0.13, 0.08, 0.04, 0.95))
		draw_rect(b, Color(0.8, 1.0, 0.75) if sel else Color(0.95, 0.52, 0.16), false, 2.0)
		_escrever(str(SALAS[id][0]), b.get_center(), b.size.x, int(b.size.y * 0.78), Color.WHITE)


func _escrever(texto: String, centro: Vector2, largura: float, tamanho: int, cor: Color) -> void:
	draw_string(FONTE, centro + Vector2(-largura / 2.0, tamanho * 0.34), texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, cor)
