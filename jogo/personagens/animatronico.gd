class_name Animatronico
extends Node3D
## Boneco articulado. Cada junta é um nó do modelo; as poses são dicionários
## { "bracoE": Vector3(x, y, z) } em graus, no mesmo padrão usado no Blender.

const PX := 0.00252 ## metros por unidade de modelagem
const OLHO := preload("res://efeitos/olho.gdshader")
const PELE := preload("res://efeitos/boneco.gdshader")
const OSSO := preload("res://efeitos/osso.gdshader")
const SUJEIRA := preload("res://efeitos/sujeira.png")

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
## Atualizações por segundo. 0 é liso; nas câmeras fica baixo, para parecer imagem parada.
var quadros := 0.0
## Imóvel, sem balançar: só os espasmos, a piscada e o olhar.
var imovel := false
## Quanto o olho segue `alvo_olhar`, de 0 (fixo para a frente) a 1.
var persegue := 1.0
var _mira := Quaternion.IDENTITY ## giro que aponta a cabeça para quem ela encara
var _chave: SpotLight3D
var _chave_forca := 0.0
var luz := 1.0: ## quanto a luz dele está acesa. Na porta acompanha o botão da luz
	set(v):
		luz = v
		if _chave:
			_chave.visible = _chave_forca * v > 0.01
			_chave.light_energy = _chave_forca * v
## O que soma na pose durante a tremedeira. Vazio: não treme.
var tranco := {}
var _tremendo := 0.0 ## segundos de tremedeira que faltam
var _troca := 0.0
var _puxao := 0.0 ## 0 na pose, perto de 1 no tranco
var _espera := 0.0
var _repouso := {}
var _alvo := {}
var _atual := {}
var _t := randf() * 50.0
var _tique := randf_range(-9.0, 0.0) ## acima de zero: segundos de tique que faltam. Abaixo: conta até `_tique_fim`
var _tique_fim := -14.0
var _tique_giro := Vector3.ZERO
# rosto
var _vivo := false ## o modelo tem sobrancelha, pálpebra e boca que se mexem
var _malhas: Array[MeshInstance3D] = []
var _pele_pronta: ShaderMaterial
var _materiais: Array[ShaderMaterial] = [] ## tudo que precisa saber da porta que fecha
var _chapa := Vector4.ZERO
var _cara := {} ## como o rosto está agora
var _cara_alvo := {}
var _roteiro: Array = []
var _roteiro_t := 0.0
var _visto := 0
var _tam_pedido := 1.0
var _pisca := randf_range(1.0, 4.0)
var _pisca_atraso := 0.0
var _salto := Vector3.ZERO
var _salto_t := 0.0
var _orelha := 0.0
var _orelha_fim := -20.0
var _orelha_lado := "E"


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
				_materiais.append(m)
			else:
				if n.get_blend_shape_count() > 0:
					_malhas.append(n)
				n.material_override = _pele(n.mesh.surface_get_material(0))
		else:
			juntas[String(n.name)] = n
			_repouso[String(n.name)] = n.position
	_encorpar()
	_vivo = juntas.has("palp2E")
	if _vivo:
		_cara = Expressoes.cara(id, &"neutro")
		_cara_alvo = _cara


## O modelo inteiro usa um material só. O GLB não liga a sombra das dobras (canal R da textura orm); aqui ela entra.
func _pele(m: StandardMaterial3D) -> ShaderMaterial:
	if _pele_pronta == null:
		_pele_pronta = ShaderMaterial.new()
		_pele_pronta.shader = PELE
		_materiais.append(_pele_pronta)
		_pele_pronta.set_shader_parameter("cor_tex", m.albedo_texture)
		_pele_pronta.set_shader_parameter("orm_tex", m.roughness_texture)
		_pele_pronta.set_shader_parameter("normal_tex", m.normal_texture)
		_pele_pronta.set_shader_parameter("sujeira", SUJEIRA)
	return _pele_pronta


