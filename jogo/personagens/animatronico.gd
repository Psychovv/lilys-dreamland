class_name Animatronico
extends Node3D
## Boneco articulado. Cada junta é um nó do modelo; as poses são dicionários
## { "bracoE": Vector3(x, y, z) } em graus, no mesmo padrão usado no Blender.

const PX := 0.00252 ## metros por unidade de modelagem
const OLHO := preload("res://efeitos/olho.gdshader")

@export var id := ""
@export var cor_iris := Color(0.15, 0.5, 0.85)
## Velocidade com que o corpo chega na pose pedida.
@export var rapidez := 7.0
## Tiques nervosos quando está parado (0 desliga).
@export var tiques := 1.0
## Tamanho em relação aos outros. Afasta a câmera no menu, na ficha e no susto.
@export var porte := 1.0
## Íris menor deixa o olhar mais vidrado.
@export var tamanho_iris := 1.0
## O olho direito não funciona: fica cinza e parado.
@export var olho_morto := false
## Olho amarelado e com veias. 0 é novo, 1 é abandonado há anos.
@export_range(0.0, 1.0) var olho_velho := 0.0

var juntas := {}
var olhos: Array[ShaderMaterial] = []
var sombra: MeshInstance3D ## mancha escura no chão, embaixo dos pés
var alvo_olhar: Node3D
var _repouso := {}
var _alvo := {}
var _atual := {}
var _t := randf() * 50.0
var _tique := 0.0
var _tique_giro := Vector3.ZERO


func _ready() -> void:
	sombra = MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(1.5, 1.3)
	sombra.mesh = plano
	sombra.position = Vector3(0, 0.012, 0)
	sombra.material_override = preload("res://efeitos/sombra.tres")
	sombra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sombra)
	for n: Node3D in $Modelo.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D:
			n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			if n.name.begins_with("m_olho"):
				var m := ShaderMaterial.new()
				m.shader = OLHO
				m.set_shader_parameter("iris", Color(0.2, 0.17, 0.13) if olho_morto and n.name == "m_olhoD" else cor_iris)
				m.set_shader_parameter("tamanho", tamanho_iris)
				m.set_shader_parameter("velho", olho_velho)
				n.material_override = m
				olhos.append(m)
			else:
				var mat: StandardMaterial3D = n.mesh.surface_get_material(0)
				mat.metallic_specular = 0.32
				mat.ao_light_affect = 0.75
		else:
			juntas[String(n.name)] = n
			_repouso[String(n.name)] = n.position


## Graus no padrão do Blender (Z para cima) -> rotação do Godot (Y para cima).
static func giro(e: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(e.z)) * Quaternion(Vector3.FORWARD, deg_to_rad(e.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(e.x))


## Pede uma pose. Com `ja` verdadeiro, aplica na hora, sem transição.
func posar(p: Dictionary, ja := false) -> void:
	_alvo = p
	if ja:
		_atual = p.duplicate()
		_aplicar(Vector3.ZERO)


func olho_acoes(parametro: String, valor: Variant) -> void:
	if parametro == "tamanho":
		valor = float(valor) * tamanho_iris
	for m in olhos:
		m.set_shader_parameter(parametro, valor)


## Ponto do rosto (entre os olhos), em coordenadas do mundo.
func rosto() -> Vector3:
	return ((juntas["olhoE"] as Node3D).global_position + (juntas["boca"] as Node3D).global_position) * 0.5 if not juntas.has("olhoD") \
		else ((juntas["olhoE"] as Node3D).global_position + (juntas["olhoD"] as Node3D).global_position) * 0.5


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	var k := 1.0 - exp(-rapidez * delta)
	for j: String in _alvo:
		_atual[j] = (_atual.get(j, Vector3.ZERO) as Vector3).lerp(_alvo[j], k)
	for j: String in _atual:
		if not _alvo.has(j):
			_atual[j] = (_atual[j] as Vector3).lerp(Vector3.ZERO, k)
	var extra := Vector3.ZERO
	if tiques > 0.0:
		_tique -= delta
		if _tique < -randf_range(1.5, 7.0):
			_tique = randf_range(0.08, 0.3)
			_tique_giro = Vector3(randf_range(-5, 5), randf_range(-12, 12), randf_range(-8, 8)) * tiques
		extra = Vector3(sin(_t * 1.1) * 0.8, sin(_t * 0.7) * 1.2, 0) * tiques
		if _tique > 0.0:
			extra += _tique_giro * (0.6 + 0.4 * sin(_t * 70.0))
	_aplicar(extra)


func _aplicar(extra: Vector3) -> void:
	for j: String in juntas:
		var n: Node3D = juntas[j]
		var e: Vector3 = _atual.get(j, Vector3.ZERO)
		if j == "cabeca":
			e += extra
			var a: Vector3 = _atual.get("avanco", Vector3.ZERO)
			n.position = _repouso[j] + Vector3(a.x, a.z, -a.y) * PX
		elif j.begins_with("palp"):
			e = _atual.get("palp", Vector3.ZERO)
		elif j == "olhoD" and olho_morto:
			e = Vector3(7, 0, -9)
		elif j.begins_with("olho"):
			e = _atual.get("olhos", Vector3.ZERO)
			if alvo_olhar:
				n.quaternion = Quaternion.IDENTITY
				var d := n.global_transform.basis.orthonormalized().inverse() * (alvo_olhar.global_position - n.global_position)
				e = Vector3(clampf(rad_to_deg(-atan2(d.y, d.z)), -20, 20), 0, clampf(rad_to_deg(atan2(d.x, d.z)), -26, 26))
		elif j == "tronco":
			e.x += extra.x * 0.6
		n.quaternion = giro(e)
