class_name Noite
extends Node3D
## Junta tudo: ouve o Turno (regras) e mostra na tela (salas, bonecos, câmera, HUD e sons).

const CENAS_SALAS := {
	&"escritorio": "res://salas/escritorio.tscn", &"palco": "res://salas/palco.tscn", &"salao": "res://salas/salao.tscn",
	&"corredor_e": "res://salas/corredor_e.tscn", &"corredor_d": "res://salas/corredor_d.tscn",
	&"oficina": "res://salas/oficina.tscn", &"duto": "res://salas/duto.tscn", &"estoque": "res://salas/estoque.tscn",
	&"sala_jogos": "res://salas/sala_jogos.tscn", &"playground": "res://salas/playground.tscn", &"cozinha": "res://salas/cozinha.tscn",
	&"corredor_f": "res://salas/corredor_f.tscn", &"festas": "res://salas/festas.tscn"}
const CHANCE_CARTAZ := 0.10 ## de um cartaz do escritório mudar, a cada vez que o jogador para de olhar
const DUTO: Array[StringName] = [&"duto", &"duto2", &"grade"]
const AMBIENTE_FOTO := preload("res://efeitos/ambiente_foto.tres") ## sem mexer nos tons: a foto já vem pronta
const CHANCE_RARO := 0.07 ## de as duas do palco virarem para a câmera, a cada vez que ela abre
const CHANCE_OCO := 0.15 ## de os olhos virarem dois pontos brancos, a cada vez que uma câmera abre
const APAGADO_CAMERA := 0.25 ## quanto o olho escurece nas câmeras: 0 como na sala, 1 quase preto
const TREMEM := {"lola": &"corredor_e", "kiki": &"corredor_d", "ed": &"estoque2"} ## quem treme e onde
## Barulhos do prédio, de vez em quando. Não são pista de nada: vêm de longe e do meio, e quem anda pelos corredores soa sempre de um lado.
const FUNDO := {"fundo_passos_teto": -9.0, "fundo_passos_salao": -10.0, "fundo_cano": -11.0, "fundo_rangido": -12.0,
	"fundo_queda": -9.0, "fundo_porta": -9.0, "fundo_brinquedo": -15.0, "fundo_louca": -12.0, "fundo_vento": -10.0}
const CAMADA_PORTA := 2 ## camada de luz só dos corredores do escritório

@export var giro_maximo := 20.0 ## quanto a cabeça do jogador vira para cada lado, em graus

var salas := {}
var bonecos := {}
var _alvo_giro := 0.0   ## -1 a 1
var _giro := 0.0
var _vira := {}          ## sala: graus que a câmera dela está virada. Fica onde o jogador deixou
var _vira_alvo := 0.0
var _vista: StringName    ## sala que estava na tela
var _chiado := 0.0
var _falha := 0.0 ## 0 com imagem, 1 sem sinal
var _jeito := {} ## id: em qual dos jeitos do lugar cada um está
var sorteia := true ## falso só para as fotos de teste: todos no primeiro jeito
var _flagrado := {} ## id: já foi pego na luz nesta visita à porta
var sozinho := [] ## [quem, onde]: só para as fotos de teste
var sem_fotos := true ## força o 3D nas câmeras. As fotos voltam (false) quando forem refeitas com as poses novas
var _fim := false
var _apagao := -1.0
var _apagao_fim := 0.0
var _corre := 0.0
var _treme := 0.0
var _de_costas := 0.0 ## 0 de frente, 1 virado para o vidro
var _no_vidro := false ## a coruja está à vista do outro lado
var _unha := 0.0 ## segundos até ela arranhar o vidro de novo
var _panela := 0.0 ## segundos até mexer nas panelas de novo
var _abafado := 0.0
var _tremor := {} ## id: segundos até a próxima tremedeira
var _fundo := 12.0 ## segundos até o próximo barulho de fundo
var _fundo_antes := ""
var _oco := false ## nesta olhada, os olhos são só dois pontos brancos
var _raro := false ## nesta olhada, quem está no palco encara o jogador
var segredos := Segredos.new()

@onready var turno: Turno = $Turno
@onready var camera: Camera3D = $Camera
@onready var hud: Hud = $Hud
@onready var susto: Susto = $Susto
@onready var telefone: Telefone = $Telefone
@onready var pos: ShaderMaterial = $Acabamento/Pano.material
@onready var abertura: Control = $Abertura/Pano


