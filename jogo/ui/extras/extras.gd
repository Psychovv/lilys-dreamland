extends Node3D
## Extras: os bonecos de perto. Arraste para girar, use a roda ou dois dedos para aproximar, troque a pose, ouça e veja o susto.
## Só aparece no menu para quem passou da noite 5.

const APRESENTACAO := {
	"lily": {"bracoE": Vector3(-20, 18, 0), "antebracoE": Vector3(-95, 0, 20), "cabeca": Vector3(0, -7, 8), "bracoD": Vector3(4, -10, 0)},
	"lola": {"bracoD": Vector3(-30, -14, 0), "antebracoD": Vector3(-60, 0, 0), "bracoE": Vector3(-8, 12, 0), "orelhaE2": Vector3(28, 0, 0)},
	"kiki": {"pescoco": Vector3(3, 8, 0), "cabeca": Vector3(2, -14, 8), "bracoE": Vector3(-12, 10, 0), "bracoD": Vector3(-12, -14, 0), "antebracoD": Vector3(-40, 0, 0)},
	"ed": {"tronco": Vector3(10, 6, 0), "cabeca": Vector3(4, 10, 0), "bracoE": Vector3(-18, 4, 0), "bracoD": Vector3(-16, 2, 0)},
	"coruja": {"tronco": Vector3(12, 3, 0), "cabeca": Vector3(-4, -13, 6), "boca": Vector3(8, 0, 0), "bracoE": Vector3(-14, 12, 0), "antebracoE": Vector3(-34, 0, 8), "bracoD": Vector3(-8, -14, 0), "antebracoD": Vector3(-52, 0, -14)},
	"cao": {"bracoE": Vector3(-52, 14, 0), "antebracoE": Vector3(-85, 0, 0), "bracoD": Vector3(-10, -12, 0), "antebracoD": Vector3(-35, 0, 0)},
}
const DESLIGADO := {"tronco": Vector3(12, 0, 0), "cabeca": Vector3(24, 6, 8), "bracoE": Vector3(-14, 5, 0), "bracoD": Vector3(-14, -5, 0), "boca": Vector3(10, 0, 0), "palp": Vector3(26, 0, 0)}
const BRACOS_ANDANDO := {"tronco": Vector3(8, 0, 0), "cabeca": Vector3(-4, 0, 0), "bracoE": Vector3(18, 7, 0), "antebracoE": Vector3(-16, 0, 0), "bracoD": Vector3(-30, -7, 0), "antebracoD": Vector3(-34, 0, 0)}
const NOMES_POSES := ["Apresentação", "Desligado", "Andando", "Atacando"]
const ZOOM := Vector2(0.38, 1.15) ## mais perto e mais longe

var indice := 0
var pose := 0
var zoom := 1.0
var boneco: Animatronico
var _giro := 0.0
var _vel := 0.35
var _assustando := false
var _dedos := {}
var _som: AudioStreamPlayer

@onready var camera: Camera3D = $Camera
@onready var susto: Susto = $Susto
@onready var painel: Control = $Ui/Raiz/Painel
@onready var lista: Control = $Ui/Raiz/Painel/Lista
@onready var pos: ShaderMaterial = $Acabamento/Pano.material


func _ready() -> void:
	$Palco.mau_contato = 0.0
	susto.pos = pos
	lista.get_node("Troca/Antes").pressed.connect(_mudar.bind(-1))
	lista.get_node("Troca/Depois").pressed.connect(_mudar.bind(1))
	lista.get_node("Ver/Pose").pressed.connect(_mudar_pose)
	lista.get_node("Ver/Ouvir").pressed.connect(_ouvir)
	lista.get_node("Sustos/Susto").pressed.connect(_susto.bind(false))
	lista.get_node("Sustos/Susto2").pressed.connect(_susto.bind(true))
	lista.get_node("Voltar").pressed.connect(_voltar)
	susto.terminou.connect(_fim_susto)
	Tela.formato_mudou.connect(_arrumar)
	Som.laco("menu", -12, 1.0)
	_mudar(0)
	_arrumar()
	lista.get_node("Troca/Depois").grab_focus()


func _exit_tree() -> void:
	_calar()
	Som.parar_tudo()


func _voltar() -> void:
	if not _assustando:
		Som.tocar("ui_ok")
		Tela.ir("res://ui/menu/menu.tscn")


func _arrumar() -> void:
	var t := Tela.area()
	if Tela.em_pe:
		painel.size = Vector2(t.x - 48, 600)
		painel.position = Vector2(24, t.y - 624)
	else:
		painel.size = Vector2(490, 620)
		painel.position = Vector2(48, t.y * 0.5 - 310)
	if not _assustando: # no meio do susto a câmera é dele
		_enquadrar()


## De longe cabe o corpo inteiro; de perto, a câmera sobe para o rosto. O painel cobre um lado da tela, e o boneco fica no outro.
func _enquadrar() -> void:
	var alto := 2.3 if boneco.id in ["kiki", "lola", "ed"] else 2.0
	var longe := 1.0
	if boneco.porte > 1.0:
		alto = 3.35
		longe = 1.36
	var perto := clampf(inverse_lerp(1.0, ZOOM.x, zoom), 0.0, 1.0)
	var c := boneco.position + Vector3(0, lerpf(alto * 0.5, boneco.rosto().y - boneco.position.y, perto), 0)
	var desvio := Vector3(0, -0.62, 4.6) if Tela.em_pe else Vector3(-0.72, 0.0, 3.7)
	camera.fov = 46 if Tela.em_pe else 42
	camera.position = c + desvio * longe * zoom
	camera.rotation = Vector3.ZERO
	# uma luz de frente que acompanha o tamanho dele: a do palco vem de cima e deixa os olhos no escuro
	$Frente.position = boneco.position + Vector3(-0.7, alto * 0.72, 2.0 * longe)
	$Frente.light_energy = 1.5 * longe * longe


