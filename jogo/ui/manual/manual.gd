extends Control
## O manual de sobrevivência: um livro para folhear.
## Tela deitada mostra duas páginas abertas; em pé, uma. Tocar na página aproxima, e aí dá para arrastar.

const TOTAL := 21
const PAGINA := "res://ui/manual/paginas/%02d.webp"
const PROPORCAO := 1755.0 / 1241.0 ## altura de uma página para cada 1 de largura
const PERTO_DEITADO := 0.72 ## largura da página aproximada, em proporção da tela
const PERTO_EM_PE := 1.7

var pagina := 1      ## a da esquerda, quando há duas
var perto := false
var _desvio := Vector2.ZERO ## quanto a página aproximada foi arrastada
var _foco := 0       ## qual das duas foi aproximada: 0 esquerda, 1 direita
var _apertou := Vector2.INF
var _arrastou := false
var _virada: Tween

@onready var folhas: Array[TextureRect] = [$Livro/Esquerda, $Livro/Direita]
@onready var livro: Control = $Livro
@onready var numero: Label = $Barra/Numero
@onready var barra: Control = $Barra


func _ready() -> void:
	$Barra/Voltar.pressed.connect(_sair)
	$Barra/Antes.pressed.connect(virar.bind(-1))
	$Barra/Depois.pressed.connect(virar.bind(1))
	livro.gui_input.connect(_no_livro)
	Tela.formato_mudou.connect(_ao_girar_tela)
	Som.laco("menu", -12, 1.0)
	_mostrar()


func _exit_tree() -> void:
	Som.parar_tudo()


## A capa e a última página ficam sozinhas; as outras, aos pares: 2-3, 4-5...
func paginas() -> Array[int]:
	if Tela.em_pe or pagina == 1:
		return [pagina]
	var a := pagina - pagina % 2
	if a == TOTAL:
		return [a]
	return [a, a + 1]


func virar(d: int) -> void:
	var p := paginas()
	var nova := p[0] - 1 if d < 0 else p[-1] + 1
	if nova < 1 or nova > TOTAL:
		return
	pagina = nova
	_desvio = Vector2.ZERO
	_foco = 0
	Som.tocar("pagina", 0, -6, randf_range(0.92, 1.08))
	_mostrar()
	if _virada:
		_virada.kill()
	_virada = create_tween()
	_virada.tween_property(livro, "modulate:a", 1.0, 0.22).from(0.25)


func aproximar(lado := 0) -> void:
	perto = not perto
	_foco = lado
	_desvio = Vector2.ZERO
	_arrumar()


func _ao_girar_tela() -> void:
	perto = false
	_mostrar()


func _mostrar() -> void:
	var p := paginas()
	for i in folhas.size():
		folhas[i].visible = i < p.size()
		folhas[i].texture = load(PAGINA % p[i]) if i < p.size() else null
	numero.text = ("%d de %d" % [p[0], TOTAL]) if p.size() == 1 else ("%d e %d de %d" % [p[0], p[1], TOTAL])
	$Barra/Antes.disabled = p[0] == 1
	$Barra/Depois.disabled = p[-1] == TOTAL
	_arrumar()


func _arrumar() -> void:
	var t := Tela.area()
	var m := 14.0
	var alto := 64.0
	var margem := 0.0
	var tela := Vector2(DisplayServer.screen_get_size())
	if OS.has_feature("mobile") and tela.y > 0.0:
		var s := DisplayServer.get_display_safe_area()
		margem = maxf(0.0, (tela.y - s.end.y) / tela.y * t.y)
	var largura := minf(t.x - 2 * m, 860.0)
	barra.position = Vector2((t.x - largura) / 2.0, t.y - m - margem - alto)
	barra.size = Vector2(largura, alto)
	livro.position = Vector2.ZERO
	livro.size = Vector2(t.x, barra.position.y - m)
	var n := paginas().size()
	var area := livro.size
	if not perto:
		var h := minf(area.y - m, (area.x - 2 * m) / n * PROPORCAO)
		var l := h / PROPORCAO
		var x := (area.x - l * n) / 2.0
		for i in n:
			folhas[i].position = Vector2(x + l * i, m + (area.y - m - h) / 2.0)
			folhas[i].size = Vector2(l, h)
		return
	var l := t.x * (PERTO_EM_PE if Tela.em_pe else PERTO_DEITADO)
	var h := l * PROPORCAO
	# começa no alto da página tocada; a vizinha continua do lado
	var x0 := (area.x - l) / 2.0 - _foco * l
	if Tela.em_pe:
		x0 = m
	var x_min := minf(x0, area.x - l * n - m)
	_desvio.x = clampf(_desvio.x, x_min - x0, maxf(0.0, m - x0))
	_desvio.y = clampf(_desvio.y, minf(0.0, area.y - h - m), 0.0)
	for i in n:
		folhas[i].position = Vector2(x0 + l * i, m) + _desvio
		folhas[i].size = Vector2(l, h)


## Toque aproxima ou afasta. Arrastar move a página de perto e, de longe, vira a folha.
func _no_livro(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_apertou = ev.position
				_arrastou = false
			elif _apertou != Vector2.INF:
				var d: Vector2 = ev.position - _apertou
				_apertou = Vector2.INF
				if not _arrastou:
					aproximar(1 if folhas[1].visible and ev.position.x > folhas[1].position.x else 0)
				elif not perto and absf(d.x) > 60.0 and absf(d.x) > absf(d.y):
					virar(-1 if d.x > 0.0 else 1)
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var d := -1 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if perto:
				_mover(Vector2(0, -90 * d))
			else:
				virar(d)
	elif ev is InputEventMouseMotion and _apertou != Vector2.INF:
		if ev.position.distance_to(_apertou) > 14.0:
			_arrastou = true
		if perto and _arrastou:
			_mover(ev.relative)


func _mover(d: Vector2) -> void:
	_desvio += d
	_arrumar()


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		if perto:
			aproximar()
		else:
			_sair()
	elif ev.is_action_pressed("ui_left"):
		virar(-1)
	elif ev.is_action_pressed("ui_right"):
		virar(1)
	elif ev.is_action_pressed("ui_accept"):
		aproximar(_foco)
	elif perto and ev.is_action_pressed("ui_up", true):
		_mover(Vector2(0, 90))
	elif perto and ev.is_action_pressed("ui_down", true):
		_mover(Vector2(0, -90))


func _sair() -> void:
	Som.tocar("ui_ok")
	Tela.ir("res://ui/menu/menu.tscn")