func _ready() -> void:
	var i := 0
	for id: StringName in CENAS_SALAS:
		var s: Sala = load(CENAS_SALAS[id]).instantiate()
		s.position = Vector3(i * 40.0, 0, 0) # longe uma da outra, para as luzes não vazarem
		s.visible = false
		add_child(s)
		salas[id] = s
		i += 1
	for id in Elenco.ORDEM:
		var b: Animatronico = Elenco.ficha(id).cena.instantiate()
		b.visible = false
		b.alvo_olhar = camera
		add_child(b)
		bonecos[id] = b
	var e: Escritorio = salas[&"escritorio"]
	for l: Light3D in e.luzes.get_children():
		l.light_cull_mask = 1
	turno.hora_mudou.connect(_ao_mudar_hora)
	turno.energia_acabou.connect(_ao_acabar_energia)
	turno.alguem_moveu.connect(_ao_mover)
	turno.ed_correu.connect(func() -> void: Som.tocar("corrida", _lado_do_ed(), 2)) # o único que avisa de que lado vem: quase não dá tempo
	turno.ed_bateu.connect(_ao_bater)
	turno.coruja_saiu.connect(_ao_sair)
	turno.coruja_arrastou.connect(_ao_arrastar)
	turno.coruja_bateu.connect(_ao_bater_no_vidro)
	turno.audio_tocou.connect(_ao_tocar_audio)
	turno.audio_falhou.connect(func(_s: StringName) -> void: Som.tocar("isca_falha", 0, -5))
	turno.ar_acabou.connect(_ao_acabar_ar)
	turno.atacado.connect(_ao_ser_atacado)
	turno.venceu.connect(_ao_vencer)
	susto.terminou.connect(_ao_terminar_susto)
	hud.porta.connect(_porta)
	hud.luz.connect(_luz)
	hud.monitor.connect(_monitor)
	hud.sala.connect(_trocar_sala)
	hud.virar.connect(_virar_costas)
	hud.audio.connect(_audio)
	hud.disjuntor.connect(_religar)
	turno.disjuntor_caiu.connect(_ao_cair_disjuntor)
	turno.disjuntor_voltou.connect(_ao_voltar_disjuntor)
	hud.desligar.connect(telefone.desligar)
	telefone.falou.connect(hud.fala)
	telefone.desligou.connect(_ao_desligar)
	hud.sair.connect(func() -> void: Tela.ir("res://ui/menu/menu.tscn"))
	Tela.formato_mudou.connect(_ao_girar_tela)
	turno.comecar(Estado.noite_escolhida)
	add_child(segredos)
	_mostrar()
	_ajustar_lente()
	hud.comecar(turno)
	_abertura()


func _exit_tree() -> void:
	Som.parar_tudo()


## Letreiro "0h / Noite 1" antes de começar.
func _abertura() -> void:
	turno.set_meta("pausado", true)
	abertura.visible = true
	$Abertura/Pano/Noite.text = Estado.nome_noite(turno.numero)
	hud.visible = false
	await get_tree().create_timer(2.6).timeout
	Som.tocar("estatica", 0, -14)
	_chiado = 1.0
	abertura.visible = false
	hud.visible = true
	turno.remove_meta("pausado")
	Som.laco("ambiente", -7, 2.5)
	Som.laco("ventilador", -17, 1.5)
	var ligacao := Elenco.ligacao(turno.numero)
	if ligacao:
		hud.chamada(true)
		telefone.ligar(ligacao)
	else:
		hud.recados(turno.config.recados)


## Os recados esperam a ligação acabar.
func _ao_desligar() -> void:
	hud.chamada(false)
	hud.recados(turno.config.recados)


func _process(delta: float) -> void:
	if not turno.has_meta("pausado"):
		turno.tique(delta)
	_chiado = maxf(0.0, _chiado - delta * 2.2)
	_treme = maxf(0.0, _treme - delta)
	if not _fim and not segredos.assustando:
		_mover_camera(delta)
		_animar_ed(delta)
		_animar_coruja(delta)
		_animar_ar(delta)
		_animar_tremor(delta)
		_animar_fundo(delta)
		_animar_sinal(delta)
		_animar_cantiga()
		for b: Animatronico in bonecos.values():
			if b.visible and b.has_meta("porta"):
				b.luz = (salas[&"escritorio"] as Escritorio).luz_do_lado(b.get_meta("porta"))
			if b.visible and b.has_meta("entrada"):
				_encostar(b)
		for l: String in ["E", "D"]: # com a porta fechada, a lâmpada fraca é o que conta que ainda tem alguém ali
			var fraca := turno.fechado(l) and turno.quem_esta(&"porta_e" if l == "E" else &"porta_d") != ""
			(salas[&"escritorio"] as Escritorio).fraca[l] = fraca
			hud.fraca(l, fraca)
	_sombrear()
	if _apagao >= 0.0 and not _fim:
		_animar_apagao(delta)
	pos.set_shader_parameter("camera", 1.0 if turno.monitor else 0.0)
	pos.set_shader_parameter("chiado", _chiado * _chiado * (0.5 if Estado.menos_flashes else 1.0))


# ------------------------------------------------------------------ câmera

func _sala_atual() -> StringName:
	return turno.sala if turno.monitor else &"escritorio"


## Mostra só a sala que está sendo vista e coloca cada boneco no lugar.
func _mostrar() -> void:
	var atual := _sala_atual()
	for id: StringName in salas:
		salas[id].visible = id == atual
	for id: String in bonecos:
		_por_boneco(id)
	_fotografar()
	var c: Camera3D = salas[atual].camera
	camera.global_transform = c.global_transform
	_ajustar_lente()
	_vira_alvo = _vira.get(atual, 0.0) if atual != _vista else _vira_alvo
	if _vista != atual:
		segredos.trocou(_vista, atual)
	_vista = atual


