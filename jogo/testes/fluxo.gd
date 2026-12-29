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
	var guardado := [Estado.venceu_tudo, Estado.niveis.duplicate(), Estado.recorde]
	Estado.venceu_tudo = false
	for caso: Array in [[Vector2i(1280, 720), false], [Vector2i(2400, 1080), true], [Vector2i(1080, 2400), true]]:
		get_window().size = caso[0]
		toque = caso[1]
		await _quadros(3)
		print("--- ", "toque" if toque else "mouse", ", tela ", caso[0], " em pé: ", Tela.em_pe, " área ", Tela.area())
		await _percorrer()
		await _percorrer_liberado()
	Estado.venceu_tudo = guardado[0]
	Estado.niveis = guardado[1]
	Estado.recorde = guardado[2]
	Estado.salvar()
	print("OK" if erros == 0 else "FALHOU: %d" % erros)
	get_tree().quit(1 if erros else 0)


func _percorrer() -> void:
	get_tree().change_scene_to_file("res://ui/menu/menu.tscn")
	await _quadros(5)
	var m := get_tree().current_scene
	_conferir(not m.lista.get_node("Personalizada").visible and not m.lista.get_node("Extras").visible, "antes da noite 5, sem personalizada nem extras")
	await _tocar(m.lista.get_node("Opcoes"))
	_conferir(m.get_node("Ui/Opcoes").visible, "abre opções")
	var flashes := Estado.menos_flashes
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Flashes"))
	_conferir(Estado.menos_flashes != flashes, "muda opção de flashes")
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Flashes"))
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Barra"))
	_conferir(not Estado.barra_com_mouse, "desliga abrir com o mouse")
	Estado.salvar()
	Estado.barra_com_mouse = true
	Estado.carregar()
	_conferir(not Estado.barra_com_mouse, "e a escolha fica salva")
	await _tocar(m.get_node("Ui/Opcoes/Centro/Painel/Lista/Barra"))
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
	coruja._antes = 1
	coruja.indice = 2
	coruja.arrasto = 1.0
	n._trocar_sala(&"corredor_f")
	await _quadros(2)
	_conferir(n._falha >= 1.0, "a câmera cai enquanto a coruja se arrasta")
	coruja.arrasto = 0.0
	n._mostrar()
	await _esperar(0.6)
	_conferir(n._falha == 0.0 and n.bonecos["coruja"].visible, "a imagem volta com a coruja lá")
	coruja.agressividade = 1.0
	var energia := n.turno.energia
	coruja._tempo = 99.0
	n._trocar_sala(&"oficina")
	await _tocar(h.som)
	_conferir(coruja.indice == 1 and coruja.arrasto > 0.0 and n.turno.energia < energia, "o áudio na sala vizinha chama a coruja")
	_conferir(not h.som.ligado and n.turno.recarga > 0.0, "o áudio recarrega")
	coruja.arrasto = 0.0
	n.turno.recarga = 0.0
	n._trocar_sala(&"palco")
	await _tocar(h.som)
	_conferir(coruja.indice == 1, "longe dela, o áudio não faz nada")
	n.turno.recarga = 0.0
	coruja.agressividade = 0.0
	coruja.curiosidade = 0.0
	var toca := func() -> bool: return Som._lacos.has("cantiga_coruja")
	var nivel := 0.0
	n._trocar_sala(&"oficina")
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
	coruja.indice = 2
	await _quadros(2)
	_conferir(not toca.call(), "a cantiga para quando a coruja sai")
	coruja.indice = 1
	await _quadros(2)
	_conferir(toca.call(), "a cantiga volta com ela")
	coruja.agressividade = nivel
	await _tocar(h.barra)
	_conferir(not n.turno.monitor and not toca.call(), "fecha as câmeras")
	await _tocar(h.costas)
	await _esperar(0.6)
	_conferir(n.turno.costas and n._de_costas >= 1.0 and not h.botoes.pE.visible, "vira de costas e os botões das portas somem")
	var porta: bool = n.turno.portas["E"]
	await _tecla(KEY_Q)
	_conferir(n.turno.portas["E"] == porta, "de costas não mexe na porta")
	coruja.indice = 3
	coruja.arrasto = 0.0
	await _quadros(2)
	_conferir(n.bonecos["coruja"].visible, "a coruja aparece atrás do vidro")
	coruja.indice = 1
	n.turno._quedas.assign([0.0])
	await _quadros(3)
	_conferir(n.turno.queda and n.turno.contas.quedas == 1, "o disjuntor cai")
	await _tocar(h.costas)
	await _esperar(0.6)
	await _tocar(h.botoes.pE)
	_conferir(n.turno.portas["E"] == porta, "sem o disjuntor, a porta não responde")
	await _tocar(h.costas)
	await _esperar(0.6)
	await _tocar(h.chave)
	_conferir(not n.turno.queda, "religa o disjuntor")
	await _quadros(2)
	await _tocar(h.costas)
	await _esperar(0.6)
	_conferir(not n.turno.costas and h.botoes.pE.visible, "volta para a frente")
	await _segredos(n)
	if not toque:
		await _passar_o_mouse(n, h)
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
	for c: Control in [h.botoes.pE, h.botoes.lE, h.botoes.pD, h.botoes.lD, h.grade, h.costas, h.barra, h.get_node("Raiz/Pausar"), h.get_node("Raiz/Desligar")]:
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