func _mudar(d: int) -> void:
	if _assustando:
		return
	_calar()
	indice = posmod(indice + d, Elenco.ORDEM.size())
	if boneco:
		boneco.queue_free()
	var f := Elenco.ficha(Elenco.ORDEM[indice])
	boneco = f.cena.instantiate()
	add_child(boneco)
	pose = 0
	zoom = 1.0
	_por_no_lugar()
	(lista.get_node("Nome") as Nome).mostrar(f)
	lista.get_node("Ficha").text = "%d/%d  ·  %s  ·  %s" % [indice + 1, Elenco.ORDEM.size(), f.animal, f.estreia]
	lista.get_node("Descricao").text = f.descricao
	lista.get_node("Sustos/Susto2").visible = Sustos.DURACAO.has(f.id + "2")
	if d != 0:
		Som.tocar("troca_camera", 0, -10)
	_enquadrar()


func _por_no_lugar() -> void:
	# quem é grande demais para o palco fica no chão, na frente dele
	boneco.position = Vector3(0, 0.44, -0.75) if boneco.porte <= 1.0 else Vector3(0, 0, 0.55)
	boneco.scale = Vector3.ONE
	boneco.visible = true
	boneco.sombra.visible = true
	boneco.alvo_olhar = camera
	_posar(true)


func _mudar_pose() -> void:
	if _assustando:
		return
	pose = (pose + 1) % NOMES_POSES.size()
	Som.tocar("ui_passar", 0, -6)
	_posar(false)


func _posar(ja: bool) -> void:
	var p: Dictionary
	match pose:
		0:
			p = APRESENTACAO[boneco.id]
		1:
			p = DESLIGADO
		2:
			p = (Poses.ANDANDO if boneco.id != "coruja" else Poses.AGACHADA).merged(BRACOS_ANDANDO)
		3:
			p = {"tronco": Vector3(14, 0, 0), "cabeca": Vector3(-16, 0, 0), "boca": Vector3(40.0 * float(Sustos.BOCA.get(boneco.id, 1.0)), 0, 0),
				"avanco": Vector3(0, -float(Sustos.AVANCO.get(boneco.id, 34.0)), 8), "bracoE": Vector3(-82, 28, 0), "antebracoE": Vector3(-42, 0, 0), "bracoD": Vector3(-74, -30, 0), "antebracoD": Vector3(-50, 0, 0)}
	boneco.persegue = 0.0 if pose == 1 else 1.0
	boneco.tiques = 0.0 if pose == 1 else 1.0
	boneco.olho_acoes("apagado", 0.8 if pose == 1 else 0.0)
	boneco.posar(p, ja)
	boneco.expressao(&"susto" if pose == 3 else &"neutro", ja)
	lista.get_node("Ver/Pose").text = NOMES_POSES[pose]


func _ouvir() -> void:
	if _assustando:
		return
	_calar()
	_som = Som.tocar_stream(Elenco.ficha(boneco.id).som_marca, 0.0, 2.0)


func _calar() -> void:
	if is_instance_valid(_som):
		_som.queue_free()
	_som = null


func _process(delta: float) -> void:
	if _assustando:
		return
	_vel = lerpf(_vel, 0.35, 1.0 - exp(-1.5 * delta))
	_giro += _vel * delta
	boneco.rotation = Vector3(0, _giro - 0.4, 0)


func _aproximar(vezes: float) -> void:
	zoom = clampf(zoom * vezes, ZOOM.x, ZOOM.y)
	_enquadrar()


func _unhandled_input(ev: InputEvent) -> void:
	if _assustando:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_dedos[ev.index] = ev.position
		else:
			_dedos.erase(ev.index)
	elif ev is InputEventScreenDrag and _dedos.has(ev.index):
		var antes := _abertura()
		_dedos[ev.index] = ev.position
		if _dedos.size() == 2 and antes > 1.0:
			_aproximar(antes / maxf(_abertura(), 1.0))
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT and _dedos.size() < 2:
		_vel = clampf(ev.relative.x * 0.25, -9.0, 9.0)
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_aproximar(0.92 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.92)
	elif ev.is_action_pressed("ui_cancel"):
		_voltar()


## Distância entre os dois dedos.
func _abertura() -> float:
	var p := _dedos.values()
	return (p[0] as Vector2).distance_to(p[1]) if p.size() == 2 else 0.0


## Com `segundo`, o outro susto da Lily.
func _susto(segundo: bool) -> void:
	if _assustando or Tela.trocando:
		return
	_assustando = true
	_dedos.clear()
	$Ui.visible = false
	Som.silencio()
	$Palco.acender(0.1)
	$Foco.visible = false
	$Frente.visible = false
	await get_tree().create_timer(0.35).timeout
	pos.set_shader_parameter("vermelho", 0.06)
	$Palco.acender(0.62)
	boneco.olho_acoes("apagado", 0.0)
	susto.atacar(boneco, Elenco.ficha(boneco.id), camera, segundo)


func _fim_susto() -> void:
	_assustando = false
	$Ui.visible = true
	$Palco.acender(1.0)
	$Foco.visible = true
	$Frente.visible = true
	pos.set_shader_parameter("vermelho", 0.0)
	_giro = 0.4
	_por_no_lugar()
	_enquadrar()
	lista.get_node("Sustos/Susto").grab_focus()
	Som.laco("menu", -12, 1.5)