## Engrossa o corpo, aumenta a cabeça, derruba um ombro e abre os rasgos, conforme Corpos.
func _encorpar() -> void:
	var c: Dictionary = Corpos.CORPOS.get(id, {})
	if c.is_empty():
		return
	var l: float = c.largo
	var g: float = c.membros
	_pele_pronta.set_shader_parameter("desbota", c.desbota)
	for j: String in juntas:
		var n: Node3D = juntas[j]
		var tipo := j.trim_suffix("E").trim_suffix("D")
		var k := Vector3.ONE
		match tipo:
			"tronco", "quadril":
				k = Vector3(l, 1, l)
			"braco", "antebraco", "coxa", "canela", "pescoco":
				k = Vector3(g, 1, g)
			"ombro", "mao", "pe":
				k = Vector3(g, lerpf(1.0, g, 0.5), g)
			"cabeca":
				n.scale = Vector3.ONE * float(c.cabeca)
				n.position.y += float(c.get("pescoco", 0.0))
		if tipo in ["ombro", "braco", "coxa"]:
			n.position.x *= l
		if tipo in ["ombro", "braco"]:
			n.position.y -= (c.ombro as Vector2)[0 if j.ends_with("E") else 1]
		_repouso[j] = n.position
		var m: MeshInstance3D = n.get_node_or_null("m_" + j)
		if m == null:
			continue
		m.scale = k
		if tipo == "pescoco" and float(c.get("pescoco", 0.0)) > 0.0: # outra volta de metal em cima, para não faltar pescoço
			var mais: MeshInstance3D = m.duplicate()
			mais.position.y += c.pescoco
			n.add_child(mais)
		if (c.get("furos", {}) as Dictionary).has(j):
			var f: Array = c.furos[j].duplicate()
			while f.size() < 3:
				f.append(Vector4.ZERO)
			var pele: ShaderMaterial = _pele_pronta.duplicate()
			pele.set_shader_parameter("furos", f)
			m.material_override = pele
			_materiais.append(pele)
			_por_osso(n, tipo, j.ends_with("E"))


## O metal que aparece pelos rasgos: um osso com dois cabos nos membros, as costelas no tronco.
func _por_osso(n: Node3D, tipo: String, esquerdo: bool) -> void:
	var aco := _osso(Color(0.085, 0.074, 0.064), 0.5, 0.7)
	var cabo := _osso(Color(0.16, 0.025, 0.02), 0.6, 0.5)
	if tipo == "tronco":
		for i in 5:
			var t := TorusMesh.new()
			t.inner_radius = 0.108
			t.outer_radius = 0.122
			t.rings = 24
			t.ring_segments = 6
			_por_peca(n, t, aco, Vector3(0, 0.08 + i * 0.075, 0), Vector3.ZERO).scale = Vector3(1.12, 1, 0.85)
		return
	var lado := (-1.0 if esquerdo else 1.0) * (0.033 if tipo == "antebraco" else 0.0) # o antebraço abre para fora
	var alto := 0.20 if tipo == "antebraco" else 0.28
	var gira := Vector3(0, 0, rad_to_deg(atan2(lado, alto)))
	for v: Vector4 in [Vector4(0, 0, 0.026, 0), Vector4(0.030, 0.026, 0.007, 1), Vector4(-0.026, 0.032, 0.005, 1)]:
		var c := CylinderMesh.new()
		c.top_radius = v.z
		c.bottom_radius = v.z
		c.height = alto
		c.radial_segments = 10
		c.rings = 1
		_por_peca(n, c, cabo if v.w > 0.0 else aco, Vector3(lado * 0.5 + v.x, -alto * 0.5 - 0.01, v.y), gira)


