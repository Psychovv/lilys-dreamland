class_name Mapa
extends Control
## Planta da pizzaria com um botão por câmera.

signal escolheu(sala: StringName)

## Letras de 5 pixels de altura, desenhadas à mão para o número não se confundir.
const LETRAS := {
	"C": ["#####", "#", "#", "#", "#####"], "A": ["#####", "#   #", "#####", "#   #", "#   #"], "M": ["#   #", "## ##", "# # #", "#   #", "#   #"],
	"V": ["#   #", "#   #", "#   #", " # # ", "  #  "], "O": ["#####", "#   #", "#   #", "#   #", "#####"], "Ê": ["####", "#", "###", "#", "####"],
	"0": ["####", "#  #", "#  #", "#  #", "####"], "1": [" ##", "# #", "  #", "  #", "  #"], "2": ["####", "   #", "####", "#", "####"],
	"3": ["####", "   #", " ###", "   #", "####"], "4": ["#  #", "#  #", "####", "   #", "   #"], "5": ["####", "#", "####", "   #", "####"],
	"6": ["####", "#", "####", "#  #", "####"], "7": ["####", "   #", "  # ", " #  ", " #  "], "8": ["####", "#  #", "####", "#  #", "####"], "9": ["####", "#  #", "####", "   #", "####"]}
## sala: [número, nome, retângulo da sala, lugar da câmera], tudo em proporção do mapa.
## O escritório olha para a esquerda do mapa, de frente para o salão. Por isso o corredor direito fica em cima.
## A ordem é a do desenho: a ventilação passa por cima do playground.
const SALAS := {
	&"oficina": [5, "Oficina", Rect2(0.338, 0.003, 0.660, 0.297), Vector2(0.930, 0.150)],
	&"corredor_f": [11, "Corredor dos fundos", Rect2(0.865, 0.304, 0.133, 0.540), Vector2(0.931, 0.700)],
	&"palco": [1, "Palco", Rect2(0.000, 0.485, 0.106, 0.247), Vector2(0.130, 0.653)],
	&"salao": [2, "Salão", Rect2(0.106, 0.432, 0.396, 0.412), Vector2(0.186, 0.511)],
	&"sala_jogos": [8, "Sala de jogos", Rect2(0.106, 0.849, 0.396, 0.151), Vector2(0.134, 0.914)],
	&"corredor_e": [3, "Corredor esquerdo", Rect2(0.505, 0.741, 0.356, 0.103), Vector2(0.846, 0.788)],
	&"festas": [12, "Sala de festas", Rect2(0.505, 0.849, 0.356, 0.151), Vector2(0.810, 0.914)],
	&"playground": [9, "Playground", Rect2(0.505, 0.435, 0.242, 0.304), Vector2(0.622, 0.461)],
	&"duto": [6, "Ventilação", Rect2(0.505, 0.576, 0.224, 0.046), Vector2(0.738, 0.597)],
	&"corredor_d": [4, "Corredor direito", Rect2(0.505, 0.304, 0.356, 0.126), Vector2(0.843, 0.365)],
	&"cozinha": [10, "Cozinha", Rect2(0.106, 0.210, 0.231, 0.220), Vector2(0.151, 0.244)],
	&"estoque": [7, "Depósito", Rect2(0.340, 0.210, 0.162, 0.220), Vector2(0.475, 0.396)],
}
## a oficina faz um L em volta do depósito
const PAREDE_OFICINA := [Vector2(0.505, 0.300), Vector2(0.998, 0.300), Vector2(0.998, 0.002), Vector2(0.338, 0.002), Vector2(0.338, 0.206), Vector2(0.505, 0.206), Vector2(0.505, 0.300)]
const VOCE := Rect2(0.753, 0.435, 0.108, 0.304)
const PROPORCAO := 0.70 ## altura do mapa para cada 1 de largura

var atual: StringName = &"palco"
var _onda := -1.0 ## o áudio se espalhando a partir da câmera, de 0 a 1
var _onda_sala: StringName
var _t := 0.0


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_t += delta
		if _onda >= 0.0:
			_onda = _onda + delta * 0.8 if _onda < 1.0 else -1.0
		queue_redraw()


## Mostra de onde saiu o áudio.
func tocar(sala: StringName) -> void:
	_onda = 0.0
	_onda_sala = sala


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		var id := _sala_em(ev.position)
		if id != &"":
			escolheu.emit(id)
			accept_event()


