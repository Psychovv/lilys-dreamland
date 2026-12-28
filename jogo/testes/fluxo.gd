extends Node
## Percorre o jogo como um jogador e confere cada passo. Roda tudo duas vezes: com
## clique de mouse (PC deitado) e com toque na tela (celular em pé e deitado).
##   godot --headless --fixed-fps 60 --scene res://testes/fluxo.tscn

var erros := 0
var toque := false


func _ready() -> void:
	await get_tree().process_frame
	get_tree().current_scene = null
	Estado.set("noite_atual", 1)
	for caso: Array in [[Vector2i(1280, 720), false], [Vector2i(2400, 1080), true], [Vector2i(1080, 2400), true]]:
		get_window().size = caso[0]
		toque = caso[1]
		await _quadros(3)
		print("--- ", "toque" if toque else "mouse", ", tela ", caso[0], " em pé: ", Tela.em_pe, " área ", Tela.area())
		await _percorrer()
	print("OK" if erros == 0 else "FALHOU: %d" % erros)
	get_tree().quit(1 if erros else 0)


func _percorrer() -> void:
	get_tree().change_scene_to_file("res://ui/menu/menu.tscn")
	await _quadros(5)
	var m := get_tree().current_scene
	await _tocar(m.lista.get_node("Opcoes"))
	_conferir(m.get_node("Ui/Opcoes").visible, "abre opções")
	var flashes := Estado.menos_flashes
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Flashes"))
	_conferir(Estado.menos_flashes != flashes, "muda opção de flashes")
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Flashes"))
	var v: Rect2 = m.get_node("Ui/Opcoes/Centro/Painel/Lista/Volume").get_global_rect()
	await _ponto(v.position + v.size * Vector2(0.3, 0.5))
	_conferir(absf(Estado.volume - 0.3) < 0.11, "muda o volume")
	await _ponto(v.position + v.size * Vector2(0.8, 0.5))
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Voltar"))
	_conferir(not m.get_node("Ui/Opcoes").visible, "fecha opções")
	await _tocar(m.lista.get_node("Manual"))
	await _esperar(1.6)
	var x := get_tree().current_scene
	_conferir(x.name == "Manual" and x.paginas() == [1], "abre o manual na capa")
	await _tocar(x.get_node("Barra/Depois"))
	_conferir(x.paginas() == ([2] if Tela.em_pe else [2, 3]), "vira a página")
	await _esperar(0.4)
	var larga: float = x.folhas[0].size.x
	await _tocar(x.folhas[0])
	_conferir(x.perto and x.folhas[0].size.x > larga * 1.3, "tocar aproxima a página")
	var alto: float = x.folhas[0].position.y
	if toque:
		await _arrastar(Vector2(0.5, 0.6), Vector2(0.5, 0.3))
		_conferir(x.perto and x.folhas[0].position.y < alto - 50.0, "arrastar move a página")
	await _ponto(Tela.area() * Vector2(0.5, 0.4))
	_conferir(not x.perto, "tocar de novo afasta")
	for i in 20:
		x.virar(1)
	_conferir(x.paginas()[-1] == x.TOTAL and x.get_node("Barra/Depois").disabled, "chega na última página")
	for c: Control in x.get_node("Barra").get_children():
		_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(c.get_global_rect()), "%s do manual dentro da tela" % c.name)
	await _tocar(x.get_node("Barra/Voltar"))
	await _esperar(1.6)
	m = get_tree().current_scene
	await _tocar(m.lista.get_node("Novo"))
	await _esperar(1.6)
	var n: Noite = get_tree().current_scene
	_conferir(n is Noite, "começa a noite")
	await _esperar(3.0)
	var h := n.hud
	_conferir(n.telefone.chamando and h.get_node("Raiz/Desligar").visible, "o telefone toca")
	n.telefone._ao_acabar() # atende sem esperar a campainha
	# o áudio anda em tempo real, mesmo com o teste acelerado: o turno espera parado
	n.turno.set_meta("pausado", true)
	var limite := Time.get_ticks_msec() + 5000
	while h.recado.text == "" and Time.get_ticks_msec() < limite:
		await _quadros(1)
	n.turno.remove_meta("pausado")
	_conferir(n.telefone.stream == n.telefone.ligacao.voz and h.recado.text.begins_with("Alô?"), "ela fala com legenda")
	h.legenda("aviso", 0.5)
	await _quadros(2)
	_conferir(h.recado.text == "aviso", "aviso do jogo passa na frente da legenda")
	await _esperar(1.0)
	_conferir(h.recado.text != "aviso" and h.recado.text != "", "a legenda da ligação volta")
	await _tocar(h.get_node("Raiz/Desligar"))
	_conferir(not n.telefone.chamando and not h.get_node("Raiz/Desligar").visible, "desliga o telefone")
	await _esperar(1.5)
	_conferir(h.recado.text == n.turno.config.recados[0], "recados depois da ligação")
	if toque:
		await _arrastar(Vector2(0.5, 0.35), Vector2(0.15, 0.35))
		_conferir(n._alvo_giro > 0.3, "arrastar vira a cabeça")
	await _tocar(h.get_node("Raiz/PortaE"))
	_conferir(n.turno.portas["E"], "um toque fecha a porta")
	await _tocar(h.get_node("Raiz/PortaE"))
	_conferir(not n.turno.portas["E"], "outro toque abre a porta")
	for b: String in ["PortaE", "PortaD", "Grade", "LuzE"]:
		await _tocar(h.get_node("Raiz/" + b))
	_conferir(n.turno.portas == {"E": true, "D": true, "V": true}, "fecha as três entradas")
	_conferir(n.turno.luz == "E", "acende a luz esquerda")
	_conferir(n.turno.uso() == 5, "uso de energia sobe")
	await _tocar(h.barra)
	_conferir(n.turno.monitor and n.turno.luz == "", "abre as câmeras e apaga a luz")
	if toque:
		await _arrastar(Vector2(0.7, 0.25), Vector2(0.3, 0.25))
		await _esperar(0.6)
		_conferir(n._vira[n.turno.sala] > 5.0, "arrastar vira a câmera")
	for id: StringName in Mapa.SALAS:
		await _ponto(h.mapa.get_global_rect().position + h.mapa._ret_botao(id).get_center())
		_conferir(n.turno.sala == id and n.salas[id].visible, "câmera " + id)
	for id: StringName in Mapa.SALAS: # tocar na sala, fora do botão, também serve
		var r: Rect2 = Mapa.SALAS[id][2]
		await _ponto(h.mapa.get_global_rect().position + (r.position + r.size * Vector2(0.35, 0.2)) * h.mapa.size)
		_conferir(n.turno.sala == id, "sala " + id)
	var coruja: IAEspreita = n.turno.get_node("Coruja")
	coruja.lado = "E"
	coruja.indice = 0
	coruja.arrasto = 1.0
	n._trocar_sala(&"cozinha")
	await _quadros(2)
	_conferir(n._falha >= 1.0, "a câmera cai enquanto a coruja se arrasta")
	coruja.arrasto = 0.0
	n._mostrar()
	await _esperar(0.6)
	_conferir(n._falha == 0.0 and n.bonecos["coruja"].visible, "a imagem volta com a coruja lá")
	coruja._voltar()
	var toca := func() -> bool: return Som._lacos.has("cantiga_coruja")
	var nivel := coruja.agressividade
	n._trocar_sala(&"oficina")
	coruja.agressividade = 0.0
	await _quadros(2)
	_conferir(not toca.call(), "sem cantiga na noite em que a coruja não acordou")
	coruja.agressividade = 1.0
	await _quadros(2)
	_conferir(toca.call(), "a cantiga toca na câmera da coruja")
	n._trocar_sala(&"palco")
	await _quadros(2)
	_conferir(not toca.call(), "a cantiga para nas outras câmeras")
	n._trocar_sala(&"oficina")
	await _quadros(2)
	coruja.lado = "E"
	coruja.indice = 0
	await _quadros(2)
	_conferir(not toca.call(), "a cantiga para quando a coruja sai")
	coruja._voltar()
	await _quadros(2)
	_conferir(toca.call(), "a cantiga volta com ela")
	coruja.agressividade = nivel
	await _tocar(h.barra)
	_conferir(not n.turno.monitor and not toca.call(), "fecha as câmeras")
	await _tocar(h.get_node("Raiz/Pausar"))
	_conferir(get_tree().paused, "pausa")
	await _tocar(h.get_node("Pausa/Centro/Painel/Lista/Continuar"))
	_conferir(not get_tree().paused, "continua")
	await _tecla(KEY_ESCAPE)
	_conferir(get_tree().paused and h.pausa.visible, "Esc pausa")
	await _tecla(KEY_ESCAPE)
	_conferir(not get_tree().paused and not h.pausa.visible, "Esc continua")
	for lado: String in ["E", "D", "V"]:
		n._porta(lado)
	# botões não podem se sobrepor nem sair da tela
	var vistos: Array[Control] = []
	for c: Control in [h.botoes.pE, h.botoes.lE, h.botoes.pD, h.botoes.lD, h.grade, h.barra, h.get_node("Raiz/Pausar"), h.get_node("Raiz/Desligar")]:
		_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(c.get_global_rect()), "%s dentro da tela" % c.name)
		for o in vistos:
			_conferir(not c.get_global_rect().intersects(o.get_global_rect()), "%s não cobre %s" % [c.name, o.name])
		vistos.append(c)
	n.turno.atacado.emit("kiki")
	_conferir(not n.telefone.playing or not n.telefone.chamando, "o ataque corta a ligação")
	await _tecla(KEY_ESCAPE)
	_conferir(not get_tree().paused, "Esc no susto não congela o jogo")
	await _esperar(4.0)
	var f := get_tree().current_scene
	_conferir(f is Resultado and not Resultado.venceu, "tela de derrota")
	await _tocar(f.get_node("Centro/Lista/Botoes/Principal"))
	await _esperar(5.0)
	n = get_tree().current_scene
	_conferir(n is Noite, "tenta de novo")
	n.turno.tempo = n.turno.segundos_por_hora * 6.0 - 0.1
	n.turno.hora = 5
	await _esperar(7.0)
	f = get_tree().current_scene
	_conferir(f is Resultado and Resultado.venceu and Estado.noite_atual == 2, "vence e libera a noite 2")
	await _tocar(f.get_node("Centro/Lista/Botoes/Principal"))
	await _esperar(5.0)
	n = get_tree().current_scene
	_conferir(n is Noite and n.turno.numero == 2, "vai para a noite 2")
	_conferir(n.telefone.chamando and n.telefone.ligacao == Elenco.ligacao(2), "a noite 2 tem a ligação dela")
	n.turno.energia = 0.01
	await _esperar(0.5)
	_conferir(not n.telefone.chamando, "sem energia a ligação cai")
	await _esperar(26.0)
	_conferir(get_tree().current_scene is Resultado and Resultado.no_escuro, "apagão termina em derrota")
	Estado.noite_atual = 1
	Estado.salvar()


