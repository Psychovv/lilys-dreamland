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

@export_group("Acabamento")
## Altura das saliências das texturas detalhadas, em metros. 0 desliga.
@export_range(0.0, 0.05) var relevo := 0.0
## Brilho das lâmpadas nas peças lisas.
@export_range(0.0, 2.0) var brilho := 0.0
## Quanto o piso reflete a sala. 0 desliga e poupa o segundo desenho dela.
@export_range(0.0, 2.0) var reflexo := 0.0
## Quanto do piso está molhado.
@export_range(0.0, 1.0) var pocas := 0.0

var materiais: Array[ShaderMaterial] = []
var cartazes := {} ## textura original: material
var _cartaz := {} ## cartaz original: o que está no lugar dele
var _pregado := {} ## cartaz original: [malha, superfície]
var _folhas := {} ## cartaz original: a folha solta, que sai do lugar
var _feixes: Array[ShaderMaterial] = []
var forca := 1.0
var _falha := 0.0
var _vultos: Array = []
var _foto: MeshInstance3D
var _foto_atual := ""
var _energia_original := {}
var _espelho: SubViewport
var _olho_espelho: Camera3D

@onready var camera: Camera3D = $Camera
@onready var luzes: Node3D = $Luzes


func _ready() -> void:
	for malha: MeshInstance3D in $Modelo.find_children("*", "MeshInstance3D", true, false):
		if peca_movel(malha.name):
			continue
		malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in malha.mesh.get_surface_count():
			var nome := malha.mesh.surface_get_material(i).resource_name
			malha.set_surface_override_material(i, _criar_material(nome))
			_pregado[nome.trim_prefix("tex_")] = [malha, i]
	for l: Light3D in luzes.get_children():
		l.light_energy *= luz_boneco
		l.light_cull_mask = 1 # quem está colado na câmera sai desta camada e fica só com a própria luz
		_energia_original[l] = l.light_energy
		_criar_feixe(l)
	_criar_poeira()
	_criar_acabamento()


## As lâmpadas mais fortes dizem ao shader de que lado vem a luz do relevo e do brilho.
func _criar_acabamento() -> void:
	if relevo <= 0.0 and brilho <= 0.0:
		return
	var l: Array = luzes.get_children()
	l.sort_custom(func(a: Light3D, b: Light3D) -> bool: return _energia_original[a] > _energia_original[b])
	var v := PackedVector4Array()
	for i in 4:
		var p: Vector3 = l[i].global_position if i < l.size() else Vector3.ZERO
		v.append(Vector4(p.x, p.y, p.z, _energia_original[l[i]] if i < l.size() else 0.0))
	parametro("lampada", v)
	parametro("lampadas", mini(l.size(), 4))
	if reflexo <= 0.0 or OS.has_feature("mobile"): # no celular o segundo desenho da sala pesa
		parametro("reflexo", 0.0)
		return
	# o reflexo é a própria sala, com quem estiver nela, vista por uma câmera espelhada embaixo do piso
	_espelho = SubViewport.new()
	_espelho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_espelho.positional_shadow_atlas_size = 0
	_olho_espelho = Camera3D.new()
	_espelho.add_child(_olho_espelho)
	add_child(_espelho)
	process_priority = 10 # depois da noite, que é quem move a câmera
	parametro("espelho", _espelho.get_texture())