## Se a sala à vista tem foto pré-renderizada com quem está nela, a foto entra no lugar do 3D.
func _fotografar() -> void:
	var tem := false
	if turno.monitor and not sem_fotos:
		var quem: Array[String] = []
		for id: String in Elenco.ORDEM:
			if (bonecos[id] as Animatronico).visible or bonecos[id].has_meta("na_foto"):
				quem.append(id)
		tem = (salas[turno.sala] as Sala).fotografar(quem)
		for id in quem:
			bonecos[id].visible = not tem
			if tem:
				bonecos[id].set_meta("na_foto", true)
	camera.environment = AMBIENTE_FOTO if tem else null
	pos.set_shader_parameter("pronta", 1.0 if tem else 0.0)


## A sombra de quem está à vista cai na sala. Quem está colado na câmera fica de fora: taparia tudo.
func _sombrear() -> void:
	var v := []
	for id: String in bonecos:
		var b: Animatronico = bonecos[id]
		if b.visible and not b.has_meta("colado"):
			var u := b.vulto()
			if not u.is_empty():
				v.append(u)
	(salas[_sala_atual()] as Sala).sombrear(v)


## O lugar com o jeito sorteado para esta visita. Só muda quando ele sai do lugar.
func _lugar_de(id: String) -> StringName:
	var lugar := turno.onde_esta(id)
	if not sorteia or not Lugares.LUGARES[id].has(lugar):
		return lugar
	if Lugares.base(_jeito.get(id, &"")) != lugar:
		_jeito[id] = Lugares.sortear(id, lugar)
	return _jeito[id]


func _por_boneco(id: String) -> void:
	var b: Animatronico = bonecos[id]
	var lugar: StringName = _lugar_de(id) if sozinho.is_empty() else (sozinho[1] if id == sozinho[0] else &"fora")
	if lugar == &"duto2" and _sala_atual() == &"escritorio": # do escritório, dá para ver os olhos dela no fim do duto
		lugar = &"vulto"
	var sala := Lugares.sala(lugar)
	b.visible = sala == _sala_atual()
	b.remove_meta("na_foto")
	if not b.visible:
		return
	Poses.colocar(b, id, lugar, salas[sala], salas[sala].camera.global_position, _raro and sala == &"palco")
	var parada := Lugares.base(lugar)
	var na_porta := parada in [&"porta_e", &"porta_d"]
	if na_porta:
		b.set_meta("porta", "E" if parada == &"porta_e" else "D")
	else:
		b.remove_meta("porta")
	if parada == &"vidro" and not (turno.get_node("Coruja") as IAEspreita).no_vidro() and sozinho.is_empty():
		b.visible = false # ainda está chegando
		return
	if IARota.PORTAS.has(parada):
		b.set_meta("entrada", IARota.PORTAS[parada])
		_encostar(b)
	else:
		b.remove_meta("entrada")
		b.chapa(Vector4.ZERO)
	var dele := 4 << Elenco.ORDEM.find(id) # camada da luz que é só dele
	for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
		m.layers = dele | (CAMADA_PORTA if na_porta else (0 if Lugares.colado(id, lugar) or Poses.de(id, lugar).get("escuro", false) or parada == &"vidro" else 1))
	b.luz = 0.0 if na_porta else 1.0
	Poses.iluminar(b, id, lugar, salas[sala].camera.global_position, dele)
	# na câmera o boneco é quase uma foto: imóvel e aos trancos
	b.imovel = sala != &"escritorio"
	b.olho_acoes("apagado", (1.0 if id == "lola" else APAGADO_CAMERA) if b.imovel else 0.0) # a coelha, sempre preto
	b.olho_acoes("oco", 1.0 if b.imovel and _oco else 0.0)
	if Lugares.colado(id, lugar):
		b.set_meta("colado", true)
	else:
		b.remove_meta("colado")
	b.quadros = 10.0 if b.imovel and id != "ed" else 0.0
	b.tiques = 0.0 if id == "cao" else (0.6 if na_porta else 1.0) # o Robby nunca se mexe à vista


## Quem está na porta ou na grade não se mexe quando ela fecha: a chapa cobre o que estiver para dentro.
func _encostar(b: Animatronico) -> void:
	b.chapa((salas[&"escritorio"] as Escritorio).chapa(b.get_meta("entrada")), (salas[&"escritorio"] as Escritorio).camera.global_position)


func _ao_girar_tela() -> void:
	if _fim or _apagao >= 0.0:
		_ajustar_lente()
	else:
		_mostrar() # quem está colado na câmera muda de lugar com a tela em pé


