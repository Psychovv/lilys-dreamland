extends "res://testes/foto.gd"
## Grava as tomadas do trailer, uma por vez, sem a interface. Quem monta o vídeo é ferramentas/trailer.py.
##   godot --path jogo --fixed-fps 30 --write-movie t.avi --scene res://testes/trailer.tscn -- <tomada>
## Para sair em 1080p, crie jogo/override.cfg com [display] window/size/window_width_override=1920 e window_height_override=1080.
## Imprime "CORTE <primeiro quadro> <último quadro>": fora desse trecho é só preparação.

var n: Noite
var _de := 0


func _preparar() -> void:
	seed(5)
	Estado.menos_flashes = false
	Estado.volume = 1.0
	Som.aplicar_volume()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	n = await _noite()
	n.telefone.desligar(false)
	n.hud.visible = false
	n.turno.set_meta("pausado", true)
	n.susto.terminou.disconnect(n._ao_terminar_susto)
	n.set_process_input(false)
	n.set_process_unhandled_input(false)
	n._alvo_giro = 0.0
	n._oco = false
	n._raro = false
	get_tree().root.scaling_3d_scale = 1.0


func _acao() -> void:
	RenderingServer.render_loop_enabled = true
	await get_tree().process_frame
	await get_tree().process_frame
	_de = Engine.get_process_frames()


func _corta() -> void:
	print("CORTE %d %d" % [_de, Engine.get_process_frames()])


## Uma câmera com alguém nela: vira de um lado para o outro devagar.
func _camera(quem: Array, sala: StringName, de: float, ate: float, dura: float, durante := Callable()) -> void:
	await _preparar()
	_escalar(quem)
	n.turno.monitor = true
	n.turno.sala = sala
	n._mostrar()
	n._vira[sala] = de
	n._vira_alvo = de
	await esperar(0.4)
	n._chiado = 0.0
	await _acao()
	if durante.is_valid():
		durante.call()
	await _varrer(de, ate, dura)
	_corta()


func _varrer(de: float, ate: float, dura: float) -> void:
	var t := 0.0
	while t < dura:
		n._vira_alvo = lerpf(de, ate, t / dura)
		t += get_process_delta_time()
		await get_tree().process_frame


## Põe cada um num lugar: [["lola", 1], ["cao", 1]]. O número é a parada do caminho.
func _escalar(quem: Array) -> void:
	for q: Array in quem:
		for ia in n.turno.ias:
			if ia.id == q[0]:
				ia.indice = q[1]


func t_escritorio() -> void:
	await _preparar()
	n._giro = -0.5
	n._alvo_giro = -0.5
	n._mostrar()
	await esperar(0.5)
	n._chiado = 0.0
	await _acao()
	var t := 0.0
	while t < 6.8:
		n._alvo_giro = lerpf(-0.5, 0.75, smoothstep(0.0, 6.8, t))
		t += get_process_delta_time()
		await get_tree().process_frame
	_corta()


func t_palco() -> void:
	await _camera([["lily", 0], ["lola", 0]], &"palco", -9.0, 5.0, 3.0)


func t_palco_vazio() -> void:
	await _camera([["lily", 2], ["lola", 2]], &"palco", 5.0, 6.0, 1.7)


func t_jogos() -> void:
	await _camera([["cao", 0]], &"sala_jogos", -10.0, 0.0, 2.6)


func t_salao() -> void:
	await _camera([["lola", 1], ["cao", 1]], &"salao", 8.0, -4.0, 2.6)


func t_playground() -> void:
	await _camera([["kiki", 1]], &"playground", 6.0, -5.0, 2.6)


func t_deposito() -> void:
	await _camera([], &"estoque", 8.0, -4.0, 4.2)


