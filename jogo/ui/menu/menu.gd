extends Node3D
## Menu principal: um animatrônico na sua frente, os outros no palco, no escuro.
## De tempos em tempos ele tem um espasmo, e às vezes troca de lugar com outro.

const POSES: Array[Dictionary] = [
	{"cabeca": Vector3(4, 0, 0), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)},
	{"cabeca": Vector3(2, 24, 0), "bracoE": Vector3(-10, 10, 0), "bracoD": Vector3(-6, -8, 0), "boca": Vector3(8, 0, 0)},
	{"cabeca": Vector3(-6, -20, 6), "tronco": Vector3(8, 0, 0), "bracoD": Vector3(-70, -14, 0), "antebracoD": Vector3(-60, 0, 0), "boca": Vector3(4, 0, 0)},
	{"cabeca": Vector3(18, 6, 0), "tronco": Vector3(6, 0, 0), "bracoE": Vector3(-4, 6, 0), "bracoD": Vector3(-4, -6, 0)},
]
const ESPASMOS: Array[Dictionary] = [
	{"cabeca": Vector3(-14, 42, 10), "boca": Vector3(34, 0, 0), "avanco": Vector3(0, -34, 6), "palp": Vector3(-12, 0, 0)},
	{"cabeca": Vector3(8, -48, 0), "boca": Vector3(6, 0, 0)},
	{"cabeca": Vector3(-20, 0, 0), "tronco": Vector3(16, 0, 0), "boca": Vector3(40, 0, 0), "avanco": Vector3(0, -34, 6), "bracoE": Vector3(-88, 26, 0), "bracoD": Vector3(-80, -28, 0), "antebracoE": Vector3(-45, 0, 0), "antebracoD": Vector3(-50, 0, 0)},
	{"cabeca": Vector3(26, 0, 60)},
]
const AVISO := "Fangame gratuito e não oficial, inspirado em Five Nights at Freddy's.\nContém sustos e sons altos."
const FILA := {0: Vector3(-1.75, 0.44, -1.2), 1: Vector3(-0.62, 0.44, -1.55), 2: Vector3(0.62, 0.44, -1.5), 3: Vector3(1.75, 0.44, -1.1), 4: Vector3(0.05, 0.44, -1.75)}
const LADO_CORUJA := Vector3(-2.75, 0, 0.1)

var bonecos := {}
var frente := "lily"
var _relogio := 5.0
var _espasmo := 0.0
var _chiado := 0.0
var _mira := Vector2.ZERO
var _t := 0.0

@onready var camera: Camera3D = $Camera
@onready var palco: Sala = $Palco
@onready var chave: SpotLight3D = $Chave
@onready var pos: ShaderMaterial = $Acabamento/Pano.material
@onready var lista: VBoxContainer = $Ui/Raiz/Lista
@onready var titulo: Label = $Ui/Raiz/Titulo


func _ready() -> void:
	get_tree().paused = false
	palco.mau_contato = 0.0
	for id in Elenco.ORDEM:
		var b: Animatronico = Elenco.ficha(id).cena.instantiate()
		add_child(b)
		bonecos[id] = b
	_dispor("lily")
	$Ui/Raiz/Lista/Novo.pressed.connect(_novo)
	$Ui/Raiz/Lista/Continuar.pressed.connect(_continuar)
	$Ui/Raiz/Lista/Personalizada.pressed.connect(func() -> void: _ir("res://ui/personalizada/personalizada.tscn"))
	$Ui/Raiz/Lista/Extras.pressed.connect(func() -> void: _ir("res://ui/extras/extras.tscn"))
	for n: String in ["Personalizada", "Extras"]: # só para quem passou da noite 5
		lista.get_node(n).visible = Estado.venceu_tudo
	$Ui/Raiz/Lista/Manual.pressed.connect(func() -> void: _ir("res://ui/manual/manual.tscn"))
	$Ui/Raiz/Lista/Opcoes.pressed.connect(_opcoes)
	$Ui/Raiz/Lista/Sair.pressed.connect(func() -> void: get_tree().quit())
	$Ui/Raiz/Lista/Sair.visible = not OS.has_feature("mobile")
	$Ui/Opcoes.fechou.connect(_fechou_opcoes)
	for b: Button in lista.get_children():
		b.set_meta("texto", b.text)
		b.mouse_entered.connect(b.grab_focus)
		b.focus_entered.connect(_marcar)
	_atualizar_continuar()
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()
	Som.laco("menu", -5, 2.0)
	(lista.get_node("Continuar") if Estado.noite_atual > 1 else lista.get_node("Novo")).grab_focus()