func _ajustar_lente() -> void:
	if _fim or not is_node_ready():
		return
	var c: Camera3D = salas[_sala_atual()].camera
	var t := Tela.area()
	var v := deg_to_rad(c.fov)
	# garante uma largura mínima de visão com o celular em pé
	var minimo := deg_to_rad(46.0 if _sala_atual() == &"escritorio" else 58.0)
	v = maxf(v, 2.0 * atan(tan(minimo / 2.0) / (t.x / t.y)))
	camera.fov = minf(rad_to_deg(v), 88.0)


func _giro_limite() -> float:
	var t := Tela.area()
	var meia := rad_to_deg(atan(tan(deg_to_rad(camera.fov / 2.0)) * t.x / t.y))
	return clampf(61.0 - meia, 8.0, 40.0) * giro_maximo / 20.0


func _mover_camera(delta: float) -> void:
	var c: Camera3D = salas[_sala_atual()].camera
	var base := c.global_transform
	if turno.monitor:
		_virar(turno.sala, delta)
		# balança um pouco sozinha, como câmera de segurança
		var g: float = _vira.get(turno.sala, 0.0) + sin(Time.get_ticks_msec() * 0.00032) * 1.2
		var baixo := 17.0 if Tela.em_pe else 0.0 # em pé o mapa cobre a metade de baixo: a sala sobe na tela
		camera.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(-g)) * base.basis * Basis(Vector3.RIGHT, deg_to_rad(-baixo)), base.origin)
		return
	_giro = lerpf(_giro if absf(_giro) <= 1.0 else 0.0, _alvo_giro, 1.0 - exp(-7.0 * delta))
	_de_costas = move_toward(_de_costas, 1.0 if turno.costas else 0.0, delta * 2.6)
	var ang := deg_to_rad(-_giro * _giro_limite()) - PI * smoothstep(0.0, 1.0, _de_costas)
	var tr := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.03 * _treme
	camera.global_transform = Transform3D(Basis(Vector3.UP, ang) * base.basis, base.origin + tr)


## Até onde a câmera da sala vira para cada lado, em graus.
func _limite_vira(sala: StringName) -> Vector2:
	var s: Sala = salas[sala]
	var t := Tela.area()
	# a tela em pé mostra menos dos lados e vira mais, a comprida mostra mais e vira menos: o canto alcançado é o mesmo
	var deitada := rad_to_deg(atan(tan(deg_to_rad(s.camera.fov / 2.0)) * 16.0 / 9.0))
	var agora := rad_to_deg(atan(tan(deg_to_rad(camera.fov / 2.0)) * t.x / t.y))
	return (s.vira + Vector2.ONE * (deitada - agora)).max(Vector2(3, 3))


## O motor da câmera: segue o dedo, o mouse ou as teclas, com um pouco de atraso.
func _virar(sala: StringName, delta: float) -> void:
	var lim := _limite_vira(sala)
	if not turno.has_meta("pausado"):
		_vira_alvo += (Input.get_axis("luz_e", "luz_d") + Input.get_axis("ui_left", "ui_right")) * 32.0 * delta
	_vira_alvo = clampf(_vira_alvo, -lim.x, lim.y)
	_vira[sala] = lerpf(_vira.get(sala, 0.0), _vira_alvo, 1.0 - exp(-6.0 * delta))
	hud.mostrar_vira(remap(_vira[sala], -lim.x, lim.y, -1.0, 1.0))


## Arrastar puxa a imagem: o dedo para a esquerda mostra o que está à direita.
func _arrastar_camera(dx: float) -> void:
	_vira_alvo -= dx / Tela.area().x * 70.0 * Estado.sensibilidade


func _unhandled_input(ev: InputEvent) -> void:
	if _fim:
		return
	if turno.monitor:
		if ev is InputEventScreenDrag:
			_arrastar_camera(ev.relative.x)
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _pode_agir():
		segredos.clicar(ev.position)
	if ev is InputEventScreenDrag:
		_alvo_giro = clampf(_alvo_giro - ev.relative.x / Tela.area().x * 2.6 * Estado.sensibilidade, -1, 1)
	elif ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION:
		_alvo_giro = clampf((ev.position.x / Tela.area().x - 0.5) * 2.5 * Estado.sensibilidade, -1, 1)


func _input(ev: InputEvent) -> void:
	if turno.monitor and ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_arrastar_camera(ev.relative.x)
	if ev is InputEventMouseMotion and ev.device != InputEvent.DEVICE_ID_EMULATION and not turno.monitor and not _fim:
		_alvo_giro = clampf((ev.position.x / Tela.area().x - 0.5) * 2.5 * Estado.sensibilidade, -1, 1)
	if ev.is_echo() or not ev.is_pressed():
		return
	if ev.is_action("porta_e"): _porta("E")
	elif ev.is_action("porta_d"): _porta("D")
	elif ev.is_action("luz_e"): _luz("E")
	elif ev.is_action("luz_d"): _luz("D")
	elif ev.is_action("duto"): _porta("V")
	elif ev.is_action("cameras"): _monitor()
	elif ev.is_action("virar"): _virar_costas()
	elif ev.is_action("audio"): _audio()
	elif ev.is_action("disjuntor"): _religar()
	elif ev.is_action("desligar"): telefone.desligar()
	elif ev.is_action("pausar"):
		get_viewport().set_input_as_handled() # senão o HUD recebe a mesma tecla e despausa na hora
		if hud.visible: # na abertura e no susto o menu de pausa não aparece
			hud.pausar()


