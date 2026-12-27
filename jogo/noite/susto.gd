class_name Susto
extends Node3D
## O bote na cara do jogador, em tempo real, preso na câmera.

signal terminou

const DURACAO := 1.35

var _b: Animatronico
var _cam: Camera3D
var _t := -1.0
var _fov := 0.0
var _base: Transform3D


func _ready() -> void:
	# luzes do susto: uma quente por baixo, vermelha de um lado e fria do outro
	for l: Array in [[Vector3(0.1, -0.5, -0.05), Color(1, 0.86, 0.72), 1.5, 2.2], [Vector3(-1.1, 0.45, -1.1), Color(1, 0.16, 0.12), 3.4, 3.2], [Vector3(1.1, 0.25, -1.2), Color(0.42, 0.4, 1), 2.6, 3.2]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = l[3]
		add_child(o)
	visible = false


func atacar(b: Animatronico, ficha: Personagem, cam: Camera3D) -> void:
	_b = b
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
	b.olho_acoes("tamanho", 0.45)
	b.olho_acoes("brilho", 0.0)
	b.expressao(&"susto", true)
	Som.tocar_stream(ficha.som_susto, 0, 2.0)
	Input.vibrate_handheld(900)
	_quadro()


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _t >= DURACAO:
		_t = -1.0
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
	var forca := (0.3 if Estado.menos_flashes else 1.0) * smoothstep(0.08, 0.25, _t)
	var treme := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.016 * forca
	_cam.global_transform = _base
	_cam.translate_object_local(treme)
	_cam.rotate_object_local(Vector3.BACK, randf_range(-0.028, 0.028) * forca)
	_cam.fov = 64.0
	global_transform = _base
	var q := Poses.bote(_b.id, _t)
	_b.global_basis = _base.basis
	_b.posar(q.pose, true)
	# em tela estreita ele fica um pouco mais longe para o rosto caber
	var tam := get_viewport().get_visible_rect().size
	var aperto := clampf(1.25 * tam.y / maxf(tam.x, 1.0) * 0.62, 1.0, 1.5)
	var alvo := _base * Vector3(0, 0.055, -(float(q.distancia) * _b.porte + 0.05) * aperto)
	_b.global_position += alvo - _b.rosto()
