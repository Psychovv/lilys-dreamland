class_name Segredos
extends Node
## Os segredos da noite. Nenhum mexe nas regras: ninguém ganha nem perde por causa deles.

const CHANCE_CORREDOR := 0.16 ## de um cartaz do corredor sair do lugar, a cada vez que o jogador larga aquela câmera
const CHANCE_VAZIO := 0.30 ## de o bicho sumir do próprio cartaz, se ele estiver mesmo andando por aí
const CHANCE_PELUCIA := 0.6 ## de a pelúcia do salão chegar mais perto, a cada vez que a câmera abre
const CHANCE_DOURADA := 0.001 ## por noite
const TEMPO_DOURADA := 5.0 ## segundos olhando para ela até o susto
const CANSOU := 10 ## vezes que dá para apertar o nariz

## Quem é o dono de cada cartaz, onde fica o nariz dele no desenho (0 a 1) e o tom da buzina.
const DONOS := {"p1": ["cao", Vector2(0.480, 0.462), 0.84], "p2": ["kiki", Vector2(0.470, 0.440), 1.22], "p3": ["lola", Vector2(0.497, 0.548), 1.1],
	"p4": ["lily", Vector2(0.560, 0.474), 1.0], "p5": ["coruja", Vector2.ZERO, 1.0]}
const NARIZES := ["p4", "p0"] ## os cartazes do escritório que dá para alcançar
## Os três brinquedos da mesa: lugar no escritório, nota em semitons a partir do ré e cor. Fá#, mi, ré é o começo da cantiga da coruja.
const BRINQUEDOS := [[Vector3(1.12, 0.95, -1.5), 0, Color(0.75, 0.25, 0.6)], [Vector3(1.29, 0.95, -1.5), 4, Color(1.0, 0.7, 0.2)], [Vector3(1.46, 0.95, -1.5), 2, Color(0.25, 0.5, 1.0)]]
const CANTIGA := [4, 2, 0]
## Onde a pelúcia já foi vista no salão. No último ela está na frente da câmera; depois, aparece na mesa do escritório.
const PASSOS := [Vector3(3.2, 0, -4.6), Vector3(1.75, 0.76, 0.34), Vector3(-1.33, 0.76, -1.62), Vector3(-0.75, 0.76, 0.36), Vector3(-3.0, 0, 0.0), Vector3(-3.74, 2.12, 3.98)]
const MESA := Vector3(0.10, 0.84, -1.55)
const CAMADA_PELUCIA := 1 << 10 ## camadas de luz só deles: a da sala é pouca para quem não faz parte dela
const CAMADA_DOURADA := 1 << 11

var assustando := false ## a dourada está dando o susto: a câmera é dele
var dourada: Animatronico
var pelucia: Node3D
var passo := -1 ## em qual dos PASSOS a pelúcia está. -1 ainda não apareceu
var _casa := {} ## id: a sala de onde ele sai
var _vazio := {} ## cartaz: já está sem o bicho
var _apertos := 0
var _notas: Array[int] = []
var _vem := false ## a dourada aparece na próxima vez que as câmeras fecharem
var _hora_dela := -1
var _olhando := 0.0

@onready var noite: Noite = get_parent()
@onready var escritorio: Escritorio = noite.salas[&"escritorio"]


func _ready() -> void:
	for id: String in Elenco.ORDEM:
		_casa[id] = Turno.sala_de(noite.turno.onde_esta(id))
	if randf() < CHANCE_DOURADA:
		_hora_dela = randi_range(1, 4)


## O jogador parou de olhar `de` e passou a olhar `para`. Tudo que muda, muda no lugar que ele largou.
func trocou(de: StringName, para: StringName) -> void:
	_sumir()
	if noite.turno.sem_energia or not noite.turno.ativo:
		return
	if noite.sorteia:
		if de == &"escritorio":
			_apertos = 0
			_esvaziar(escritorio)
		elif de == &"tras":
			_esvaziar(escritorio.tras)
		elif de:
			if de in [&"corredor_e", &"corredor_d"]:
				_mexer_no_corredor(noite.salas[de])
			_esvaziar(noite.salas[de])
		if para == &"salao" and noite.turno.numero >= 2 and randf() < CHANCE_PELUCIA:
			andar_pelucia()
		elif de == &"salao" and passo == PASSOS.size() - 1:
			_por_na_mesa()
	if para == &"escritorio" and de != &"tras" and de and (_vem or (_hora_dela >= 0 and noite.turno.hora >= _hora_dela)):
		_vem = false
		_hora_dela = -1
		aparecer()


# ------------------------------------------------------------------ cartazes