# ------------------------------------------------------------------ ações do jogador

func _pode_agir() -> bool:
	return turno.ativo and not turno.sem_energia and not turno.has_meta("pausado")


func _porta(lado: String) -> void:
	if not _pode_agir() or turno.monitor or turno.costas:
		return
	if turno.queda:
		Som.tocar("clique", 0, -4, 0.6)
		return
	turno.alternar_porta(lado)
	var fechou := turno.fechado(lado)
	(salas[&"escritorio"] as Escritorio).fechar(lado, fechou)
	if lado == "V":
		Som.tocar("grade", 0, 0 if fechou else -5, 1.0 if fechou else 1.25)
		_alvo_giro = 0.0 if Tela.em_pe else _alvo_giro
	else:
		Som.tocar("porta_fecha" if fechou else "porta_abre", -1 if lado == "E" else 1)
		_olhar(lado)
		if fechou:
			_treme = 0.25
	hud.atualizar()


func _luz(lado: String) -> void:
	if not _pode_agir() or turno.monitor or turno.costas:
		return
	if turno.queda:
		Som.tocar("clique", 0, -4, 0.6)
		return
	turno.alternar_luz(lado)
	Som.tocar("clique")
	_atualizar_luz()
	_olhar(lado)
	var na_luz := turno.quem_esta(&"porta_e" if lado == "E" else &"porta_d")
	if turno.luz != "" and na_luz != "" and not turno.fechado(lado) and not _flagrado.has(na_luz):
		_flagrado[na_luz] = true # só na primeira vez que o vê ali: é o que separa o susto do barulho
		Som.tocar("flagra", -0.6 if lado == "E" else 0.6, -3)
		_treme = 0.12
	hud.atualizar()


func _atualizar_luz() -> void:
	var e: Escritorio = salas[&"escritorio"]
	e.luz("E", turno.luz == "E")
	e.luz("D", turno.luz == "D")
	if turno.luz != "":
		Som.laco("luz_zumbido", -13, 0.03)
	else:
		Som.parar("luz_zumbido", 0.05)


## Com o celular em pé a tela é estreita, então vira a cabeça para o lado do botão.
func _olhar(lado: String) -> void:
	if Tela.em_pe:
		_alvo_giro = -1.0 if lado == "E" else 1.0


func _monitor() -> void:
	if not _pode_agir():
		return
	turno.abrir_monitor(not turno.monitor)
	Som.tocar("monitor_abre" if turno.monitor else "monitor_fecha", 0, -4)
	if turno.monitor:
		Som.laco("chiado_camera", -20, 0.1)
		_mexer_nos_cartazes()
	else:
		Som.parar("chiado_camera", 0.1)
		_giro = _alvo_giro
	_de_costas = 0.0
	_atualizar_luz()
	_chiado = 0.75
	_raro = randf() < CHANCE_RARO
	_oco = randf() < CHANCE_OCO
	_mostrar()
	hud.atualizar()


## Vira para o vidro de trás e volta.
func _virar_costas() -> void:
	if not _pode_agir() or turno.monitor:
		return
	turno.virar(not turno.costas)
	if turno.costas:
		_mexer_nos_cartazes()
		segredos.trocou(&"escritorio", &"tras")
	else:
		segredos.trocou(&"tras", &"escritorio")
	Som.tocar("virar", 0, -4)
	_atualizar_luz()
	hud.atualizar()


func _religar() -> void:
	if _pode_agir() and turno.costas:
		turno.religar()


func _ao_cair_disjuntor() -> void:
	Som.tocar("disjuntor_cai", 0, 0)
	(salas[&"escritorio"] as Escritorio).acender(0.22)
	_atualizar_luz()
	hud.atualizar()


func _ao_voltar_disjuntor() -> void:
	Som.tocar("disjuntor_volta", 0, 0)
	(salas[&"escritorio"] as Escritorio).acender(1.0)
	hud.atualizar()


## Tem alguém trocando os cartazes de lugar. Só acontece com o jogador olhando para outro lado.
func _mexer_nos_cartazes() -> void:
	if turno.numero >= 2 and turno.hora >= 1 and randf() < (CHANCE_CARTAZ if turno.numero < 4 else CHANCE_CARTAZ * 2.0):
		(salas[&"escritorio"] as Escritorio).trocar_cartazes()


## A cantiga no alto-falante da câmera aberta.
func _audio() -> void:
	if not _pode_agir() or not turno.monitor:
		return
	if turno.recarga > 0.0:
		Som.tocar("clique", 0, -6, 0.7)
		return
	turno.tocar_audio()
	hud.atualizar()


