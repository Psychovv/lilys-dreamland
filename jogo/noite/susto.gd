class_name Susto
extends Node3D
## O bote na cara do jogador, em tempo real, preso na câmera. A coreografia de cada um está em personagens/sustos.gd.

signal terminou

var _b: Animatronico
var _cam: Camera3D
var _t := -1.0
var _fov := 0.0
var _base: Transform3D
var _id := ""
var _grito: AudioStreamPlayer
var _luzes: Array[OmniLight3D] = []


func _ready() -> void:
	# uma luz dura de baixo e de lado, que deixa metade da cara no escuro, uma sobra fraca de frente e um fio de cor em cada borda
	for l: Array in [[Vector3(-0.42, -0.40, -0.02), Color(1, 0.95, 0.88), 2.3, 2.8], [Vector3(0.20, 0.10, 0.05), Color(0.80, 0.88, 1), 0.34, 2.6], [Vector3(-1.1, 0.45, -1.1), Color(1, 0.30, 0.22), 1.4, 3.2], [Vector3(1.1, 0.25, -1.2), Color(0.42, 0.45, 1), 1.5, 3.2]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		o.set_meta("forca", l[2])
		_luzes.append(o)
		add_child(o)
	visible = false


## O acabamento da tela, para o borrão de movimento. Quem dá é a Noite.
var pos: ShaderMaterial


## Com `por_baixo`, a Lily usa o segundo susto dela. Os outros só têm um. Com `dourada`, é o da Lily que não existe.
func atacar(b: Animatronico, ficha: Personagem, cam: Camera3D, por_baixo := false, dourada := false) -> void:
	_b = b
	b.chapa(Vector4.ZERO)
	_id = "ouro" if dourada else ("lily2" if por_baixo and b.id == "lily" else b.id)
	_cam = cam
	_base = cam.global_transform
	_fov = cam.fov
	_t = 0.0
	visible = true
	b.visible = true
	b.scale = Vector3.ONE
	b.tiques = 0.0
	b.quadros = 0.0
	b.encarar(Vector3.ZERO, 0.0)
	b.iluminar(Vector3.ZERO, Vector3.ZERO, Color.BLACK, 0)
	b.sombra.visible = false
	b.alvo_olhar = null
	b.persegue = 1.0
	b.olho_acoes("tamanho", 0.75)
	b.olho_acoes("brilho", 0.0)
	b.expressao(&"susto", true)
	_grito = Som.tocar("susto_lily2", 0, 0, 0.42) if dourada else Som.tocar("susto_lily2") if _id == "lily2" else Som.tocar_stream(ficha.som_susto)
	_grito.bus = &"Master" # fora do "jogo", que é mais baixo
	_grito.volume_db = 0.0 # o arquivo já está no teto: mais que isto só distorce
	Input.vibrate_handheld(900)
	_quadro()


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _t >= float(Sustos.DURACAO[_id]):
		if is_instance_valid(_grito): # o grito é cortado no meio, sem sumir aos poucos
			_grito.stop()
			_grito.queue_free()
		Som.tocar("estatica", 0.0, -4.0)
		_t = -1.0
		_borrar({}, {})
		_cam.global_transform = _base
		_cam.fov = _fov
		_b.olho_acoes("tamanho", 1.0)
		_b.tiques = 1.0
		_b.visible = false
		visible = false
		terminou.emit()
		return
	_quadro()


func _quadro() -> void:
	var q := Sustos.quadro(_id, _t)
	var forca := (0.3 if Estado.menos_flashes else 1.0) * float(q.treme)
	_cam.global_transform = _base
	_cam.translate_object_local(Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.012 * forca)
	_cam.rotate_object_local(Vector3.BACK, randf_range(-0.03, 0.03) * forca)
	_cam.fov = 64.0
	global_transform = _base
	for l in _luzes:
		l.light_energy = float(l.get_meta("forca")) * float(q.luz)
	_b.olho_acoes("brilho", q.get("brilho", 0.0))
	_b.global_basis = _base.basis * Basis(Vector3.BACK, deg_to_rad(q.giro))
	_b.persegue = q.get("olho", 1.0)
	_b.posar(q.pose, true)
	_borrar(Sustos.quadro(_id, maxf(0.0, _t - 1.0 / Sustos.QUADROS)), q)
	# em tela estreita ele fica um pouco mais longe para o rosto caber
	var tam := get_viewport().get_visible_rect().size
	var aperto := clampf(1.25 * tam.y / maxf(tam.x, 1.0) * 0.62, 1.0, 1.4)
	var dist := float(q.dist) * _b.porte * aperto
	var lugar: Vector2 = q.lugar * dist * tan(deg_to_rad(32.0))
	_b.global_position += _base * Vector3(lugar.x, lugar.y, -dist) - _b.rosto()


## O quanto o rosto girou, andou e cresceu de um quadro para o outro vira borrão. Vazio: imagem limpa.
func _borrar(antes: Dictionary, agora: Dictionary) -> void:
	if pos == null:
		return
	var gira := 0.0
	var zoom := 0.0
	var anda := Vector2.ZERO
	if not agora.is_empty():
		var tam := get_viewport().get_visible_rect().size
		var escala := Vector2(0.5 * tam.y / maxf(tam.x, 1.0), -0.5)
		gira = clampf(deg_to_rad(float(antes.giro) - float(agora.giro)) * 0.45, -0.17, 0.17)
		zoom = clampf(log(float(antes.dist) / float(agora.dist)) * 0.5, -0.16, 0.16)
		anda = (((agora.lugar as Vector2) - (antes.lugar as Vector2)) * escala * 0.5).limit_length(0.05)
		pos.set_shader_parameter("borra_centro", Vector2(0.5, 0.5) + (agora.lugar as Vector2) * escala)
	pos.set_shader_parameter("borra_giro", gira)
	pos.set_shader_parameter("borra_zoom", zoom)
	pos.set_shader_parameter("borra_anda", anda)
