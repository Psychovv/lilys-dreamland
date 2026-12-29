class_name Sala
extends Node3D
## Uma sala do mapa. Troca os materiais do modelo pelo shader com iluminação
## pré-calculada e controla quanto cada luz está acesa.

const SHADER := preload("res://efeitos/sala.gdshader")
const SUJEIRA := preload("res://efeitos/sujeira.png")
const FEIXE := preload("res://efeitos/feixe.gdshader")
const FOTO := preload("res://efeitos/foto.gdshader")
const PASTA_FOTOS := "res://salas/fotos/"

@export var luz_base: Texture2D
@export var luz_e: Texture2D
@export var luz_d: Texture2D
## Intensidade geral da sala (deixa mais clara ou mais escura).
@export_range(0.0, 8.0) var exposicao := 2.7
## Quantos graus o jogador consegue virar a câmera para a esquerda e para a direita.
@export var vira := Vector2(15, 15)
## Quanto das luzes da sala chega nos bonecos. O resto vem da luz de cada um (Poses, "luz").
@export_range(0.0, 1.0) var luz_boneco := 0.22
## Menor que 1 abre as sombras do cenário; maior, fecha.
@export_range(0.3, 2.0) var contraste := 0.85
## Chance de a lâmpada falhar a cada segundo.
@export_range(0.0, 1.0) var mau_contato := 0.25

## Força dos feixes de luz das lâmpadas de cima. 0 desliga.
@export_range(0.0, 1.0) var feixes := 0.45
## Grãos de poeira no ar, na frente da câmera.
@export var poeira := 36

var materiais: Array[ShaderMaterial] = []
var cartazes := {} ## textura original: material
var _feixes: Array[ShaderMaterial] = []
var forca := 1.0
var _falha := 0.0
var _vultos: Array = []
var _foto: MeshInstance3D
var _foto_atual := ""
var _energia_original := {}

@onready var camera: Camera3D = $Camera
@onready var luzes: Node3D = $Luzes


func _ready() -> void:
	for malha: MeshInstance3D in $Modelo.find_children("*", "MeshInstance3D", true, false):
		if peca_movel(malha.name):
			continue
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in malha.mesh.get_surface_count():
			malha.set_surface_override_material(i, _criar_material(malha.mesh.surface_get_material(i).resource_name))
	for l: Light3D in luzes.get_children():
		l.light_energy *= luz_boneco
		l.light_cull_mask = 1 # quem está colado na câmera sai desta camada e fica só com a própria luz
		_energia_original[l] = l.light_energy
		_criar_feixe(l)
	_criar_poeira()


## As lâmpadas quentes do teto desenham um cone no ar. As azuladas são só o luar que preenche a sala.
func _criar_feixe(l: Light3D) -> void:
	if feixes <= 0.0 or l.position.y < 1.9 or l.light_color.b > l.light_color.r or l.light_energy < 0.1 * luz_boneco:
		return
	var alto := minf(l.position.y - 0.15, 2.3)
	var tubo := CylinderMesh.new()
	tubo.top_radius = 0.07
	tubo.bottom_radius = alto * 0.48
	tubo.height = alto
	tubo.cap_top = false
	tubo.cap_bottom = false
	tubo.radial_segments = 28
	tubo.rings = 6
	var m := ShaderMaterial.new()
	m.shader = FEIXE
	m.set_shader_parameter("cor", l.light_color)
	m.set_shader_parameter("forca", feixes)
	var c := MeshInstance3D.new()
	c.mesh = tubo
	c.material_override = m
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var eixo := -l.basis.z if l is SpotLight3D else Vector3.DOWN
	add_child(c)
	c.basis = Basis(Quaternion(Vector3.DOWN, eixo.normalized()))
	c.position = l.position + Vector3(0, 0.08, 0) + eixo.normalized() * alto * 0.5
	_feixes.append(m)