func _trocar_sala(id: StringName) -> void:
	if not turno.monitor or turno.sala == id:
		return
	turno.sala = id
	Som.tocar("troca_camera", 0, -5)
	_chiado = 0.8
	_raro = randf() < CHANCE_RARO
	_oco = randf() < CHANCE_OCO
	_falha = 1.0 if turno.sem_sinal(id) else 0.0
	_mostrar()
	hud.atualizar()


# ------------------------------------------------------------------ acontecimentos

func _ao_mover(id: String, de: StringName, para: StringName) -> void:
	_flagrado.erase(id)
	if turno.sendo_visto(de) or turno.sendo_visto(para):
		_chiado = 1.0
		Som.tocar("estatica", 0, -9)
	# os passos são iguais para todos, sem lado e sem distância: dizem que alguém andou, e só. Quem quer saber, olha
	if de in DUTO or para in DUTO:
		Som.tocar("duto", 0, -7)
	elif id not in ["ed", "coruja"]: # o barulho dela é o arrasto, em _ao_arrastar, e o dele é a corrida
		Som.tocar("passos", 0, -7, randf_range(0.92, 1.06))
	if id == "ed" and para in [&"corredor_e", &"corredor_d"]:
		_corre = 0.0
	if de in [&"porta_e", &"porta_d"] and turno.luz != "" and not Estado.menos_flashes:
		# a luz falha no momento em que ele some
		(salas[&"escritorio"] as Escritorio).luz(turno.luz, false)
		get_tree().create_timer(0.18).timeout.connect(_atualizar_luz)
	_por_boneco(id)
	_fotografar()


## O Ed atravessa o corredor correndo de verdade.
func _animar_ed(delta: float) -> void:
	var lugar := turno.onde_esta("ed")
	if lugar not in [&"corredor_e", &"corredor_d"]:
		return
	_corre += delta
	var b: Animatronico = bonecos["ed"]
	if not b.visible:
		return
	var s: Sala = salas[lugar]
	b.global_position = s.to_global(Vector3(sin(_corre * 9.0) * 0.06, absf(sin(_corre * 13.0)) * 0.05, lerpf(-4.6, 2.6, minf(_corre / 2.9, 1.0))))
	var p: Dictionary = (Poses.de("ed", lugar).pose as Dictionary).duplicate()
	var f := sin(_corre * 13.0)
	p["coxaE"] = Vector3(-30 * f - 12, 0, 0)
	p["canelaE"] = Vector3(maxf(0.0, f) * 55 + 8, 0, 0)
	p["coxaD"] = Vector3(30 * f - 12, 0, 0)
	p["canelaD"] = Vector3(maxf(0.0, -f) * 55 + 8, 0, 0)
	p["tronco"] = Vector3(16, -8 * f, 0)
	b.posar(p, true)
	b.encarar(s.camera.global_position)
	Poses.iluminar(b, "ed", lugar, s.camera.global_position, 4 << Elenco.ORDEM.find("ed"))


## A coruja do outro lado do vidro: a luz fraca atrás dela, as unhas e, na cozinha, as panelas.
func _animar_coruja(delta: float) -> void:
	var ia: IAEspreita = turno.get_node("Coruja")
	if ia.no_vidro() != _no_vidro:
		_no_vidro = ia.no_vidro()
		_unha = 0.4
		_por_boneco("coruja")
		(salas[&"escritorio"] as Escritorio).quem_atras(_no_vidro)
	if _no_vidro and turno.costas:
		(salas[&"escritorio"] as Escritorio).respirar((bonecos["coruja"].juntas["boca"] as Node3D).global_position)
	if not turno.ativo or turno.has_meta("pausado"):
		return
	_unha -= delta
	if _no_vidro and _unha <= 0.0:
		_unha = randf_range(4.5, 7.5)
		Som.tocar("vidro_unha", 0, -3 if turno.costas else (-14 if turno.monitor else -8), randf_range(0.92, 1.05))
	_panela -= delta
	if ia.indice == 0 and ia.arrasto <= 0.0 and _panela <= 0.0:
		_panela = randf_range(6.0, 10.0)
		Som.tocar("panelas", 0, -4 if turno.sendo_visto(&"cozinha") else -13, randf_range(0.94, 1.04))


## Grade fechada tempo demais: o ar some e a vista embaça.
func _animar_ar(delta: float) -> void:
	_abafado = move_toward(_abafado, smoothstep(60.0, 5.0, turno.ar), delta)
	pos.set_shader_parameter("abafado", _abafado * (0.35 if turno.monitor else 1.0))
	if turno.ar < 55.0 and not turno.sem_energia:
		Som.laco("abafado", -8, 1.5)
	elif turno.ar > 65.0:
		Som.parar("abafado", 1.5)


func _ao_acabar_ar() -> void:
	(salas[&"escritorio"] as Escritorio).fechar("V", false)
	Som.tocar("grade", 0, 0, 1.25)
	hud.atualizar()