func _osso(cor: Color, aspero: float, reflexo: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = OSSO
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("aspero", aspero)
	m.set_shader_parameter("reflexo", reflexo)
	_materiais.append(m)
	return m


## A porta ou a grade está descendo: o que passou dela fica atrás, sem sair do lugar na tela (efeitos/chapa.gdshaderinc).
## `plano` é a direção que sai do escritório e a distância. Zero quando está aberta.
func chapa(plano: Vector4, jogador := Vector3.ZERO) -> void:
	if plano == Vector4.ZERO and _chapa == Vector4.ZERO:
		return
	_chapa = plano
	for m in _materiais:
		m.set_shader_parameter("chapa", plano)
		m.set_shader_parameter("jogador", jogador)


## A mesma conta do shader, para os testes.
static func atras_da_chapa(v: Vector3, plano: Vector4, jogador: Vector3) -> Vector3:
	var n := Vector3(plano.x, plano.y, plano.z)
	var d := v.dot(n) - plano.w
	if d >= 0.35:
		return v
	var novo := lerpf(0.05, 0.35, clampf((d + 1.2) / 1.55, 0.0, 1.0))
	var olho := jogador.dot(n) - plano.w
	return jogador + (v - jogador) * (novo - olho) / maxf(d - olho, 0.05)


func _por_peca(n: Node3D, malha: Mesh, m: Material, onde: Vector3, gira: Vector3) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = malha
	p.material_override = m
	p.position = onde
	p.rotation_degrees = gira
	p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	n.add_child(p)
	return p


## Para a sala desenhar a sombra dele na parede e no chão: [pés e raio, cabeça e força, lugar da luz].
func vulto() -> Array[Vector4]:
	if _chave == null or not _chave.visible or not visible:
		return []
	var pe := ((juntas["peE"] as Node3D).global_position + (juntas["peD"] as Node3D).global_position) * 0.5
	var topo := rosto() + (juntas["cabeca"] as Node3D).global_basis.y.normalized() * 0.08
	var l := _chave.global_position
	return [Vector4(pe.x, pe.y, pe.z, 0.21 * scale.y), Vector4(topo.x, topo.y, topo.z, luz), Vector4(l.x, l.y, l.z, 0.0)]


## Graus no padrão do Blender (Z para cima) -> rotação do Godot (Y para cima).
static func giro(e: Vector3) -> Quaternion:
	return Quaternion(Vector3.UP, deg_to_rad(e.z)) * Quaternion(Vector3.FORWARD, deg_to_rad(e.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(e.x))


## Pede uma pose. Com `ja` verdadeiro, aplica na hora, sem transição.
func posar(p: Dictionary, ja := false) -> void:
	_alvo = p
	if ja:
		_atual = p.duplicate()
		_aplicar(Vector3.ZERO)


## Muda a cara. Aceita um nome (&"bravo") ou um roteiro com segundos entre as caras:
## [&"sorriso", 5.0, &"vazio"] sorri e, depois de 5 s sendo vista, a cara cai. Quem não tem rosto articulado ignora.
func expressao(e: Variant, ja := false) -> void:
	if not _vivo:
		return
	var r: Array = e if e is Array else [e]
	if r == _roteiro and Time.get_ticks_msec() - _visto < 250: # já está nela, à vista: não recomeça
		return
	_roteiro = r.duplicate()
	_roteiro_t = 0.0
	_cara_alvo = Expressoes.cara(id, _roteiro[0])
	if ja:
		_cara = _cara_alvo.duplicate()
		_mostrar_cara()
		_aplicar(Vector3.ZERO)


## Aponta o rosto para `alvo`, por mais torto que o corpo esteja. O giro de "cabeca" na pose vira um ajuste por cima.
func encarar(alvo: Vector3, quanto := 1.0) -> void:
	_mira = Quaternion.IDENTITY
	if quanto > 0.0:
		var n: Node3D = juntas["cabeca"]
		var d := ((n.get_parent() as Node3D).global_transform.basis.orthonormalized().inverse() * (alvo - rosto())).normalized()
		var q := Quaternion(Vector3.BACK, d) if d.z > -0.98 else Quaternion.IDENTITY
		var a := q.get_angle()
		if a > 0.001:
			_mira = Quaternion(q.get_axis(), minf(a, deg_to_rad(95.0)) * quanto)
	_aplicar(Vector3.ZERO)


## Uma luz dura só dele, com sombra. `de` é: graus para o lado (0 = de onde a câmera está, positivo = direita da tela),
## graus para cima e força. Força 0 apaga. `foco` é a abertura do facho: estreito, acende o rosto e larga as pernas no escuro.
func iluminar(camera: Vector3, de: Vector3, cor: Color, camada: int, foco := 34.0) -> void:
	_chave_forca = de.z
	if de.z <= 0.0:
		luz = 0.0
		return
	if _chave == null:
		_chave = SpotLight3D.new()
		_chave.top_level = true
		_chave.shadow_enabled = true
		_chave.shadow_blur = 2.0
		_chave.shadow_bias = 0.04
		_chave.spot_attenuation = 0.6
		_chave.light_specular = 0.8
		add_child(_chave)
	var r := rosto()
	var v := (camera - r) * Vector3(1, 0, 1)
	v = Basis(Vector3.UP, deg_to_rad(de.x)) * v.normalized()
	v = (v * cos(deg_to_rad(de.y)) + Vector3.UP * sin(deg_to_rad(de.y))) * 2.2 * porte
	_chave.light_cull_mask = camada
	_chave.spot_angle = foco
	_chave.spot_angle_attenuation = 1.0 if foco > 30.0 else 0.6
	_chave.light_color = cor
	luz = luz
	_chave.spot_range = 6.0 * porte
	_chave.global_position = r + v
	_chave.look_at(r + Vector3(0, -0.25 * porte, 0), Vector3.UP if absf(de.y) < 80.0 else Vector3.BACK)


func olho_acoes(parametro: String, valor: Variant) -> void:
	if parametro == "tamanho":
		_tam_pedido = valor
		valor = float(valor) * tamanho_iris * float(_cara.get("iris", 1.0))
	for m in olhos:
		m.set_shader_parameter(parametro, valor)


## Ponto do rosto (entre os olhos), em coordenadas do mundo.
func rosto() -> Vector3:
	return ((juntas["olhoE"] as Node3D).global_position + (juntas["boca"] as Node3D).global_position) * 0.5 if not juntas.has("olhoD") \
		else ((juntas["olhoE"] as Node3D).global_position + (juntas["olhoD"] as Node3D).global_position) * 0.5


## Treme por `s` segundos: a cabeça pula entre duas posições, em intervalos irregulares e sem movimento no meio.
func tremer(s: float) -> void:
	if not tranco.is_empty():
		_tremendo = s
		_troca = 0.0


func _trancar(delta: float) -> void:
	_tremendo -= delta
	_troca -= delta
	if _tremendo <= 0.0:
		_puxao = 0.0
	elif _troca <= 0.0:
		var calmo := Estado.menos_flashes
		if _puxao == 0.0:
			_puxao = randf_range(0.65, 1.1) * (0.4 if calmo else 1.0)
			_troca = randf_range(0.03, 0.09)
		else:
			_puxao = 0.0
			_troca = randf_range(0.03, 0.16)
		if calmo:
			_troca += 0.2
	else:
		return
	_aplicar(Vector3.ZERO)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		_tremendo = 0.0
		_puxao = 0.0
		return
	if _tremendo > 0.0:
		_trancar(delta)
	if quadros > 0.0:
		_espera += delta
		if _espera < 1.0 / quadros:
			return
		delta = _espera
		_espera = 0.0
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
		if _tique < _tique_fim:
			_tique_fim = -randf_range(10.0, 28.0)
			_tique = randf_range(0.08, 0.3)
			_tique_giro = Vector3(randf_range(-5, 5), randf_range(-12, 12), randf_range(-8, 8)) * tiques
		if not imovel:
			extra = Vector3(sin(_t * 1.1) * 0.8, sin(_t * 0.7) * 1.2, 0) * tiques
		if _tique > 0.0:
			extra += _tique_giro * (0.6 + 0.4 * sin(_t * 70.0))
	if _vivo:
		_viver(delta)
	_aplicar(extra)


## Anda o roteiro das caras, pisca, treme o olhar e mexe a orelha.
func _viver(delta: float) -> void:
	_visto = Time.get_ticks_msec()
	_roteiro_t += delta
	if _roteiro.size() > 2 and _roteiro_t >= float(_roteiro[1]):
		_roteiro = _roteiro.slice(2)
		_roteiro_t = 0.0
		_cara_alvo = Expressoes.cara(id, _roteiro[0])
	var k := 1.0 - exp(-rapidez * 0.8 * delta)
	for j: String in _cara_alvo:
		_cara[j] = lerp(_cara[j], _cara_alvo[j], k)
	_mostrar_cara()
	if tiques <= 0.0:
		_pisca = 1.0
		_salto = Vector3.ZERO
		_orelha = 0.0
		return
	_pisca -= delta
	if _pisca < -0.5:
		_pisca = 0.12 if randf() < 0.1 else randf_range(3.0, 11.0) # às vezes pisca duas vezes
		_pisca_atraso = 0.09 if randf() < 0.3 else 0.0 # e às vezes um olho atrasa
	_salto_t -= delta
	if _salto_t < 0.0:
		_salto_t = randf_range(1.2, 5.0)
		_salto = Vector3(randf_range(-1.5, 1.5), 0, randf_range(-2.5, 2.5))
	_orelha -= delta
	if _orelha < _orelha_fim:
		_orelha_fim = -randf_range(18.0, 60.0)
		_orelha = 0.28
		_orelha_lado = "E" if randf() < 0.5 else "D"


## Quanto a pálpebra está fechada pela piscada, de 0 a 1.
func _piscada(lado: String) -> float:
	var t := -_pisca - (_pisca_atraso if lado == "D" else 0.0)
	return smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.10, 0.24, t))