## Os easter eggs, um por um, com o dedo ou o mouse de verdade.
func _segredos(n: Noite) -> void:
	var s := n.segredos
	n.sorteia = false # nada de sorte: só o que o teste pedir
	var e: Escritorio = n.salas[&"escritorio"]
	e.por_cartaz("p4", "p4")
	s._vazio.clear()
	for i in Segredos.CANSOU:
		await _no_mundo(n, e.ponto_do_cartaz("p4", Segredos.DONOS["p4"][1]))
	_conferir(s._apertos == Segredos.CANSOU, "aperta o nariz da Lily")
	_conferir((e.cartazes["p4"].get_shader_parameter("cor_tex") as Texture2D).resource_path.ends_with("p4_encara.png"), "de tanto apertar, o cartaz encara")
	var portas := n.turno.portas.duplicate()
	for nota: int in Segredos.CANTIGA:
		for b: Array in Segredos.BRINQUEDOS:
			if b[1] == nota:
				await _no_mundo(n, e.to_global(b[0]))
	_conferir(s._vem, "os brinquedos na ordem certa tocam a cantiga")
	_conferir(n.turno.portas == portas and n.turno.luz == "", "os cliques não mexem nos botões")
	n._monitor()
	n._monitor()
	await _quadros(2)
	_conferir(s.dourada.visible and not s._vem, "a dourada aparece quando as câmeras fecham")
	n._monitor()
	_conferir(not s.dourada.visible, "e some quando abrem de novo")
	n._monitor()
	_conferir(not s.dourada.visible, "ela não volta sozinha")
	s.aparecer()
	await _esperar(Segredos.TEMPO_DOURADA + 0.3)
	_conferir(s.assustando and not n.hud.visible, "olhar demais dá o susto dela")
	var tempo := n.turno.tempo
	await _esperar(2.6)
	_conferir(not s.assustando and n.hud.visible and n.turno.ativo and not n.turno.has_meta("pausado"), "a noite continua depois do susto dela")
	_conferir(n.turno.tempo - tempo < 1.5, "o turno espera o susto")
	for i in Segredos.PASSOS.size() + 2:
		s.andar_pelucia()
	_conferir(s.passo == Segredos.PASSOS.size() - 1 and s.pelucia.get_parent() == n.salas[&"salao"], "a pelúcia chega na câmera do salão")
	s._por_na_mesa()
	_conferir(s.pelucia.get_parent() == e, "e depois aparece na mesa")
	for c: Array in [[&"corredor_e", "p3"], [&"corredor_d", "p2"]]:
		var sala: Sala = n.salas[c[0]]
		var casa: Vector3 = sala.soltar_cartaz(c[1]).get_meta("parede")
		for j: String in ["torto", "chao", "encostado", "porta", "sumiu", "outro"]:
			s.por_no_corredor(sala, c[1], j)
			var f := sala.soltar_cartaz(c[1])
			_conferir(not f.visible or f.position != casa or sala.cartaz(c[1]) != c[1], "cartaz %s no %s" % [j, c[0]])
		s.por_no_corredor(sala, c[1], "")
		_conferir(sala.soltar_cartaz(c[1]).position == casa and sala.cartaz(c[1]) == c[1], "o cartaz volta para a parede do %s" % c[0])
	var lola: IA = n.turno.ias.filter(func(i: IA) -> bool: return i.id == "lola")[0]
	var onde: int = lola.indice
	lola.indice = 1
	for i in 60:
		s._esvaziar(n.salas[&"corredor_e"])
	_conferir(s._vazio[n.salas[&"corredor_e"].name + "p3"], "a Lola some do cartaz quando está andando")
	lola.indice = 0
	s._esvaziar(n.salas[&"corredor_e"])
	_conferir(not s._vazio[n.salas[&"corredor_e"].name + "p3"], "e volta para ele quando volta para o palco")
	lola.indice = onde
	n.sorteia = true


## Vira a cabeça até este ponto aparecer e clica nele.
func _no_mundo(n: Noite, onde: Vector3) -> void:
	for g: float in [n._alvo_giro, 0.0, -0.5, 0.5, -1.0, 1.0]:
		n._alvo_giro = g
		await _esperar(0.02 if g == n._giro else 0.9)
		var p := n.camera.unproject_position(onde)
		if Rect2(Vector2.ZERO, Tela.area()).grow(-40).has_point(p):
			await _ponto(p)
			return