func t_deposito2() -> void:
	await _preparar()
	n.turno.monitor = true
	n.turno.sala = &"estoque"
	n.sozinho = ["ed", &"estoque2"]
	n._mostrar()
	await esperar(0.4)
	n._chiado = 0.0
	await _acao()
	await esperar(0.7)
	n.bonecos["ed"].tremer(0.35)
	Som.tocar("tremor", 0.0, -4.0)
	await esperar(1.3)
	_corta()


func t_corredor() -> void:
	await _preparar()
	_escalar([["lola", 2]])
	n.turno.monitor = true
	n.turno.sala = &"corredor_e"
	n._mostrar()
	await esperar(0.4)
	n._chiado = 0.0
	await _acao()
	await esperar(0.7)
	n.bonecos["lola"].tremer(1.1)
	Som.tocar("tremor", 0.0, -2.0)
	await esperar(1.5)
	_corta()


func _coruja(lugar: StringName, dura: float) -> void:
	await _preparar()
	n.turno.monitor = true
	n.turno.sala = &"oficina"
	n.sozinho = ["coruja", lugar]
	n._mostrar()
	await esperar(0.4)
	n._chiado = 0.0
	await _acao()
	await esperar(dura)
	_corta()


func t_coruja2() -> void:
	await _coruja(&"oficina2", 2.0)


func t_coruja3() -> void:
	await _coruja(&"oficina3", 1.4)


func t_coruja4() -> void:
	await _coruja(&"oficina4", 1.8)


## A luz acende e a Lola está na porta. Fecha.
func t_porta() -> void:
	await _preparar()
	_escalar([["lola", 3]])
	n._giro = -0.6
	n._alvo_giro = -0.9
	n._mostrar()
	await esperar(0.6)
	await _acao()
	await esperar(0.8)
	n.turno.alternar_luz("E")
	n._atualizar_luz()
	Som.tocar("clique")
	await esperar(1.5)
	n.turno.alternar_porta("E")
	(n.salas[&"escritorio"] as Escritorio).fechar("E", true)
	Som.tocar("porta_fecha", -1)
	n._treme = 0.3
	await esperar(0.8)
	_corta()


func t_porta_kiki() -> void:
	await _preparar()
	_escalar([["kiki", 3]])
	n._giro = 0.9
	n._alvo_giro = 0.9
	n._mostrar()
	await esperar(0.6)
	await _acao()
	await esperar(0.35)
	n.turno.alternar_luz("D")
	n._atualizar_luz()
	Som.tocar("clique")
	await esperar(1.25)
	_corta()


func t_ed_corre() -> void:
	await _preparar()
	var ed: IACorredor = n.turno.get_node("Ed")
	ed.lado = "D"
	ed.corrida = 4.0
	n.turno.monitor = true
	n.turno.sala = &"corredor_d"
	n._corre = 0.0
	n._mostrar()
	n._corre = -0.2
	n._chiado = 0.0
	Som.tocar("corrida", 0, 2)
	await _acao()
	await esperar(2.3)
	_corta()


## A energia acaba, e a Lily pisca no escuro.
func t_apagao() -> void:
	await _preparar()
	n._mostrar()
	await esperar(0.4)
	await _acao()
	await esperar(0.6)
	n._ao_acabar_energia()
	n._apagao_fim = 99.0
	await esperar(0.9)
	n._apagao = 3.95
	await esperar(3.0)
	_corta()


func t_susto() -> void:
	await _preparar()
	n._mostrar()
	await esperar(0.4)
	n._fim = true
	for l: String in ["E", "D"]:
		(n.salas[&"escritorio"] as Escritorio).luz(l, false)
	(n.salas[&"escritorio"] as Escritorio).acender(0.1)
	Som.silencio()
	await _acao()
	for m: MeshInstance3D in n.bonecos["lily"].find_children("*", "MeshInstance3D", true, false):
		m.layers = 1
	n.pos.set_shader_parameter("vermelho", 0.22)
	n.susto.atacar(n.bonecos["lily"], Elenco.ficha("lily"), n.camera, true)
	await n.susto.terminou
	_corta()