func _mostrar_cara() -> void:
	for m in _malhas:
		for f: String in ["sorriso", "rosnado"]:
			var i := m.find_blend_shape_by_name(f)
			if i >= 0 and not is_equal_approx(m.get_blend_shape_value(i), _cara[f]):
				m.set_blend_shape_value(i, _cara[f])
	olho_acoes("tamanho", _tam_pedido)
	olho_acoes("pupila", _cara.pupila)


## Soma a cara à junta `j`. Os lados são espelhados: o mesmo número faz o mesmo movimento nos dois.
func _rosto(j: String, n: Node3D, e: Vector3) -> Vector3:
	var lado := j.right(1)
	var tipo := j.left(-1)
	var c := Vector3.ZERO
	if tipo in ["sobr", "palp", "palp2", "orelha"]:
		c = (_cara[tipo] as Vector3) + (_cara.get(j, Vector3.ZERO) as Vector3)
	match tipo:
		"sobr": # escorrega pela testa em vez de subir reto, para não descolar
			var sobe := Quaternion(Vector3.RIGHT, deg_to_rad(-c.x))
			var raio := Vector3(0, 37, 48) * PX * (2.2 if porte > 1.0 else 1.0)
			n.position = _repouso[j] + sobe * raio - raio + Vector3(c.z if lado == "E" else -c.z, 0, 0) * PX
			return Vector3(-c.x, c.y if lado == "E" else -c.y, 0)
		"palp":
			var x := lerpf(c.x + (_atual.get("palp", Vector3.ZERO) as Vector3).x, 50.0, _piscada(lado))
			return Vector3(x, c.y if lado == "E" else -c.y, 0)
		"palp2":
			return Vector3(lerpf(c.x, -24.0, _piscada(lado)), 0, 0)
		"orelha":
			if lado == _orelha_lado and _orelha > 0.0:
				c += Vector3(-10, -9, 0) * sin(_orelha / 0.28 * TAU * 1.5) * tiques
			return e + Vector3(c.x, c.y if lado == "E" else -c.y, 0)
		"boch":
			n.position = _repouso[j] + Vector3(0, 4.5, 1.5) * PX * float(_cara.sorriso)
	if j == "boca" or j == "cabeca":
		return e + (_cara[j] as Vector3)
	return e


func _aplicar(extra: Vector3) -> void:
	for j: String in juntas:
		var n: Node3D = juntas[j]
		var e: Vector3 = _atual.get(j, Vector3.ZERO)
		if _puxao > 0.0 and tranco.has(j):
			e += (tranco[j] as Vector3) * _puxao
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
			if _vivo:
				e += (_cara.olhos as Vector3) + _salto
			var solto := e
			if alvo_olhar:
				n.quaternion = Quaternion.IDENTITY
				var d := n.global_transform.basis.orthonormalized().inverse() * (alvo_olhar.global_position - n.global_position)
				e = Vector3(clampf(rad_to_deg(-atan2(d.y, d.z)), -20, 20), 0, clampf(rad_to_deg(atan2(d.x, d.z)), -26, 26))
				if _vivo:
					e = solto.lerp(e + _salto, float(_cara.segue) * persegue)
				else:
					e = solto.lerp(e, persegue)
		elif j == "tronco":
			e.x += extra.x * 0.6
		if _vivo:
			e = _rosto(j, n, e)
		n.quaternion = _mira * giro(e) if j == "cabeca" else giro(e)