## A tremedeira de quem está a um passo da porta. Só quem está olhando a câmera vê e ouve.
## Uma logo que ela chega e depois só de vez em quando, um pouco mais a partir da noite 4. O Ed só dá um tranco, quando acorda.
func _animar_tremor(delta: float) -> void:
	if not turno.ativo or turno.sem_energia or turno.has_meta("pausado"):
		return
	for id: String in TREMEM:
		if turno.onde_esta(id) != TREMEM[id]:
			_tremor.erase(id)
			continue
		if not _tremor.has(id):
			_tremor[id] = randf_range(1.0, 2.5)
		_tremor[id] -= delta
		if _tremor[id] > 0.0:
			continue
		var forte := turno.numero >= 4
		var dura := 0.35 if id == "ed" else randf_range(0.5, 1.1 if forte else 0.8)
		_tremor[id] = INF if id == "ed" else dura + (randf_range(9.0, 18.0) if forte else randf_range(20.0, 38.0))
		var b: Animatronico = bonecos[id]
		var a_vista := turno.sendo_visto(TREMEM[id])
		if a_vista:
			b.tremer(dura)
			Som.tocar("tremor", 0.0, -4.0, randf_range(0.9, 1.1))


## Um barulho por vez, nunca o mesmo duas vezes seguidas. Cala no apagão.
func _animar_fundo(delta: float) -> void:
	if not turno.ativo or turno.sem_energia or turno.has_meta("pausado"):
		return
	_fundo -= delta
	if _fundo > 0.0:
		return
	_fundo = randf_range(14.0, 32.0)
	var nomes := FUNDO.keys().filter(func(n: String) -> bool: return n != _fundo_antes)
	_fundo_antes = nomes.pick_random()
	Som.tocar(_fundo_antes, 0.0, FUNDO[_fundo_antes] - (4.0 if turno.monitor else 0.0), randf_range(0.92, 1.06))


func _lado_do_ed() -> float:
	return -1.0 if (turno.get_node("Ed") as IACorredor).lado == "E" else 1.0


func _ao_bater() -> void:
	Som.tocar("batida", _lado_do_ed(), 3)
	_treme = 1.0
	hud.atualizar()


func _ao_sair() -> void:
	Som.tocar("coruja_voz", 0, -7)


## Cada trecho que ela se arrasta. Quanto mais perto, mais alto, e pela câmera dá para ouvir como se fosse ali.
func _ao_arrastar(lugar: StringName) -> void:
	var db: float = {&"cozinha": -13.0, &"oficina": -10.0, &"corredor_f": -6.0, &"vidro": 1.0}[lugar]
	if turno.monitor and turno.sem_sinal(turno.sala):
		db = maxf(db, 1.0)
	Som.tocar("arrasto_%d" % randi_range(1, 3), 0, db, randf_range(0.94, 1.04))


func _ao_bater_no_vidro(trincas: int) -> void:
	Som.tocar("vidro_trinca", 0, 1)
	_treme = 0.7
	(salas[&"escritorio"] as Escritorio).trincar(trincas)


func _ao_tocar_audio(sala: StringName, atraiu: bool) -> void:
	Som.tocar("isca", 0, -6)
	hud.mapa.tocar(sala)
	if atraiu:
		get_tree().create_timer(1.1).timeout.connect(func() -> void:
			if turno.ativo:
				Som.tocar("coruja_voz", 0, -13, 0.85))


## A imagem da câmera cai enquanto ela se arrasta por ali e volta com ela já parada.
func _animar_sinal(delta: float) -> void:
	var caiu := turno.monitor and turno.sem_sinal(turno.sala)
	var antes := _falha
	_falha = move_toward(_falha, 1.0 if caiu else 0.0, delta * (6.0 if caiu else 3.0)) if turno.monitor else 0.0
	if caiu:
		Som.laco("sem_sinal", -9, 0.05)
	elif antes > 0.0:
		Som.parar("sem_sinal", 0.1)
	if antes >= 1.0 and _falha < 1.0 and turno.monitor:
		Som.tocar("estatica", 0, -9)
		if Turno.sala_de(turno.onde_esta("coruja")) == turno.sala:
			Som.tocar("coruja_voz", 0, -5, randf_range(0.9, 1.05))
	hud.sem_sinal(_falha >= 1.0)
	pos.set_shader_parameter("falha", _falha)


## A cantiga de ninar da coruja: só na câmera da oficina e só enquanto ela está lá. Se parou, ela saiu.
func _animar_cantiga() -> void:
	var coruja: IAEspreita = turno.get_node("Coruja")
	var em_casa := coruja.agressividade > 0.0 and Turno.sala_de(coruja.local()) == &"oficina"
	if em_casa and turno.sendo_visto(&"oficina") and not turno.sem_sinal(&"oficina"):
		Som.laco("cantiga_coruja", -9, 0.15)
	else:
		Som.parar("cantiga_coruja", 0.15)


func _ao_mudar_hora(h: int) -> void:
	if h < Turno.HORAS:
		Som.tocar("hora", 0, -10)
	hud.atualizar()