## Quem está fora de casa às vezes some do próprio cartaz. Quando ele volta para casa, volta para o cartaz.
func _esvaziar(s: Sala) -> void:
	for c: String in s.cartazes:
		var nome := s.cartaz(c)
		var chave := s.name + c
		var fora: bool = DONOS.has(nome) and Turno.sala_de(noite.turno.onde_esta(DONOS[nome][0])) != _casa[DONOS[nome][0]]
		_vazio[chave] = fora and (_vazio.get(chave, false) or randf() < CHANCE_VAZIO)
		s.por_cartaz(c, nome, "vazio" if _vazio[chave] else "")


func _mexer_no_corredor(s: Sala) -> void:
	var c := "p3" if s.cartazes.has("p3") else "p2"
	if s.has_meta("mexido"):
		if randf() < 0.45: # alguém põe de volta
			por_no_corredor(s, c, "")
	elif randf() < CHANCE_CORREDOR:
		por_no_corredor(s, c, ["torto", "chao", "encostado", "porta", "sumiu", "outro"].pick_random())


## Tira o cartaz do lugar. Vazio põe de volta na parede.
func por_no_corredor(s: Sala, c: String, jeito: String) -> void:
	var f := s.soltar_cartaz(c)
	var parede: Vector3 = f.get_meta("parede")
	var q := signf(parede.x) # de que lado do corredor ele fica
	f.visible = jeito != "sumiu"
	f.transform = Transform3D(Basis.IDENTITY, parede)
	s.por_cartaz(c, c)
	var luz := Vector3.ZERO
	match jeito:
		"torto": # preso por um canto só
			f.transform = Transform3D(Basis(Vector3.RIGHT, 0.62), parede + Vector3(0, -0.12, 0.1))
		"chao": # largado no meio do piso, de cara para cima
			f.transform = Transform3D(Basis(Vector3.UP, 0.5 * q) * Basis(Vector3.FORWARD, -PI / 2.0 * q), Vector3(-0.12 * q, 0.02, -2.5))
			luz = Vector3(0.34, 0.24, 0.14)
		"encostado": # em pé no chão, apoiado na porta do fundo
			f.transform = Transform3D(Basis(Vector3.RIGHT, -0.24) * Basis(Vector3.BACK, 0.10) * Basis(Vector3.UP, -PI / 2.0 * q), Vector3(0.05 * q, 0.50, -5.66))
			luz = Vector3(0.20, 0.14, 0.08)
		"porta": # na porta do fundo, de cabeça para baixo
			f.transform = Transform3D(Basis(Vector3.BACK, PI) * Basis(Vector3.UP, -PI / 2.0 * q), Vector3(0, 1.42, -5.86))
			luz = Vector3(0.20, 0.14, 0.08)
		"outro":
			s.por_cartaz(c, ["p1", "p2", "p3", "p4", "p5"].filter(func(n: String) -> bool: return n != c).pick_random())
	(s.cartazes[c] as ShaderMaterial).set_shader_parameter("luz_solta", luz)
	if jeito:
		s.set_meta("mexido", jeito)
	else:
		s.remove_meta("mexido")


# ------------------------------------------------------------------ cliques

## Um clique que não pegou em botão nenhum. Devolve se acertou alguma coisa.
func clicar(p: Vector2) -> bool:
	if noite.turno.costas or noite.turno.monitor or assustando:
		return false
	for c: String in NARIZES:
		var nome := escritorio.cartaz(c)
		if DONOS.has(nome) and nome != "p5" and not _vazio.get(escritorio.name + c, false) and _perto(p, escritorio.ponto_do_cartaz(c, DONOS[nome][1]), 0.055):
			_nariz(c, nome)
			return true
	for b: Array in BRINQUEDOS:
		if _perto(p, escritorio.to_global(b[0]), 0.085):
			_acender(b[0], b[2])
			_brinquedo(b[1])
			return true
	return false


## O clique caiu a menos de `raio` metros deste ponto? No mínimo uns milímetros de tela, para o dedo.
func _perto(p: Vector2, onde: Vector3, raio: float) -> bool:
	if noite.camera.is_position_behind(onde):
		return false
	var t := noite.camera.unproject_position(onde)
	var r := t.distance_to(noite.camera.unproject_position(onde + noite.camera.global_basis.x * raio))
	return p.distance_to(t) < maxf(r, 14.0)