## O que só existe para quem passou da noite 5.
func _percorrer_liberado() -> void:
	Tela.trocando = false
	Estado.recorde = -1
	Estado.venceu_noite(Estado.TOTAL_NOITES)
	get_tree().change_scene_to_file("res://ui/menu/menu.tscn")
	await _quadros(5)
	var m := get_tree().current_scene
	for b: Control in m.lista.get_children():
		_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(b.get_global_rect()) and b.get_global_rect().end.y <= m.get_node("Ui/Raiz/Rodape").position.y, "%s dentro da tela" % b.name)
	await _tocar(m.lista.get_node("Extras"))
	await _esperar(1.6)
	var x := get_tree().current_scene
	_conferir(x.name == "Extras" and x.boneco.id == "lily", "abre os extras")
	_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(x.painel.get_global_rect()), "painel dos extras dentro da tela")
	await _tocar(x.lista.get_node("Ver/Pose"))
	_conferir(x.pose == 1, "muda a pose")
	await _tocar(x.lista.get_node("Ver/Ouvir"))
	_conferir(is_instance_valid(x._som), "toca o som dela")
	for nome: String in ["Susto", "Susto2"]:
		await _tocar(x.lista.get_node("Sustos/" + nome))
		await _esperar(0.6)
		_conferir(x._assustando and x.susto._id == ("lily" if nome == "Susto" else "lily2"), "vê o " + nome)
		await _tecla(KEY_ESCAPE)
		await _esperar(1.5)
		_conferir(get_tree().current_scene == x and not x._assustando and x.boneco.visible, "ela volta depois do " + nome)
	for i in 6:
		await _tocar(x.lista.get_node("Troca/Depois"))
	_conferir(x.boneco.id == "lily", "passa por todos")
	await _tocar(x.lista.get_node("Troca/Antes"))
	var nome: String = x.lista.get_node("Nome").text
	await _esperar(3.0)
	_conferir(x.boneco.id == "coruja" and not nome.contains("oruja") and x.lista.get_node("Nome").text != nome, "o nome da coruja é ilegível e fica trocando")
	await _tocar(x.lista.get_node("Voltar"))
	await _esperar(1.6)
	m = get_tree().current_scene
	await _tocar(m.lista.get_node("Personalizada"))
	await _esperar(1.6)
	var p := get_tree().current_scene
	_conferir(p.name == "Personalizada", "abre a noite personalizada")
	_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(p.get_node("Margem/Lista").get_global_rect()), "tudo da personalizada dentro da tela")
	await _tocar(p.prontos.get_node("Zerar"))
	_conferir(Estado.soma_niveis() == 0, "zera os níveis")
	var antes: bool = Estado.desafios.fiacao
	await _tocar(p.desafios.get_node("fiacao"))
	_conferir(Estado.desafios.fiacao != antes, "liga um desafio")
	await _tocar(p.desafios.get_node("fiacao"))
	await _tocar(p.cartoes[0].menos)
	_conferir(p.cartoes[0].nivel == 0, "não passa de 0 para baixo")
	await _tocar(p.cartoes[1].mais)
	_conferir(Estado.niveis["lola"] == 1, "o + sobe um nível")
	p.cartoes[1].mais.button_down.emit()
	await _esperar(3.0)
	p.cartoes[1].mais.button_up.emit()
	_conferir(Estado.niveis["lola"] == 20, "segurar o + vai até 20 e para")
	await _tocar(p.botoes.get_node("Comecar"))
	await _esperar(5.0)
	var n: Noite = get_tree().current_scene
	_conferir(n is Noite and n.turno.numero == Estado.PERSONALIZADA, "começa a noite personalizada")
	_conferir(n.turno.config.lola == 20.0 and n.turno.config.kiki == NoiteConfig.FORA, "a noite usa os níveis escolhidos")
	_conferir(not n.telefone.chamando and not n.hud.get_node("Raiz/Desligar").visible, "sem ligação")
	n.turno.atacado.emit("lola")
	await _esperar(4.0)
	var f := get_tree().current_scene
	_conferir(f is Resultado and f.get_node("Centro/Lista/Botoes/Niveis").visible, "a derrota oferece mudar os níveis")
	await _tocar(f.get_node("Centro/Lista/Botoes/Principal"))
	await _esperar(5.0)
	n = get_tree().current_scene
	_conferir(n is Noite and n.turno.numero == Estado.PERSONALIZADA, "tenta a personalizada de novo")
	n.turno.tempo = n.turno.segundos_por_hora * 6.0 - 0.1
	n.turno.hora = 5
	await _esperar_carta()
	f = get_tree().current_scene
	_conferir(f.has_node("Carta"), "vencer a personalizada mostra o desligamento")
	await _tecla(KEY_ESCAPE)
	await _esperar(2.0)
	_conferir(not f.has_node("Carta"), "Esc pula a carta")
	_conferir(f is Resultado and Resultado.venceu and Estado.recorde == 20 and Estado.noite_atual == 1, "vence, guarda o recorde e não mexe na noite atual")
	for b: Control in f.botoes.get_children():
		_conferir(Rect2(Vector2.ZERO, Tela.area()).encloses(b.get_global_rect()), "%s do fim dentro da tela" % b.name)
	Estado.recorde = -1
	Estado.niveis["lola"] = 3
	Estado.carregar()
	_conferir(Estado.recorde == 20 and Estado.niveis["lola"] == 20 and Estado.venceu_tudo, "níveis e recorde ficam salvos")
	await _tocar(f.get_node("Centro/Lista/Botoes/Niveis"))
	await _esperar(1.6)
	_conferir(get_tree().current_scene.name == "Personalizada", "volta para os níveis")
	Resultado.venceu = true
	Resultado.noite = Estado.TOTAL_NOITES
	get_tree().change_scene_to_file("res://ui/resultado/resultado.tscn")
	await _esperar_carta()
	f = get_tree().current_scene
	_conferir(f.has_node("Carta"), "a noite 5 mostra o envelope")
	await _esperar(8.0)
	_conferir(not f.has_node("Carta") and f.botoes.modulate.a > 0.9, "a carta sai sozinha e aparecem os botões")
	Estado.venceu_tudo = false