func _conferir(ok: bool, nome: String) -> void:
	if not ok:
		erros += 1
		print("  ERRO: ", nome)
	elif not nome.contains("cobre") and not nome.contains("dentro"):
		print("  ok: ", nome)


func _quadros(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _tecla(k: Key) -> void:
	for aperta: bool in [true, false]:
		var t := InputEventKey.new()
		t.keycode = k
		t.physical_keycode = k
		t.pressed = aperta
		Input.parse_input_event(t)
		await _quadros(2)


func _tocar(c: Control) -> void:
	await _ponto(c.get_global_rect().get_center())


func _ponto(p: Vector2) -> void:
	var tela := get_tree().root.get_final_transform() * p
	for aperta: bool in [true, false]:
		if toque:
			var d := InputEventScreenTouch.new()
			d.pressed = aperta
			d.position = tela
			Input.parse_input_event(d)
			await _quadros(2)
			continue
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = aperta
		e.position = tela
		e.global_position = tela
		Input.parse_input_event(e)
		await _quadros(2)


## Arrasta o dedo entre dois pontos, em proporção da tela.
func _arrastar(de: Vector2, ate: Vector2) -> void:
	var f := get_tree().root.get_final_transform()
	var a := f * (de * Tela.area())
	var b := f * (ate * Tela.area())
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.position = a
	Input.parse_input_event(t)
	for i in 8:
		var d := InputEventScreenDrag.new()
		d.position = a.lerp(b, (i + 1) / 8.0)
		d.relative = (b - a) / 8.0
		Input.parse_input_event(d)
		await _quadros(1)
	var s := InputEventScreenTouch.new()
	s.position = b
	Input.parse_input_event(s)
	await _quadros(2)