## Fom-fom. Quem insiste ouve a buzina murchar, e o cartaz para de achar graça.
func _nariz(c: String, nome: String) -> void:
	_apertos += 1
	if _apertos > CANSOU:
		return
	var tom: float = DONOS[nome][2]
	if _apertos >= CANSOU - 3:
		tom *= 1.0 - 0.16 * (_apertos - CANSOU + 4)
	Som.tocar("nariz", -0.2, -5, tom)
	if _apertos == CANSOU and nome == "p4":
		escritorio.por_cartaz(c, nome, "encara")
		Som.tocar("presenca", 0, -6, 0.8)


## Um clarão da cor do brinquedo, para o jogador saber qual tocou.
func _acender(onde: Vector3, cor: Color) -> void:
	var g := Gradient.new()
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color.BLACK)
	var x := GradientTexture2D.new()
	x.gradient = g
	x.fill = GradientTexture2D.FILL_RADIAL
	x.fill_from = Vector2(0.5, 0.5)
	x.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = x
	m.albedo_color = cor * 0.7
	var q := MeshInstance3D.new()
	q.mesh = QuadMesh.new()
	(q.mesh as QuadMesh).size = Vector2.ONE * 0.34
	q.material_override = m
	q.position = onde + Vector3(0, 0, 0.16)
	escritorio.add_child(q)
	var w := create_tween()
	w.tween_property(m, "albedo_color", Color.BLACK, 0.7)
	w.tween_callback(q.queue_free)


func _brinquedo(nota: int) -> void:
	Som.tocar("brinquedo", 0.2, -6, pow(2.0, nota / 12.0))
	_notas.append(nota)
	if _notas.slice(-CANTIGA.size()) != CANTIGA:
		return
	_notas.clear()
	# o brinquedo continua sozinho, a luz fraqueja e alguém ouve
	_vem = true
	await get_tree().create_timer(0.7).timeout
	Som.tocar("ninar", 0.2, -8)
	if not noite.turno.queda and not noite.turno.sem_energia:
		escritorio.acender(0.45)
		await get_tree().create_timer(2.5).timeout
		if not noite.turno.queda and not noite.turno.sem_energia:
			escritorio.acender(1.0)


# ------------------------------------------------------------------ a pelúcia do salão

func andar_pelucia() -> void:
	if passo >= PASSOS.size() - 1:
		return
	passo += 1
	if pelucia == null:
		pelucia = _costurar()
		noite.salas[&"salao"].add_child(pelucia)
	_sentar(PASSOS[passo], noite.salas[&"salao"])
	(pelucia.get_node("Luz") as OmniLight3D).light_energy = 2.2 if passo == PASSOS.size() - 1 else 5.5


func _por_na_mesa() -> void:
	passo = PASSOS.size()
	pelucia.reparent(escritorio, false)
	_sentar(MESA, escritorio)
	(pelucia.get_node("Luz") as OmniLight3D).light_energy = 1.8


## Senta neste ponto da sala, virada para a câmera.
func _sentar(onde: Vector3, s: Sala) -> void:
	pelucia.position = onde
	var d := s.camera.position - onde
	pelucia.rotation = Vector3(0, atan2(d.x, d.z), 0)


## Um coelho de pano encardido, com um olho de botão só. A frente é +Z.
func _costurar() -> Node3D:
	var n := Node3D.new()
	var pano := _pano(Color(0.50, 0.29, 0.34))
	var claro := _pano(Color(0.52, 0.43, 0.42))
	var botao := _pano(Color(0.02, 0.02, 0.025))
	botao.albedo_texture = null
	botao.roughness = 0.2
	botao.metallic_specular = 0.8
	_bola(n, Vector3(0, 0.17, 0), Vector3(0.15, 0.175, 0.15), pano)
	_bola(n, Vector3(0, 0.17, 0.10), Vector3(0.09, 0.115, 0.08), claro)
	_bola(n, Vector3(0.03, 0.42, 0.03), Vector3(0.13, 0.122, 0.13), pano)
	_bola(n, Vector3(0.03, 0.385, 0.13), Vector3(0.06, 0.045, 0.05), claro)
	_bola(n, Vector3(-0.025, 0.45, 0.152), Vector3(0.026, 0.026, 0.014), botao)
	for q: float in [-1.0, 1.0]:
		_bola(n, Vector3(q * 0.17, 0.18, 0.08), Vector3(0.045, 0.12, 0.05), pano).rotation = Vector3(-0.5, 0, q * 0.45)
		_bola(n, Vector3(q * 0.09, 0.055, 0.18), Vector3(0.055, 0.055, 0.14), pano).rotation = Vector3(0, q * 0.25, 0)
	var l := OmniLight3D.new() # de cima e de lado: metade dela fica no escuro
	l.position = Vector3(-0.75, 1.1, 0.8)
	l.light_color = Color(1.0, 0.84, 0.66)
	l.name = "Luz"
	l.omni_range = 2.6
	l.light_cull_mask = CAMADA_PELUCIA
	n.add_child(l)
	_bola(n, Vector3(-0.03, 0.63, 0.0), Vector3(0.036, 0.13, 0.022), pano).rotation = Vector3(0, 0, 0.16)
	_bola(n, Vector3(0.14, 0.56, 0.02), Vector3(0.036, 0.13, 0.022), pano).rotation = Vector3(0.2, 0, -1.15)
	return n


