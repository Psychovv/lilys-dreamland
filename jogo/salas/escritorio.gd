class_name Escritorio
extends Sala
## O escritório do jogador: portas, luzes dos corredores, grade do duto, ventilador e telas.
## O que fica atrás dele, com a vidraça, é outra sala (escritorio_tras.tscn), no nó Tras.

const TELA_SHADER := preload("res://efeitos/tela_monitor.gdshader")
const ALTURA_PORTA := 2.5
const TRINCAS := 3 ## pancadas até o vidro abrir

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
var trincas := 0 ## 0 inteiro, 3 aberto
var _tem_atras := false
var _bafo := 0.0
var _atras := 0.0 ## quanto a luz do corredor dos fundos está acesa, de 0 a 1

@onready var porta_e: MeshInstance3D = $Modelo.find_child("portaE", true, false)
@onready var porta_d: MeshInstance3D = $Modelo.find_child("portaD", true, false)
@onready var grade: MeshInstance3D = $Modelo.find_child("grade", true, false)
@onready var helice: MeshInstance3D = $Modelo.find_child("helice", true, false)
@onready var tras: Sala = $Tras
@onready var vidro: ShaderMaterial = ($Tras/Vidro as MeshInstance3D).material_override
@onready var luz_vidro: OmniLight3D = $Tras/LuzVidro
@onready var _forca_vidro := luz_vidro.light_energy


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
	trincar(0) # o material fica na memória de uma noite para a outra
	vidro.set_shader_parameter("bafo", 0.0)
	_iluminar_vidro()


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


## Quantas pancadas o vidro levou: 0 inteiro, 1 e 2 trincado, 3 com um buraco e pedaços faltando.
func trincar(n: int) -> void:
	trincas = clampi(n, 0, TRINCAS)
	vidro.set_shader_parameter("trincas", trincas)


## Tem alguém do outro lado do vidro? Acende devagar uma luz atrás, que recorta o contorno.
func quem_atras(tem: bool) -> void:
	_tem_atras = tem


## Quem está do outro lado respira no vidro, neste ponto do mundo.
func respirar(ponto: Vector3) -> void:
	var p := ($Tras/Vidro as MeshInstance3D).to_local(ponto)
	vidro.set_shader_parameter("boca", Vector2(p.x, p.y))


func _iluminar_vidro() -> void:
	luz_vidro.visible = _atras > 0.0
	luz_vidro.light_energy = _forca_vidro * _atras
	tras.parametro("forca_e", _atras)
	vidro.set_shader_parameter("atras", _atras)


## O apagão, as falhas da lâmpada e a sombra dos bonecos valem também para a parte de trás.
func _aplicar(v: float) -> void:
	super(v)
	tras._aplicar(v)
	vidro.set_shader_parameter("claro", v)


func parametro(nome: String, valor: Variant) -> void:
	super(nome, valor)
	if nome == "ambiente":
		tras.parametro(nome, valor)


func sombrear(v: Array) -> void:
	super(v)
	tras.sombrear(v)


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
	quem_atras(false)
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
	var antes := _atras
	_atras = move_toward(_atras, 1.0 if _tem_atras else 0.0, delta * (0.7 if energia else 4.0))
	if _atras != antes:
		_iluminar_vidro()
	if _tem_atras or _bafo > 0.0:
		_bafo = move_toward(_bafo, 1.0 if _tem_atras and trincas < TRINCAS else 0.0, delta * (0.16 if _tem_atras else 0.08))
		vidro.set_shader_parameter("bafo", _bafo)
	var c := get_viewport().get_camera_3d()
	tras.visible = c == null or (global_basis.inverse() * c.global_basis.z).z < 0.86 # olhando para a frente, nada de trás aparece