func _esperar_carta() -> void:
	for i in 60:
		await _esperar(0.25)
		if get_tree().current_scene is Resultado and get_tree().current_scene.has_node("Carta"):
			break
	await _esperar(1.0)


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


## Move o mouse até um ponto, sem clicar.
func _mouse(p: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = get_tree().root.get_final_transform() * p
	e.global_position = e.position
	Input.parse_input_event(e)
	await _quadros(2)


func _passar_o_mouse(n: Noite, h: Hud) -> void:
	var acima := Tela.area() * Vector2(0.5, 0.4)
	var na := func(b: Control) -> Vector2: return b.get_global_rect().get_center()
	var sob := func(b: Control) -> Vector2: return Vector2(b.get_global_rect().get_center().x, (b.get_global_rect().end.y + Tela.area().y) / 2)
	await _mouse(acima)
	await _mouse(na.call(h.barra))
	await _mouse(sob.call(h.barra))
	_conferir(not n.turno.monitor, "descer o mouse pela barra não abre as câmeras")
	await _mouse(na.call(h.barra))
	_conferir(n.turno.monitor, "subir o mouse pela barra abre as câmeras")
	await _tocar(h.barra)
	_conferir(n.turno.monitor, "o clique logo depois não fecha")
	await _mouse(na.call(h.barra) + Vector2(9, 0))
	await _mouse(acima)
	await _mouse(na.call(h.barra))
	_conferir(n.turno.monitor, "mexer dentro da barra ou descer até ela não fecha")
	await _mouse(sob.call(h.barra))
	await _mouse(acima)
	_conferir(not n.turno.monitor, "subir de novo fecha, mesmo pulando a barra de tão rápido")
	await _mouse(sob.call(h.costas))
	_conferir(not n.turno.costas, "descer pela outra barra não vira")
	await _mouse(na.call(h.costas))
	_conferir(n.turno.costas, "subir por ela vira de costas")
	await _mouse(sob.call(h.costas))
	await _mouse(na.call(h.costas))
	_conferir(not n.turno.costas, "e subir de novo volta")
	Estado.barra_com_mouse = false
	await _mouse(sob.call(h.barra))
	await _mouse(na.call(h.barra))
	_conferir(not n.turno.monitor, "com a opção desligada, o mouse não abre")
	OS.delay_msec(BarraMonitor.ESPERA_CLIQUE + 50) # essa espera é no relógio de verdade
	await _tocar(h.barra)
	_conferir(n.turno.monitor, "mas o clique abre")
	await _tocar(h.barra)
	_conferir(not n.turno.monitor, "e fecha")
	Estado.barra_com_mouse = true
	# as câmeras abrem pelo teclado com o mouse onde a barra de virar vai reaparecer
	await _mouse(acima)
	await _tecla(KEY_SPACE)
	await _mouse(na.call(h.costas))
	await _tecla(KEY_SPACE)
	await _mouse(na.call(h.costas) + Vector2(5, 0))
	_conferir(not n.turno.costas and not n.turno.monitor, "a barra que aparece debaixo do mouse não dispara")
	await _mouse(acima)
	await _esperar(0.6)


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
