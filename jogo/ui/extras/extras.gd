extends Node3D
## Ficha dos personagens: arraste para girar o boneco e veja o susto de cada um.

const POSES := {
	"lily": {"bracoE": Vector3(-20, 18, 0), "antebracoE": Vector3(-95, 0, 20), "cabeca": Vector3(0, -7, 8), "bracoD": Vector3(4, -10, 0)},
	"lola": {"bracoD": Vector3(-30, -14, 0), "antebracoD": Vector3(-60, 0, 0), "bracoE": Vector3(-8, 12, 0), "orelhaE2": Vector3(28, 0, 0)},
	"kiki": {"pescoco": Vector3(3, 8, 0), "cabeca": Vector3(2, -14, 8), "bracoE": Vector3(-12, 10, 0), "bracoD": Vector3(-12, -14, 0), "antebracoD": Vector3(-40, 0, 0)},
	"ed": {"tronco": Vector3(10, 6, 0), "cabeca": Vector3(4, 10, 0), "bracoE": Vector3(-18, 4, 0), "bracoD": Vector3(-16, 2, 0)},
	"coruja": {"tronco": Vector3(12, 3, 0), "cabeca": Vector3(-4, -13, 6), "boca": Vector3(8, 0, 0), "bracoE": Vector3(-14, 12, 0), "antebracoE": Vector3(-34, 0, 8), "bracoD": Vector3(-8, -14, 0), "antebracoD": Vector3(-52, 0, -14)},
	"cao": {"bracoE": Vector3(-52, 14, 0), "antebracoE": Vector3(-85, 0, 0), "bracoD": Vector3(-10, -12, 0), "antebracoD": Vector3(-35, 0, 0)},
}

## Na ficha o rosto passeia por estas caras, uma a cada poucos segundos.
const DESFILE: Array[StringName] = [&"neutro", &"curioso", &"sorriso", &"vazio", &"bravo"]
const TEMPO_CARA := 2.6

var indice := 0
var boneco: Animatronico
var _giro := 0.0
var _vel := 0.35
var _assustando := false
var _t_cara := 0.0

@onready var camera: Camera3D = $Camera
@onready var susto: Susto = $Susto
@onready var painel: Control = $Ui/Raiz/Painel


func _ready() -> void:
	$Palco.mau_contato = 0.1
	$Ui/Raiz/Painel/Lista/Troca/Antes.pressed.connect(_mudar.bind(-1))
	$Ui/Raiz/Painel/Lista/Troca/Depois.pressed.connect(_mudar.bind(1))
	$Ui/Raiz/Painel/Lista/Susto.pressed.connect(_susto)
	$Ui/Raiz/Painel/Lista/Voltar.pressed.connect(func() -> void: Tela.ir("res://ui/menu/menu.tscn"))
	susto.terminou.connect(_fim_susto)
	Tela.formato_mudou.connect(_arrumar)
	Som.laco("menu", -12, 1.0)
	_mudar(0)
	_arrumar()
	$Ui/Raiz/Painel/Lista/Susto.grab_focus()


func _exit_tree() -> void:
	Som.parar_tudo()


func _arrumar() -> void:
	var t := Tela.area()
	if Tela.em_pe:
		painel.position = Vector2(24, t.y - 560)
		painel.size = Vector2(t.x - 48, 536)
	else:
		painel.position = Vector2(48, t.y * 0.5 - 270)
		painel.size = Vector2(470, 540)
	_enquadrar()


func _enquadrar() -> void:
	if boneco == null:
		return
	var alto := 2.3 if boneco.id in ["kiki", "lola", "ed"] else 2.0
	var longe := 1.0
	if boneco.porte > 1.0:
		alto = 3.35
		longe = 1.36
	var c := boneco.position + Vector3(0, alto * 0.5, 0)
	if Tela.em_pe:
		camera.position = c + Vector3(0, -0.55, 4.3) * longe
		camera.fov = 46
	else:
		camera.position = c + Vector3(-0.72, 0.05, 3.5) * longe
		camera.fov = 42
	camera.rotation = Vector3.ZERO


func _mudar(d: int) -> void:
	if _assustando:
		return
	indice = posmod(indice + d, Elenco.ORDEM.size())
	if boneco:
		boneco.queue_free()
	var f := Elenco.ficha(Elenco.ORDEM[indice])
	boneco = f.cena.instantiate()
	add_child(boneco)
	_por_no_lugar()
	$Ui/Raiz/Painel/Lista/Nome.text = f.nome
	$Ui/Raiz/Painel/Lista/Descricao.text = f.descricao
	if d != 0:
		Som.tocar("troca_camera", 0, -10)
	_enquadrar()


func _por_no_lugar() -> void:
	# quem é grande demais para o palco fica no chão, na frente dele
	boneco.position = Vector3(0, 0.44, -0.75) if boneco.porte <= 1.0 else Vector3(0, 0, 0.55)
	boneco.scale = Vector3.ONE
	boneco.visible = true
	boneco.sombra.visible = true
	boneco.posar(POSES[boneco.id], true)
	boneco.alvo_olhar = camera
	_t_cara = 0.0
	boneco.expressao(DESFILE[0], true)


func _process(delta: float) -> void:
	if _assustando:
		return
	_vel = lerpf(_vel, 0.35, 1.0 - exp(-1.5 * delta))
	_giro += _vel * delta
	_t_cara += delta
	boneco.expressao(DESFILE[int(_t_cara / TEMPO_CARA) % DESFILE.size()])
	boneco.rotation = Vector3(0, _giro - 0.4, 0)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_vel = clampf(ev.relative.x * 0.25, -9.0, 9.0)
	elif ev.is_action_pressed("ui_cancel"):
		Tela.ir("res://ui/menu/menu.tscn")


func _susto() -> void:
	if _assustando:
		return
	_assustando = true
	$Ui.visible = false
	Som.silencio()
	$Palco.acender(0.1)
	$Foco.visible = false
	await get_tree().create_timer(0.35).timeout
	$Acabamento/Pano.material.set_shader_parameter("vermelho", 0.22)
	susto.atacar(boneco, Elenco.ficha(boneco.id), camera)


func _fim_susto() -> void:
	_assustando = false
	$Ui.visible = true
	$Palco.acender(1.0)
	$Foco.visible = true
	$Acabamento/Pano.material.set_shader_parameter("vermelho", 0.0)
	_giro = 0.4
	_por_no_lugar()
	Som.laco("menu", -12, 1.5)