func _ao_acabar_energia() -> void:
	telefone.desligar(false)
	Som.parar_tudo(0.05)
	Som.tocar("apagao", 0, 2)
	(salas[&"escritorio"] as Escritorio).apagao()
	hud.apagar()
	_apagao = 0.0
	_apagao_fim = randf_range(13.0, 21.0)
	_mostrar()
	for id: String in bonecos:
		bonecos[id].visible = false


## No escuro, a Lily aparece na porta esquerda ao som da caixinha de música.
func _animar_apagao(delta: float) -> void:
	var antes := _apagao
	_apagao += delta
	var b: Animatronico = bonecos["lily"]
	if antes < 4.0 and _apagao >= 4.0:
		Som.tocar("caixinha", -1, -2)
		_alvo_giro = -0.8
		Poses.colocar(b, "lily", &"apagao", salas[&"escritorio"], camera.global_position)
		b.luz = 0.0
		b.quadros = 0.0
		for m: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			m.layers = CAMADA_PORTA
		b.olho_acoes("brilho", 1.6)
		b.olho_acoes("apagado", 0.0)
		b.olho_acoes("oco", 0.0)
		$LuzApagao.global_position = b.rosto() + (camera.global_position - b.rosto()).normalized() * 0.75 + Vector3(0, -0.55, 0)
		$LuzApagao.visible = true
		(salas[&"escritorio"] as Escritorio).parametro("ambiente", 0.012)
		b.visible = true
	if _apagao >= 4.0:
		var pisca := sin(_apagao * 13.0) + sin(_apagao * 31.0) > -0.5
		b.visible = _apagao < _apagao_fim - 2.2 and (pisca or Estado.menos_flashes)
		$LuzApagao.visible = b.visible
	if antes < _apagao_fim - 2.2 and _apagao >= _apagao_fim - 2.2:
		Som.silencio()
	if _apagao >= _apagao_fim:
		_ao_ser_atacado("lily")


func _ao_ser_atacado(id: String) -> void:
	if _fim:
		return
	turno.ativo = false
	telefone.desligar(false)
	var estava_na_camera := turno.monitor
	turno.monitor = false
	bonecos[id].olho_acoes("apagado", 0.0)
	bonecos[id].olho_acoes("oco", 0.0)
	pos.set_shader_parameter("falha", 0.0)
	pos.set_shader_parameter("abafado", 0.0)
	hud.sem_sinal(false)
	Som.silencio()
	hud.visible = false
	if estava_na_camera:
		_chiado = 1.0
	if id == "coruja":
		_de_costas = 1.0 if turno.costas else 0.0
	_mostrar()
	_mover_camera(1.0)
	_fim = true
	if id == "coruja":
		await _quebrar_vidro()
	for o: String in bonecos:
		bonecos[o].visible = false
	# um instante de escuro e silêncio antes do bote
	var e: Escritorio = salas[&"escritorio"]
	e.luz("E", false)
	e.luz("D", false)
	e.acender(0.10 if not turno.sem_energia else 0.0)
	await get_tree().create_timer(0.22).timeout
	for m: MeshInstance3D in bonecos[id].find_children("*", "MeshInstance3D", true, false):
		m.layers = 1
	pos.set_shader_parameter("vermelho", 0.06)
	# a sala volta a aparecer atrás dele: ele está aqui dentro, não num fundo preto
	if turno.sem_energia:
		e.parametro("ambiente", 0.10)
	else:
		e.acender(0.62)
	susto.pos = pos
	# a Lily tem dois sustos: pela grade é sorteado, no apagão ela vem sempre por baixo
	susto.atacar(bonecos[id], Elenco.ficha(id), camera, turno.sem_energia or randf() < 0.5)
	Resultado.guardar(false, turno, id)


## O vidro cede e a cabeça do jogador vira sozinha. Ela ainda está do outro lado.
func _quebrar_vidro() -> void:
	(salas[&"escritorio"] as Escritorio).trincar(IAEspreita.TRINCAS)
	Som.tocar("vidro_quebra", 0, 2)
	var de := camera.global_transform
	var ate: Transform3D = salas[&"escritorio"].camera.global_transform
	ate.basis = Basis(Vector3.UP, PI) * ate.basis
	var t := create_tween()
	t.tween_method(func(k: float) -> void:
		var tr := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.02
		camera.global_transform = Transform3D(de.basis.slerp(ate.basis, k), ate.origin + tr), 0.0, 1.0, 0.45)
	await t.finished
	await get_tree().create_timer(0.35).timeout


func _ao_terminar_susto() -> void:
	if segredos.assustando:
		segredos.acordar()
		return
	pos.set_shader_parameter("escuro", 1.0)
	Tela.ir("res://ui/resultado/resultado.tscn")


func _ao_vencer() -> void:
	_fim = true
	telefone.desligar(false)
	Som.silencio()
	hud.visible = false
	Estado.venceu_noite(turno.numero)
	Resultado.guardar(true, turno, "")
	Tela.ir("res://ui/resultado/resultado.tscn")
