class_name Escritorio
extends Sala
## O escritório do jogador: portas, luzes dos corredores, grade do duto, ventilador e telas.

const TELA_SHADER := preload("res://efeitos/tela_monitor.gdshader")
const ALTURA_PORTA := 2.5

## 0 = aberta, 1 = fechada. O movimento é suave; `fechado` guarda o pedido.
var fechado := {"E": false, "D": false, "V": false}
var _pos := {"E": 0.0, "D": 0.0, "V": 0.0}
var _luz := {"E": 0.0, "D": 0.0}
var _luz_pedida := {"E": false, "D": false}
var _telas: Array[ShaderMaterial] = []
var _giro := 1.0
var _tempo := 0.0
var _cartaz := {} ## cartaz original: o que está no lugar dele
var energia := true
## A luz daquele corredor está fraca: tem alguém do outro lado da porta fechada.
var fraca := {"E": false, "D": false}

@onready var porta_e: MeshInstance3D = $Modelo.find_child("portaE", true, false)
@onready var porta_d: MeshInstance3D = $Modelo.find_child("portaD", true, false)
@onready var grade: MeshInstance3D = $Modelo.find_child("grade", true, false)
@onready var helice: MeshInstance3D = $Modelo.find_child("helice", true, false)


func _ready() -> void:
	super()
	var metal := StandardMaterial3D.new()
	metal.albedo_texture = load("res://salas/texturas/door.png")
	metal.metallic = 0.35
	metal.roughness = 0.55
	metal.cull_mode = BaseMaterial3D.CULL_DISABLED
	porta_e.material_override = metal
	porta_d.material_override = metal
	var liso := StandardMaterial3D.new()
	liso.albedo_color = Color(0.36, 0.36, 0.38)
	liso.metallic = 0.4
	liso.roughness = 0.45
	liso.cull_mode = BaseMaterial3D.CULL_DISABLED
	grade.material_override = liso
	var latao: StandardMaterial3D = liso.duplicate()
	latao.albedo_color = Color(0.62, 0.48, 0.2)
	helice.material_override = latao
	for t: MeshInstance3D in $Modelo.find_children("tela*", "MeshInstance3D", true, false):
		var m := ShaderMaterial.new()
		m.shader = TELA_SHADER
		m.set_shader_parameter("semente", randf() * 10.0)
		t.material_override = m
		_telas.append(m)


func peca_movel(nome: String) -> bool:
	return nome.begins_with("porta") or nome.begins_with("grade") or nome.begins_with("helice") or nome.begins_with("tela")


## Embaralha os cartazes da parede. Às vezes aparece um que ninguém pregou.
func trocar_cartazes() -> void:
	var antes: String = cartazes.keys().pick_random()
	var nomes := ["p0", "p1", "p2", "p3", "p4"].filter(func(n: String) -> bool: return n != _cartaz.get(antes, antes))
	_cartaz[antes] = nomes.pick_random()
	(cartazes[antes] as ShaderMaterial).set_shader_parameter("cor_tex", load("res://salas/texturas/%s.png" % _cartaz[antes]))


func fechar(lado: String, valor: bool) -> void:
	fechado[lado] = valor


func luz(lado: String, valor: bool) -> void:
	_luz_pedida[lado] = valor


## Quanto a luz do corredor está acesa agora, de 0 a 1, já com as falhas.
func luz_do_lado(lado: String) -> float:
	return _luz[lado]


## O plano da porta ou da grade, para quem está encostado nela: direção para fora e distância. Zero com ela aberta.
func chapa(lado: String) -> Vector4:
	if _pos[lado] <= 0.0:
		return Vector4.ZERO
	var m: MeshInstance3D = {"E": porta_e, "D": porta_d, "V": grade}[lado]
	var f := para_fora(lado)
	return Vector4(f.x, f.y, f.z, (m.global_transform * m.mesh.get_aabb()).get_center().dot(f))


## Direção que sai do escritório pela porta ou pela grade, de frente para ela.
func para_fora(lado: String) -> Vector3:
	if lado == "V":
		return global_basis * Vector3.FORWARD
	return global_basis * Vector3(-0.8087 if lado == "E" else 0.8087, 0, -0.5882)


## Sem energia: tudo apaga e as portas abrem.
func apagao() -> void:
	energia = false
	fechado = {"E": false, "D": false, "V": false}
	_luz_pedida = {"E": false, "D": false}
	acender(0.0)
	for m in _telas:
		m.set_shader_parameter("ligada", 0.0)


func _process(delta: float) -> void:
	super(delta)
	for l: String in _pos:
		_pos[l] = move_toward(_pos[l], 1.0 if fechado[l] else 0.0, delta * (7.0 if fechado[l] else 4.0))
	porta_e.position.y = ALTURA_PORTA * (1.0 - _pos["E"])
	porta_d.position.y = ALTURA_PORTA * (1.0 - _pos["D"])
	porta_e.visible = _pos["E"] > 0.0
	porta_d.visible = _pos["D"] > 0.0
	grade.visible = _pos["V"] > 0.0
	grade.scale.y = maxf(_pos["V"], 0.01)
	grade.position.y = 2.42 + 0.35 * (1.0 - _pos["V"])
	for l: String in _luz:
		var v := 0.0
		if _luz_pedida[l]:
			v = 1.0 if Estado.menos_flashes or randf() > 0.06 else randf_range(0.2, 0.6)
			if fraca[l]:
				v = 0.3 if Estado.menos_flashes else 0.22 + 0.30 * maxf(0.0, sin(_tempo * 9.0) * sin(_tempo * 23.0))
		_luz[l] = lerpf(_luz[l], v, 1.0 - exp(-28.0 * delta))
		var a: float = _luz[l] * (1.0 - _pos[l] * 0.92)
		parametro("forca_" + l.to_lower(), a if a > 0.004 else 0.0)
		var o: OmniLight3D = get_node("LuzCorredor" + l)
		o.visible = _luz[l] > 0.01
		o.light_energy = 0.7 * _luz[l]
	_tempo += delta
	_giro = move_toward(_giro, 1.0 if energia else 0.0, delta * 0.4)
	helice.rotate_z(delta * 16.0 * _giro)