func _exit_tree() -> void:
	Som.parar_tudo()


func _atualizar_continuar() -> void:
	var b: Button = lista.get_node("Continuar")
	b.disabled = Estado.noite_atual <= 1 and not Estado.venceu_tudo
	b.focus_mode = Control.FOCUS_NONE if b.disabled else Control.FOCUS_ALL
	$Ui/Raiz/Lista/Continuar/Noite.text = "" if b.disabled else "Noite %d" % Estado.noite_atual
	$Ui/Raiz/Estrela.visible = Estado.venceu_tudo
	if Estado.recorde >= Estado.NIVEL_MAXIMO * Estado.niveis.size():
		$Ui/Raiz/Estrela.text = "★ cinco noites   ★ todos no 20"


func _marcar() -> void:
	Som.tocar("ui_passar", 0, -6)
	await get_tree().process_frame
	for b: Button in lista.get_children():
		b.text = (">> " if b.has_focus() else "") + String(b.get_meta("texto"))


func _arrumar() -> void:
	var t := Tela.area()
	if Tela.em_pe:
		var y := t.y * (0.42 if Estado.venceu_tudo else 0.50) # com os dois itens a mais a lista sobe
		titulo.position = Vector2(40, y)
		titulo.add_theme_font_size_override("font_size", 96)
		lista.position = Vector2(46, y + 236)
		lista.size.x = t.x - 92
		$Ui/Raiz/Sombra.anchor_right = 1.0
		$Ui/Raiz/Sombra.texture.fill_from = Vector2(0.5, 1.0)
		$Ui/Raiz/Sombra.texture.fill_to = Vector2(0.5, 0.30)
		camera.fov = 58
	else:
		var cheio := Estado.venceu_tudo # com os dois itens a mais, o título encolhe
		titulo.position = Vector2(72, t.y * (0.06 if cheio else 0.09))
		titulo.add_theme_font_size_override("font_size", 84 if cheio else 104)
		lista.position = Vector2(80, t.y * 0.06 + 196 if cheio else t.y * 0.09 + 262)
		lista.size.x = 480
		$Ui/Raiz/Sombra.texture.fill_from = Vector2(0.0, 0.5)
		$Ui/Raiz/Sombra.texture.fill_to = Vector2(0.62, 0.5)
		camera.fov = 46
	var r: Label = $Ui/Raiz/Rodape
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.text = AVISO.replace("\n", " ") if not Tela.em_pe else AVISO
	r.size = Vector2.ZERO
	r.position = Vector2(titulo.position.x + 8, t.y - (30 + 24 * (2 if Tela.em_pe else 1)))
	$Ui/Raiz/Estrela.position = titulo.position + Vector2(4, -34)


## Põe `id` na frente e os outros no palco. A coruja não cabe lá: fica no chão, de lado.
func _dispor(id: String) -> void:
	frente = id
	var n := 0
	for o: String in bonecos:
		var b: Animatronico = bonecos[o]
		b.alvo_olhar = camera
		if o == id:
			b.position = palco.position + Vector3(0.0, 0, 1.35 - (b.porte - 1.0) * 0.9)
			b.rotation_degrees.y = -14.0
			b.tiques = 0.8
			b.rapidez = 9.0
			b.olho_acoes("brilho", 0.05)
			b.posar(POSES[randi() % POSES.size()], true)
		elif o == "coruja":
			b.position = palco.position + LADO_CORUJA
			b.rotation_degrees.y = 34.0
			b.tiques = 0.2
			b.olho_acoes("brilho", 0.5)
			b.posar({"tronco": Vector3(16, 0, 0), "cabeca": Vector3(-6, 20, 0), "bracoE": Vector3(-8, 10, 0), "bracoD": Vector3(-8, -10, 0)}, true)
		else:
			b.position = palco.position + FILA[n]
			b.rotation_degrees.y = [14.0, 6.0, -6.0, -14.0, 0.0][n]
			b.tiques = 0.35
			b.olho_acoes("brilho", 0.5)
			b.posar({"cabeca": Vector3(10, [8, -10, 12, -6, 5][n], 0), "bracoE": Vector3(-6, 7, 0), "bracoD": Vector3(-6, -7, 0)}, true)
			n += 1