func _espelhar() -> void:
	if _espelho == null:
		return
	var c := get_viewport().get_camera_3d()
	var ver: bool = is_visible_in_tree() and c != null and $Modelo.visible
	_espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ver else SubViewport.UPDATE_DISABLED
	if not ver:
		return
	var t := get_viewport().get_visible_rect().size
	var tam := Vector2i((t * 400.0 / maxf(t.x, t.y) * 1.6).max(Vector2.ONE * 16.0))
	if _espelho.size != tam:
		_espelho.size = tam
	_olho_espelho.fov = c.fov
	_olho_espelho.keep_aspect = c.keep_aspect
	_olho_espelho.near = c.near
	_olho_espelho.far = c.far
	_olho_espelho.cull_mask = c.cull_mask
	var m := Vector3(1, -1, 1)
	var b := c.global_basis
	_olho_espelho.global_transform = Transform3D(Basis(-b.x * m, b.y * m, b.z * m), c.global_position * m)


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
	m.set_shader_parameter("brilho", brilho)
	if nome.begins_with("tex_"):
		m.set_shader_parameter("usa_textura", true)
		var arq := nome.trim_prefix("tex_")
		var detalhada := ResourceLoader.exists("res://salas/texturas/%s.webp" % arq)
		m.set_shader_parameter("cor_tex", load("res://salas/texturas/%s.%s" % [arq, "webp" if detalhada else "png"]))
		m.set_shader_parameter("chao", arq.begins_with("ladrilho"))
		m.set_shader_parameter("relevo", relevo if detalhada else 0.0)
		m.set_shader_parameter("reflexo", reflexo)
		m.set_shader_parameter("pocas", pocas)
		if nome.trim_prefix("tex_p").is_valid_int():
			cartazes[nome.trim_prefix("tex_")] = m
	elif nome == "emis":
		m.set_shader_parameter("emissao", 3.0)
	materiais.append(m)
	return m


## O que está desenhado hoje no cartaz que nasceu como `original`.
func cartaz(original: String) -> String:
	return _cartaz.get(original, original)


## Troca o desenho de um cartaz. Com `jeito`, mostra uma variação dele: "vazio" (o bicho saiu) ou "encara".
func por_cartaz(original: String, nome: String, jeito := "") -> void:
	_cartaz[original] = nome
	var arq := "res://salas/texturas/%s.png" % (nome + ("_" + jeito if jeito else ""))
	(cartazes[original] as ShaderMaterial).set_shader_parameter("cor_tex", load(arq))


## Um ponto do cartaz no mundo. `uv` é de 0 a 1, a partir do canto de cima à esquerda.
func ponto_do_cartaz(original: String, uv: Vector2) -> Vector3:
	var malha: MeshInstance3D = _pregado[original][0]
	var a := malha.mesh.surface_get_arrays(_pregado[original][1])
	var canto := {}
	for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
		canto[Vector2i((a[Mesh.ARRAY_TEX_UV][i] as Vector2).round())] = a[Mesh.ARRAY_VERTEX][i]
	var o: Vector3 = canto[Vector2i.ZERO]
	return malha.to_global(o + (canto[Vector2i(1, 0)] - o) * uv.x + (canto[Vector2i(0, 1)] - o) * uv.y)


## Despega o cartaz da parede e devolve a folha, que pode ir para qualquer lugar da sala. O centro dela é a origem.
func soltar_cartaz(original: String) -> MeshInstance3D:
	if _folhas.has(original):
		return _folhas[original]
	var malha: MeshInstance3D = _pregado[original][0]
	var s: int = _pregado[original][1]
	var a := malha.mesh.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var meio := (v[0] + v[1]) * 0.5
	for i in v.size():
		v[i] -= meio
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var folha := MeshInstance3D.new()
	folha.mesh = m
	folha.material_override = cartazes[original]
	folha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	folha.position = meio
	folha.set_meta("parede", meio)
	$Modelo.add_child(folha)
	var nada := StandardMaterial3D.new()
	nada.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nada.albedo_color = Color(0, 0, 0, 0)
	malha.set_surface_override_material(s, nada)
	_folhas[original] = folha
	return folha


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
	_espelhar()
	if not is_visible_in_tree() or Estado.menos_flashes or forca <= 0.0:
		return
	if _falha > 0.0:
		_falha -= delta
		_aplicar(forca * (1.0 if _falha <= 0.0 else randf_range(0.25, 0.9)))
	elif randf() < mau_contato * delta:
		_falha = randf_range(0.08, 0.35)