func _criar_poeira() -> void:
	if poeira <= 0:
		return
	var p := CPUParticles3D.new()
	p.amount = poeira
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.6, 0.9, 1.3)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(1, 0.3, 0)
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.05
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.0
	var grao := QuadMesh.new()
	grao.size = Vector2.ONE * 0.0055
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	grao.material = m
	p.mesh = grao
	p.color = Color(0.34, 0.31, 0.27)
	var some := Gradient.new()
	some.set_color(0, Color.BLACK)
	some.set_color(1, Color.BLACK)
	some.add_point(0.3, Color.WHITE)
	some.add_point(0.7, Color.WHITE)
	p.color_ramp = some
	add_child(p)
	p.global_transform = Transform3D(Basis.IDENTITY, camera.global_position - camera.global_basis.z * 2.4)


## Peças que se mexem usam material comum, não o lightmap.
func peca_movel(_nome: String) -> bool:
	return false


func _criar_material(nome: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("sujeira", SUJEIRA)
	m.set_shader_parameter("luz_base", luz_base)
	m.set_shader_parameter("luz_e", luz_e)
	m.set_shader_parameter("luz_d", luz_d)
	m.set_shader_parameter("exposicao", exposicao)
	m.set_shader_parameter("contraste", contraste)
	if nome.begins_with("tex_"):
		m.set_shader_parameter("usa_textura", true)
		m.set_shader_parameter("cor_tex", load("res://salas/texturas/%s.png" % nome.trim_prefix("tex_")))
		if nome.trim_prefix("tex_p").is_valid_int():
			cartazes[nome.trim_prefix("tex_")] = m
	elif nome == "emis":
		m.set_shader_parameter("emissao", 3.0)
	materiais.append(m)
	return m


func parametro(nome: String, valor: Variant) -> void:
	for m in materiais:
		m.set_shader_parameter(nome, valor)


## Troca o 3D pela foto pré-renderizada com esses personagens dentro. Sem foto para eles, fica o 3D e devolve false.
func fotografar(quem: Array[String]) -> bool:
	var nome := String(name).to_snake_case() + "_" + ("_".join(quem) if quem else "vazio")
	var caminho := PASTA_FOTOS + nome + ".webp"
	var tem := ResourceLoader.exists(caminho)
	if tem and nome != _foto_atual:
		if _foto == null:
			_foto = MeshInstance3D.new()
			var caixa := BoxMesh.new()
			caixa.size = Vector3.ONE * 4.0
			_foto.mesh = caixa
			_foto.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_foto.material_override = ShaderMaterial.new()
			_foto.material_override.shader = FOTO
			var f := -camera.global_basis.z * Vector3(1, 0, 1)
			_foto.material_override.set_shader_parameter("frente", f.normalized())
			add_child(_foto)
			_foto.global_position = camera.global_position
		_foto.material_override.set_shader_parameter("foto", load(caminho))
		_foto_atual = nome
	if _foto:
		_foto.visible = tem
	$Modelo.visible = not tem
	return tem


## Quem está na sala, para a sombra deles cair no cenário (no máximo 4). Cada um vem de Animatronico.vulto().
func sombrear(v: Array) -> void:
	if v == _vultos:
		return
	_vultos = v
	var pes := PackedVector4Array()
	var cabecas := PackedVector4Array()
	var fachos := PackedVector4Array()
	for i in 4:
		var u: Array = v[i] if i < v.size() else [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		pes.append(u[0])
		cabecas.append(u[1])
		fachos.append(u[2])
	parametro("vulto_pe", pes)
	parametro("vulto_cabeca", cabecas)
	parametro("vulto_luz", fachos)
	parametro("vultos", mini(v.size(), 4))


## 1 = luz normal, 0 = apagada.
func acender(valor: float) -> void:
	forca = valor
	_aplicar(valor)


func _aplicar(v: float) -> void:
	parametro("forca_base", v)
	for m in _feixes:
		m.set_shader_parameter("forca", feixes * v)
	if _foto:
		_foto.material_override.set_shader_parameter("forca", v)
	for l: Light3D in _energia_original:
		l.light_energy = _energia_original[l] * v


func _process(delta: float) -> void:
	if not is_visible_in_tree() or Estado.menos_flashes or forca <= 0.0:
		return
	if _falha > 0.0:
		_falha -= delta
		_aplicar(forca * (1.0 if _falha <= 0.0 else randf_range(0.25, 0.9)))
	elif randf() < mau_contato * delta:
		_falha = randf_range(0.08, 0.35)