func _pano(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.albedo_texture = Sala.SUJEIRA
	m.uv1_triplanar = true # sem a emenda da esfera no meio da cara
	m.uv1_scale = Vector3.ONE * 0.8
	m.roughness = 1.0
	m.metallic_specular = 0.1
	return m


func _bola(n: Node3D, onde: Vector3, raio: Vector3, m: Material) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	var e := SphereMesh.new()
	e.radius = 1.0
	e.height = 2.0
	e.radial_segments = 24
	e.rings = 12
	b.mesh = e
	b.material_override = m
	b.position = onde
	b.scale = raio
	b.layers = CAMADA_PELUCIA
	n.add_child(b)
	return b


# ------------------------------------------------------------------ a dourada

## Sentada na mesa, sem vida. Some se o jogador abrir as câmeras ou se virar; quem fica olhando leva o susto.
func aparecer() -> void:
	if dourada == null:
		dourada = Elenco.ficha("lily").cena.instantiate()
		noite.add_child(dourada)
		for m: MeshInstance3D in dourada.find_children("*", "MeshInstance3D", true, false):
			if m.material_override is ShaderMaterial:
				m.material_override.set_shader_parameter("ouro", 1.0)
				m.material_override.set_shader_parameter("desbota", 0.0)
			m.layers = 1 | CAMADA_DOURADA
	dourada.visible = true
	dourada.tiques = 0.0
	dourada.alvo_olhar = null
	dourada.global_transform = escritorio.global_transform * Transform3D(Basis(Vector3.UP, -0.08), Vector3(0.12, 0.0, -1.0))
	dourada.sombra.visible = false
	dourada.encarar(Vector3.ZERO, 0.0)
	dourada.posar({"tronco": Vector3(14, 6, 0), "pescoco": Vector3(16, 0, 0), "cabeca": Vector3(16, 20, 0), "boca": Vector3(16, 0, 0),
		"bracoE": Vector3(-14, 10, 0), "antebracoE": Vector3(-12, 0, 0), "bracoD": Vector3(-8, -14, 0), "antebracoD": Vector3(-20, 0, 0),
		"coxaE": Vector3(-84, -10, 0), "canelaE": Vector3(78, 0, 0), "coxaD": Vector3(-84, 14, 0), "canelaD": Vector3(70, 0, 0)}, true)
	dourada.expressao(&"vazio", true)
	dourada.global_position.y += 0.92 - (dourada.juntas["quadril"] as Node3D).global_position.y
	dourada.olho_acoes("oco", 1.0)
	dourada.iluminar(noite.camera.global_position, Vector3(48, 38, 3.4), Color(1.0, 0.80, 0.52), CAMADA_DOURADA, 40.0)
	dourada.luz = 1.0
	_olhando = 0.0
	Som.tocar("fundo_brinquedo", 0, -8, 0.55)


func _sumir() -> void:
	if dourada and not assustando:
		dourada.visible = false


func _process(delta: float) -> void:
	if dourada == null or not dourada.visible or assustando or not noite._pode_agir():
		if noite.turno.sem_energia or not noite.turno.ativo:
			_sumir()
		return
	_olhando += delta
	if _olhando >= TEMPO_DOURADA:
		_assustar()


## O turno para enquanto dura, e continua de onde estava.
func _assustar() -> void:
	assustando = true
	noite.turno.set_meta("pausado", true)
	noite.hud.visible = false
	_calar(true)
	escritorio.acender(0.05)
	dourada.olho_acoes("oco", 1.0)
	noite.susto.pos = noite.pos
	noite.susto.atacar(dourada, Elenco.ficha("lily"), noite.camera, false, true)


## Só o grito dela, que toca por fora do "jogo". O resto continua depois, a ligação também.
func _calar(sim: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"jogo"), sim)
	noite.telefone.stream_paused = sim


func _exit_tree() -> void:
	if assustando:
		_calar(false)


func acordar() -> void:
	assustando = false
	dourada.visible = false
	noite.turno.remove_meta("pausado")
	noite.hud.visible = true
	escritorio.acender(0.22 if noite.turno.queda else 1.0)
	noite._chiado = 1.0
	_calar(false)
	noite._atualizar_luz()