func _process(delta: float) -> void:
	_t += delta
	_chiado = maxf(0.0, _chiado - delta * 2.4)
	_relogio -= delta
	_espasmo -= delta
	if _relogio <= 0.0:
		_relogio = randf_range(3.2, 7.5)
		_evento()
	var b: Animatronico = bonecos[frente]
	if _espasmo > 0.0 and not Estado.menos_flashes:
		b.rotation_degrees.y = -14.0 + randf_range(-2.0, 2.0)
		chave.light_energy = randf_range(0.4, 4.2)
	else:
		chave.light_energy = lerpf(chave.light_energy, 2.5 + 0.35 * sin(_t * 1.7) + (randf_range(-0.8, 0) if randf() < 0.05 else 0.0), 0.25)
	# a câmera acompanha o rosto de quem está na frente
	var rosto := b.rosto()
	var alvo := Vector3(palco.position.x, clampf(rosto.y, 1.35, 1.95 if b.porte <= 1.0 else 2.6), rosto.z)
	var desvio := Vector3(0.0, 0.36, 0) if Tela.em_pe else Vector3(-0.46, -0.05, 0)
	desvio *= b.porte
	var de := alvo + desvio * Vector3(1, -1, 1) + Vector3(sin(_t * 0.23) * 0.04 + _mira.x * 0.05, sin(_t * 0.31) * 0.02 - _mira.y * 0.03, (1.5 if not Tela.em_pe else 1.62) * b.porte)
	camera.global_position = camera.global_position.lerp(de, 1.0 - exp(-4.0 * delta)) if _t > 0.1 else de
	camera.look_at(alvo + desvio * Vector3(1, -1, 1) + Vector3(-_mira.x * 0.02, 0, 0))
	pos.set_shader_parameter("chiado", _chiado * _chiado * 0.85 + 0.015)


func _evento() -> void:
	var b: Animatronico = bonecos[frente]
	if randf() < 0.36:
		# troca quem está na frente (a Lily aparece mais)
		_chiado = 1.0
		Som.tocar("estatica", 0, -20)
		var outros := Elenco.ORDEM.filter(func(o: String) -> bool: return o != frente)
		_dispor("lily" if frente != "lily" and randf() < 0.6 else outros.pick_random())
		return
	_espasmo = randf_range(0.12, 0.4)
	_chiado = maxf(_chiado, 0.45)
	Som.tocar("glitch", 0, -14, randf_range(0.7, 1.2))
	b.olho_acoes("tamanho", 0.5)
	b.posar(ESPASMOS.pick_random(), true)
	await get_tree().create_timer(_espasmo).timeout
	if is_inside_tree():
		b.olho_acoes("tamanho", 1.0)
		b.posar(POSES.pick_random(), true)


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion:
		_mira = (ev.position / Tela.area() - Vector2(0.5, 0.5)) * 2.0


func _ir(cena: String) -> void:
	Som.tocar("ui_ok")
	Tela.ir(cena)


func _novo() -> void:
	Estado.noite_atual = 1
	Estado.salvar()
	Estado.noite_escolhida = 1
	_ir("res://noite/noite.tscn")


func _continuar() -> void:
	Estado.noite_escolhida = Estado.noite_atual
	_ir("res://noite/noite.tscn")


func _opcoes() -> void:
	Som.tocar("ui_ok")
	lista.visible = false
	titulo.visible = false
	$Ui/Opcoes.abrir()


func _fechou_opcoes() -> void:
	lista.visible = true
	titulo.visible = true
	_atualizar_continuar()
	lista.get_node("Opcoes").grab_focus()