## O botão tocado; fora deles, vale a sala tocada.
func _sala_em(p: Vector2) -> StringName:
	var achou: StringName = &""
	for id: StringName in SALAS:
		if _ret(SALAS[id][2]).has_point(p):
			achou = id
	for id: StringName in SALAS:
		if _ret_botao(id).grow(4).has_point(p):
			achou = id
	return achou


## Teclas 1 a 9, 0 para a câmera 10, - para a 11 e = para a 12.
func _unhandled_key_input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not ev.is_pressed() or ev.is_echo():
		return
	var n: int = 12 if ev.physical_keycode == KEY_EQUAL or ev.keycode == KEY_EQUAL else 11 if ev.physical_keycode == KEY_MINUS or ev.keycode in [KEY_MINUS, KEY_KP_SUBTRACT] else (10 if ev.keycode == KEY_0 else ev.keycode - KEY_0)
	for id: StringName in SALAS:
		if SALAS[id][0] == n:
			escolheu.emit(id)


func _ret(r: Rect2) -> Rect2:
	return Rect2(r.position * size, r.size * size)


func _botao() -> Vector2:
	return Vector2(size.x * 0.102, size.x * 0.069)


## Botão da câmera, no lugar dela mas sem passar da parede da sala. O da ventilação fica em cima da parede, como na planta.
func _ret_botao(id: StringName) -> Rect2:
	var b := _botao()
	if id == &"duto":
		return Rect2(SALAS[id][3] * size - b / 2.0, b)
	var r := _ret(SALAS[id][2])
	var folga := (r.size - b - Vector2(8, 8)).max(Vector2.ZERO)
	var p := (SALAS[id][3] * size - b / 2.0 as Vector2).clamp(r.get_center() - b / 2.0 - folga / 2.0, r.get_center() - b / 2.0 + folga / 2.0)
	return Rect2(p, b)


## Só linhas finas e caixinhas cinza, como um monitor velho. O nome da sala fica no HUD, em cima do mapa.
func _draw() -> void:
	var tinta := Color(0.95, 0.95, 0.95, 0.9)
	for id: StringName in SALAS:
		var r := _ret(SALAS[id][2])
		var pontos := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.end, r.position + Vector2(0, r.size.y), r.position])
		if id == &"oficina":
			pontos.clear()
			for p: Vector2 in PAREDE_OFICINA:
				pontos.append(p * size)
		draw_colored_polygon(pontos.slice(0, -1), Color(0, 0, 0, 0.28))
		draw_polyline(pontos, tinta, 2.0)
	var v := _ret(VOCE)
	draw_rect(v, Color(0, 0, 0, 0.28))
	draw_rect(v, tinta, false, 2.0)
	var px := maxf(2.0, floorf(size.x * 0.0046))
	var meio := (v.position + v.size * Vector2(0.5, 0.16)).round()
	_letras("VOCÊ", meio - Vector2(11.5, 2.5) * px, px)
	draw_rect(Rect2(meio + Vector2(7.5, -4.5) * px, Vector2(2, 1) * px), Color.WHITE) # chapéu do Ê
	draw_rect(Rect2(meio + Vector2(-2, 5) * px, Vector2(4, 4) * px), Color.WHITE)
	for id: StringName in SALAS:
		var b := _ret_botao(id)
		var cinza := Color(0.27, 0.27, 0.28)
		if id == atual: # pisca devagar entre dois verdes
			cinza = Color(0.52, 0.72, 0.06) if fmod(_t, 1.0) < 0.6 else Color(0.36, 0.50, 0.05)
		draw_rect(b, cinza)
		draw_rect(b, tinta, false, 2.0)
		var canto := (b.get_center() - Vector2(9.5, 6.5) * px).round()
		_letras("CAM", canto, px)
		_letras(str(SALAS[id][0]), canto + Vector2(0, 8) * px, px)
	if _onda >= 0.0:
		for i in 3:
			var k := _onda * 1.4 - i * 0.2
			if k > 0.0 and k < 1.0:
				draw_arc(_ret_botao(_onda_sala).get_center(), size.x * (0.05 + 0.14 * k), 0.0, TAU, 40, Color(0.52, 0.72, 0.06, 1.0 - k), 2.0)


func _letras(texto: String, p: Vector2, px: float) -> void:
	for l in texto:
		var largura := 0
		for y in 5:
			var linha: String = LETRAS[l][y]
			largura = maxi(largura, linha.length())
			for x in linha.length():
				if linha[x] == "#":
					draw_rect(Rect2(p + Vector2(x, y) * px, Vector2.ONE * px), Color.WHITE)
		p.x += (largura + 1) * px
