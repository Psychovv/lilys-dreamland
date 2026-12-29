extends Node
## Abre uma cena, roda um roteiro e salva capturas. Uso (veja LEIAME):
##   godot --fixed-fps 60 --scene res://testes/foto.tscn -- <roteiro> <pasta> [nomes]
## Entre as fotos o desenho fica desligado: sem placa de vídeo isso economiza minutos.

var pasta := "/tmp"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	pasta = a[1] if a.size() > 1 else "/tmp"
	await get_tree().process_frame
	# sai de baixo da cena atual para não ser apagado na troca
	get_tree().current_scene = null
	await get_tree().process_frame
	RenderingServer.render_loop_enabled = false
	await call(a[0])
	get_tree().quit()


func esperar(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(nome: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [pasta, nome], 0.9)
	RenderingServer.render_loop_enabled = false
	print("foto ", nome)


func abrir(cena: String) -> Node:
	get_tree().change_scene_to_file(cena)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	return get_tree().current_scene


func menu() -> void:
	seed(4)
	var m := await abrir("res://ui/menu/menu.tscn")
	m._relogio = 99.0
	await esperar(1.0)
	await foto("menu1")
	for id: String in ["lola", "ed", "kiki", "cao", "coruja"]:
		m._dispor(id)
		m._relogio = 99.0
		await esperar(1.0)
		await foto("menu_" + id)
	m._dispor("lily")
	m._relogio = 0.0
	seed(9)
	m._opcoes()
	await esperar(0.3)
	await foto("opcoes")


## Os retratos da noite personalizada. Rode de novo se mudar a forma de alguém:
##   -- retratos <pasta do projeto>/ui/personalizada/retratos lily,ed
func retratos() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(360, 440)
	var m := await _estudio()
	var c: Camera3D = m.get_node("Camera")
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		var b := await _modelo(m, id)
		b.alvo_olhar = c
		b.rotation_degrees.y = 16.0
		b.posar({"cabeca": Vector3(6, -8, 4), "bracoE": Vector3(-6, 8, 0), "bracoD": Vector3(-6, -8, 0)}, true)
		c.fov = 27
		c.position = Vector3(b.rosto().x, b.rosto().y - 0.02, b.rosto().z + 1.75 * b.porte)
		await esperar(0.5)
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_webp("%s/%s.webp" % [pasta, id], true, 0.85)
		RenderingServer.render_loop_enabled = false
		print("retrato ", id)


func _virar_tela() -> void:
	if OS.get_cmdline_user_args().has("em_pe"):
		get_window().size = Vector2i(1080, 2400)


## A tela da noite personalizada, a noite e o fim dela. Aceita "em_pe" no fim. O progresso volta ao que era.
func personalizada() -> void:
	_virar_tela()
	var guardado := [Estado.venceu_tudo, Estado.niveis.duplicate(), Estado.recorde]
	Estado.venceu_tudo = true
	Estado.niveis = NoiteConfig.NOITE_5.duplicate()
	Estado.recorde = 58
	var m := await abrir("res://ui/menu/menu.tscn")
	m._relogio = 99.0
	await esperar(1.0)
	await foto("menu_liberado")
	var p := await abrir("res://ui/personalizada/personalizada.tscn")
	p.cartoes[1].por(0)
	p.cartoes[2].por(20)
	await esperar(0.3)
	await foto("personalizada")
	Estado.noite_escolhida = Estado.PERSONALIZADA
	var n := await abrir("res://noite/noite.tscn")
	await esperar(1.0)
	await foto("personalizada_abertura")
	await esperar(3.0)
	await foto("personalizada_noite")
	Resultado.guardar(false, n.turno, "coruja")
	await abrir("res://ui/resultado/resultado.tscn")
	await esperar(2.0)
	await foto("personalizada_derrota")
	Resultado.venceu = true
	await abrir("res://ui/resultado/resultado.tscn")
	await esperar(6.0)
	await foto("personalizada_desligamento")
	var r := get_tree().current_scene
	r._fechar_carta()
	await esperar(2.0)
	await foto("personalizada_vitoria")
	Resultado.noite = Estado.TOTAL_NOITES
	r = await abrir("res://ui/resultado/resultado.tscn")
	await esperar(6.0)
	await foto("noite5_carta")
	r._fechar_carta()
	await esperar(2.0)
	await foto("noite5_vitoria")
	Estado.venceu_tudo = guardado[0]
	Estado.niveis = guardado[1]
	Estado.recorde = guardado[2]
	Estado.salvar()


## Os extras: cada um, as poses, o zoom e o susto. Aceita nomes e "em_pe": -- extras /tmp lily,ed em_pe
func extras() -> void:
	_virar_tela()
	var x := await abrir("res://ui/extras/extras.tscn")
	var a := OS.get_cmdline_user_args()
	for id: String in (a[2].split(",") if a.size() > 2 and a[2] != "em_pe" else PackedStringArray(Elenco.ORDEM)):
		while x.boneco.id != id:
			x._mudar(1)
		x._giro = 0.4
		await esperar(0.2)
		await foto("extras_" + id)
		for i in 3:
			x._mudar_pose()
			x._giro = 0.4
			await esperar(1.2)
			x._giro = 0.4
			await foto("extras_%s_%s" % [id, i + 1])
		x._aproximar(0.1)
		await foto("extras_%s_perto" % id)
		x._susto(false)
		await esperar(0.35 + 0.65)
		await foto("extras_%s_susto" % id)
		while x._assustando:
			await get_tree().process_frame


## O manual de longe e de perto. Aceita "em_pe" no fim.
func manual() -> void:
	if OS.get_cmdline_user_args().has("em_pe"):
		get_window().size = Vector2i(1080, 2400)
	var m := await abrir("res://ui/manual/manual.tscn")
	for i in 11:
		await esperar(0.4)
		await foto("manual%d" % i)
		if i in [0, 6]:
			m.aproximar(m.paginas().size() - 1)
			await foto("manual%d_perto" % i)
			m.aproximar()
		m.virar(1)


## A ligação: tocando, falando, com o monitor aberto e depois de desligar. Aceita "em_pe" no fim.
func ligacao() -> void:
	if OS.get_cmdline_user_args().has("em_pe"):
		get_window().size = Vector2i(1080, 2400)
	var n := await _noite()
	await foto("ligacao_toca")
	n.telefone._ao_acabar()
	await esperar(0.2)
	n.telefone.seek(20.0)
	await esperar(0.5)
	await foto("ligacao_fala")
	n._monitor()
	await esperar(0.5)
	await foto("ligacao_monitor")
	n._monitor()
	n.telefone.desligar()
	await esperar(2.5)
	await foto("ligacao_recado")


## Revisão dos modelos: corpo inteiro, costas e rosto, com luz de estúdio e sem o acabamento da tela.
## Aceita nomes no fim: -- modelos /tmp lily,ed
func modelos() -> void:
	var a := OS.get_cmdline_user_args()
	var m := await _estudio()
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		var b := await _modelo(m, id)
		var alto := b.rosto().y
		for v: Array in [["corpo", 24.0], ["costas", 205.0]]:
			b.rotation_degrees.y = v[1]
			m.get_node("Camera").fov = 30
			m.get_node("Camera").position = Vector3(0, alto * 0.60, 5.2 * maxf(1.0, alto / 1.85))
			await foto("%s_%s" % [id, v[0]])
		for v: Array in [["rosto", 0.0], ["perfil", 42.0]]:
			b.rotation_degrees.y = v[1]
			m.get_node("Camera").fov = 26
			m.get_node("Camera").position = Vector3(0, alto + 0.02, 1.75 * b.porte)
			await foto("%s_%s" % [id, v[0]])


## O rosto de cada um: parado, olhando para os lados, piscando e com as peças nos extremos, de frente e de lado.
## Com nomes no fim, sai também cada expressão deles: -- caras /tmp lily
func caras() -> void:
	var a := OS.get_cmdline_user_args()
	var m := await _estudio()
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		var b := await _modelo(m, id)
		b.alvo_olhar = m.get_node("Camera")
		b.set_process(false)
		m.get_node("Camera").fov = 26
		m.get_node("Camera").position = Vector3(0, b.rosto().y + 0.02, 1.75 * b.porte)
		var provas := {
			"parado": {}, "piscada": {},
			"bravo_max": {"sobr": Vector3(-12, 22, 3), "palp": Vector3(10, 16, 0), "palp2": Vector3(-14, 0, 0), "orelha": Vector3(-28, -16, 0)},
			"triste_max": {"sobr": Vector3(12, -18, 0), "palp": Vector3(22, -10, 0), "orelha": Vector3(8, 10, 0)},
			"boca_max": {"sorriso": 1.0, "boca": Vector3(-6, 0, 0)},
		}
		if a.size() > 2:
			for c: StringName in (Expressoes.CARAS[id] as Dictionary):
				provas[String(c)] = Expressoes.CARAS[id][c]
		for c: String in provas:
			b._cara = Expressoes.cara(id, &"neutro")
			b._cara.merge(provas[c], true)
			b._pisca = -0.08 if c == "piscada" else 1.0
			b._mostrar_cara()
			for g: float in [0.0, 38.0]:
				b.rotation_degrees.y = g
				b._aplicar(Vector3.ZERO)
				await foto("%s_%s_%d" % [id, c, g])


func _estudio() -> Node:
	var m := await abrir("res://testes/estudio.tscn")
	for l: Array in [[Vector3(-1.8, 2.7, 2.6), Color(1, 0.94, 0.86), 3.2], [Vector3(2.4, 1.6, 2.0), Color(0.62, 0.7, 1), 1.3], [Vector3(1.6, 2.6, -2.4), Color(1, 0.72, 0.55), 3.0]]:
		var o := OmniLight3D.new()
		o.position = l[0]
		o.light_color = l[1]
		o.light_energy = l[2]
		o.omni_range = 9.0
		o.shadow_enabled = true
		m.add_child(o)
	return m


func _modelo(m: Node, id: String) -> Animatronico:
	if m.has_node("Boneco"):
		m.get_node("Boneco").free()
	var b: Animatronico = Elenco.ficha(id).cena.instantiate()
	b.name = "Boneco"
	m.add_child(b)
	b.tiques = 0.0
	b.posar({}, true)
	await get_tree().process_frame
	return b


func _noite() -> Noite:
	Estado.noite_escolhida = 1
	var n: Noite = await abrir("res://noite/noite.tscn")
	n.sorteia = false
	if OS.get_cmdline_user_args().has("3d"):
		n.sem_fotos = true
	await esperar(3.5)
	for ia in n.turno.ias:
		if ia is IARota:
			ia.tempo = 9999.0
		else:
			ia.agressividade = 0.0
	return n


func _por(n: Noite, id: String, i: int) -> void:
	for ia in n.turno.ias:
		if ia.id == id:
			ia.indice = i
	n._mostrar()


func noite() -> void:
	var n := await _noite()
	await foto("escritorio")
	_por(n, "lola", 3)
	_por(n, "lily", 4)
	n._ao_mover("lily", &"duto2", &"grade")
	n._alvo_giro = -0.9
	n._luz("E")
	await esperar(1.0)
	await foto("porta_e")
	_por(n, "kiki", 3)
	n._porta("E")
	n._luz("D")
	n._alvo_giro = 0.9
	await esperar(1.0)
	await foto("porta_d")
	n._porta("V")
	_por(n, "kiki", 1)
	_por(n, "cao", 3)
	n._porta("E")
	n._luz("E")
	n._alvo_giro = -0.9
	_por(n, "lola", 0)
	await esperar(0.5)
	await foto("porta_e2")
	await cameras(n)


## As dez câmeras, com cada um em casa e depois no meio do caminho.
func cameras(n: Noite = null) -> void:
	if n == null:
		n = await _noite()
	for id: String in ["lola", "kiki", "lily", "cao"]:
		_por(n, id, 0)
	if not n.turno.monitor:
		n._monitor()
	var ed: IACorredor = n.turno.get_node("Ed")
	var coruja_ia: IAEspreita = n.turno.get_node("Coruja")
	for etapa in 3:
		for id: String in ["lola", "kiki", "lily", "cao"]:
			_por(n, id, etapa)
		if etapa == 2:
			_por(n, "lily", 3)
		for s: StringName in [[&"palco", &"salao", &"playground", &"sala_jogos", &"estoque", &"oficina", &"cozinha"], [&"salao", &"playground", &"estoque", &"oficina"], [&"corredor_e", &"corredor_d", &"duto"]][etapa]:
			n._trocar_sala(s)
			if etapa == 1: # a câmera acalma os dois
				ed.raiva = 99.0
				ed.perto = true
				coruja_ia.curiosidade = 90.0
			n._mostrar()
			await esperar(1.2)
			await foto("cam%d_%s" % [etapa, s])
	n.turno.get_node("Lola").desviado = true
	n._trocar_sala(&"cozinha")
	n._mostrar()
	await esperar(1.2)
	await foto("cam3_cozinha")
	_por(n, "kiki", 0)
	ed.corrida = 4.0
	n._trocar_sala(&"corredor_d")
	await esperar(1.5)
	await foto("cam3_ed_corre")


## Só a coruja: câmera, vidro de trás, susto e menu.
func coruja() -> void:
	var n := await _noite()
	var ia: IAEspreita = n.turno.get_node("Coruja")
	n._monitor()
	n._trocar_sala(&"oficina")
	await esperar(1.2)
	await foto("cam_oficina")
	for i in [2, 3, 4]:
		ia.curiosidade = [0, 0, 40.0, 66.0, 92.0][i]
		n._mostrar()
		await esperar(0.6)
		await foto("cam_oficina%d" % i)
	for i in [0, 2]: # a câmera cai enquanto ela se arrasta e volta com ela lá
		ia._antes = 1
		ia.indice = i
		n._trocar_sala(IAEspreita.ROTA[i])
		for sem: float in [1.0, 0.0]:
			ia.arrasto = sem
			n._mostrar()
			await esperar(0.08 if sem else 1.2)
			if sem:
				await foto("cam_%s_caindo" % n.turno.sala)
				while not n.hud.get_node("Raiz/SemSinal").visible: # o aviso pisca
					await get_tree().process_frame
			await foto("cam_%s_%s" % [n.turno.sala, "sem_sinal" if sem else "volta"])
	n._monitor()
	n._virar_costas()
	ia.indice = 1
	await esperar(0.8)
	await foto("costas_vazio")
	ia.indice = 3
	for i in 3:
		(n.salas[&"escritorio"] as Escritorio).trincar(i)
		await esperar(0.8)
		await foto("costas_coruja_%d" % i)
	n.turno.atacado.emit("coruja")
	await esperar(0.80 + 0.22 + 0.06)
	for i in 4:
		await foto("susto_coruja_%d" % i)
		await esperar([0.12, 0.2, 0.25, 0.1][i])
	var m := await abrir("res://ui/menu/menu.tscn")
	m._relogio = 99.0
	await esperar(1.0)
	await foto("menu_com_coruja")
	m._dispor("coruja")
	await esperar(1.0)
	await foto("menu_coruja")


## Cada parada do caminho de quem anda pelo mapa, logo que aparece e depois de alguns segundos (a cara muda).
func rota() -> void:
	var a := OS.get_cmdline_user_args()
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(["lily", "lola", "kiki", "cao"])):
		var n := await _noite()
		n.hud.visible = false
		var ia: IARota
		for o in n.turno.ias:
			if o.id == id:
				ia = o
		for i in ia.caminho.size():
			_por(n, id, i)
			var s := Lugares.sala(ia.caminho[i])
			if n.turno.monitor != (s != &"escritorio"):
				n._monitor()
			if n.turno.monitor:
				n._trocar_sala(s)
			else:
				n._alvo_giro = {&"porta_e": -0.9, &"porta_d": 0.9}.get(ia.caminho[i], 0.0)
				if ia.caminho[i] in [&"porta_e", &"porta_d"]:
					n._luz("E" if ia.caminho[i] == &"porta_e" else "D")
			await esperar(1.0)
			await foto("%s_%s_1" % [id, ia.caminho[i]])
			await esperar(7.0)
			await foto("%s_%s_2" % [id, ia.caminho[i]])


## Cada câmera virada até o fim para a esquerda e para a direita. Aceita nomes de salas.
func virar() -> void:
	var a := OS.get_cmdline_user_args()
	var n := await _noite()
	n.hud.visible = false
	n._monitor()
	for s: StringName in Mapa.SALAS:
		if a.size() > 2 and String(s) not in a[2].split(","):
			continue
		n._trocar_sala(s)
		for l: float in [-90.0, 90.0]:
			n._vira_alvo = l
			await esperar(1.5)
			n._chiado = 0.0
			await foto("%s_%s" % [s, "E" if l < 0 else "D"])


## Uma foto de cada um em cada lugar do mapa, sozinho e sem a interface. Aceita nomes e lugares: -- lugares /tmp lola,ed porta_e
func lugares() -> void:
	var a := OS.get_cmdline_user_args()
	var n := await _noite()
	n.hud.visible = false
	n.turno.set_meta("pausado", true)
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		for l: StringName in Lugares.LUGARES[id]:
			if a.size() > 3 and String(l) not in a[3].split(","):
				continue
			var s := Lugares.sala(l)
			n.turno.monitor = s != &"escritorio"
			n.turno.sala = s
			n.turno.luz = {&"porta_e": "E", &"porta_d": "D"}.get(Lugares.base(l), "")
			n._alvo_giro = {&"porta_e": -0.9, &"porta_d": 0.9}.get(Lugares.base(l), 0.0)
			n._atualizar_luz()
			n.sozinho = [id, l]
			n._mostrar()
			await esperar(0.9)
			n._chiado = 0.0
			await foto("%s-%s" % [id, l])


func susto() -> void:
	var a := OS.get_cmdline_user_args()
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		var n := await _noite()
		n.turno.atacado.emit(id)
		await esperar(0.22 + 0.20)
		await foto("susto_%s_1" % id)
		await esperar(0.35)
		await foto("susto_%s_2" % id)
		Tela.trocando = false


func apagao() -> void:
	var n := await _noite()
	Estado.menos_flashes = true
	n.turno.energia = 0.01
	await esperar(7.0)
	await foto("apagao")
	Resultado.guardar(false, n.turno, "kiki")
	await abrir("res://ui/resultado/resultado.tscn")
	await esperar(1.5)
	await foto("fim")
	Resultado.guardar(true, n.turno if is_instance_valid(n) else Turno.new(), "")
	await abrir("res://ui/resultado/resultado.tscn")
	await esperar(5.0)
	await foto("vitoria")



## Onde fica cada peça de cada boneco, para o Blender montar a mesma cena (ferramentas/fotos.py). Dá para rodar com --headless:
##   -- poses <pasta> lily,lola palco,salao      (nomes e lugares são opcionais)
func poses() -> void:
	var a := OS.get_cmdline_user_args()
	var n := await _noite()
	n.turno.set_meta("pausado", true)
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(Elenco.ORDEM)):
		for l: StringName in Lugares.LUGARES[id]:
			var sala := Lugares.sala(l)
			if a.size() > 3 and String(l) not in a[3].split(",") or sala == &"escritorio":
				continue
			n.turno.monitor = true
			n.turno.sala = sala
			n.sozinho = [id, l]
			var b: Animatronico = n.bonecos[id]
			b.set_process(false) # sem piscada nem tique no meio da foto
			b.tiques = 0.0
			b._pisca = 1.0
			n._mostrar()
			b._salto = Vector3.ZERO
			b._aplicar(Vector3.ZERO)
			var volta: Transform3D = (n.salas[sala] as Sala).global_transform.affine_inverse()
			var pecas := {}
			for m: MeshInstance3D in b.get_node("Modelo").find_children("*", "MeshInstance3D", true, false):
				var t := volta * m.global_transform
				var formas := {}
				for i in m.get_blend_shape_count():
					formas[(m.mesh as ArrayMesh).get_blend_shape_name(i)] = m.get_blend_shape_value(i)
				pecas[m.name] = {"x": _v(t.basis.x), "y": _v(t.basis.y), "z": _v(t.basis.z), "o": _v(t.origin), "formas": formas}
			var f := FileAccess.open("%s/%s-%s.json" % [pasta, id, l], FileAccess.WRITE)
			f.store_string(JSON.stringify({"id": id, "lugar": l, "sala": sala, "pecas": pecas, "iris": [b.cor_iris.r, b.cor_iris.g, b.cor_iris.b],
				"tamanho_iris": b.tamanho_iris, "olho_morto": b.olho_morto, "olho_velho": b.olho_velho, "rosto": _v(volta * b.rosto())}))
			f.close()
			print("pose %s-%s" % [id, l])



## Os olhos ocos, que nas câmeras aparecem de vez em quando.
func ocos() -> void:
	var n := await _noite()
	n.hud.visible = false
	n.turno.set_meta("pausado", true)
	n._oco = true
	for v: Array in [["lola", &"cozinha"], ["ed", &"estoque2"], ["kiki", &"corredor_d"], ["lily", &"duto2"]]:
		n.turno.monitor = true
		n.turno.sala = Lugares.sala(v[1])
		n.sozinho = v
		n._mostrar()
		await esperar(0.8)
		await foto("oco_%s" % v[0])


## A tremedeira quadro a quadro, de quem treme (Noite.TREMEM).
func tremor() -> void:
	var n := await _noite()
	n.hud.visible = false
	n.turno.set_meta("pausado", true)
	seed(3)
	for id: String in Noite.TREMEM:
		var l: StringName = Noite.TREMEM[id]
		n.turno.monitor = true
		n.turno.sala = Lugares.sala(l)
		n.sozinho = [id, l]
		n._mostrar()
		await esperar(1.0)
		n.bonecos[id].tremer(2.0)
		for i in 4:
			await foto("tremor_%s_%d" % [id, i])
			await esperar(0.05)


func _v(v: Vector3) -> Array:
	return [v.x, v.y, v.z]


## O palco com cada combinação de quem está nele, no meio e virado para os lados. "3d" no fim mostra a versão sem foto, e "em_pe" o celular em pé.
func palco() -> void:
	if OS.get_cmdline_user_args().has("em_pe"):
		get_window().size = Vector2i(1080, 2400)
	var n := await _noite()
	n.hud.visible = false
	n._monitor()
	n._trocar_sala(&"palco")
	for q: Array in [["lily_lola", 0, 0], ["lily", 0, 1], ["lola", 1, 0], ["vazio", 1, 1]]:
		_por(n, "lily", q[1])
		_por(n, "lola", q[2])
		await esperar(1.0)
		await foto("palco_" + q[0])
	_por(n, "lily", 0)
	_por(n, "lola", 0)
	for v: float in [-40.0, 40.0]:
		n._vira_alvo = v
		await esperar(1.5)
		await foto("palco_vira_%s" % ("e" if v < 0.0 else "d"))


## O susto quadro a quadro, para ver o movimento. "lily2" é o segundo da Lily: -- serie /tmp kiki,lily2
func serie() -> void:
	var a := OS.get_cmdline_user_args()
	for id: String in (a[2].split(",") if a.size() > 2 else PackedStringArray(["lily", "lily2", "lola", "kiki", "ed", "cao", "coruja"])):
		var n := await _noite()
		n._ao_ser_atacado(id.trim_suffix("2"))
		await esperar(0.24)
		n.susto.set_process(false)
		n.susto._id = id
		for i in 12:
			n.susto._t = float(Sustos.DURACAO[id]) * (i + 0.5) / 12.0
			n.susto._quadro()
			await foto("s_%s_%02d" % [id, i])


## O que substitui os avisos escritos: a lâmpada fraca com alguém do outro lado da porta fechada, e o ar abafado.
func sinais() -> void:
	var n := await _noite()
	n._alvo_giro = -0.8
	n._porta("E")
	n._luz("E")
	await esperar(1.2)
	await foto("porta_fechada_vazia")
	_por(n, "lola", 3)
	n._mostrar()
	for i in 2:
		await esperar(0.5)
		await foto("porta_fechada_lola_%d" % i)
	n._porta("E")
	n._luz("E")
	n._alvo_giro = 0.0
	n._porta("V")
	for a: float in [40.0, 8.0]:
		n.turno.ar = a
		n._abafado = smoothstep(60.0, 5.0, a)
		await esperar(0.3)
		await foto("ar_%d" % a)
	_por(n, "lily", 4)
	n._porta("V")
	n._mostrar()
	n.turno.ar = 100.0
	await esperar(1.5)
	await foto("lily_grade")


## O que a parte 2 trouxe: o Robby na sala de festas, o disjuntor caído, o bafo no vidro, os desafios e o relatório.
func novidades() -> void:
	var n := await _noite()
	n._monitor()
	n._trocar_sala(&"festas")
	for l: StringName in [&"fora", &"festas", &"festas.b"]:
		n.sozinho = ["cao", l]
		n._mostrar()
		await esperar(1.2)
		await foto("festas_" + String(l).replace(".", "_"))
	n.sozinho = []
	n._monitor()
	n.turno.numero = 3
	n._virar_costas()
	var ia: IAEspreita = n.turno.get_node("Coruja")
	ia.indice = 3
	await esperar(9.0)
	await foto("vidro_bafo")
	ia.indice = 1
	n.turno._quedas.assign([0.0])
	await esperar(1.5)
	await foto("disjuntor_tras")
	n._virar_costas()
	await esperar(1.0)
	await foto("disjuntor_frente")
	Resultado.guardar(true, n.turno, "")
	n.get_tree().change_scene_to_file("res://ui/personalizada/personalizada.tscn")
	await esperar(1.0)
	await foto("desafios")
	get_tree().change_scene_to_file("res://ui/resultado/resultado.tscn")
	await esperar(6.0)
	await foto("relatorio")


## O cenário vazio e sem interface, para comparar antes e depois. Aceita nomes, e "cru" para tirar o filtro: -- cenario /tmp salao,cru
func cenario() -> void:
	var a := OS.get_cmdline_user_args()
	var quais: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray(["escritorio", "corredor_e", "corredor_d", "salao"])
	var n := await _noite()
	n.hud.visible = false
	n.sozinho = ["lily", &"fora"]
	if "cru" in quais:
		n.pos = n.pos.duplicate() # solta o material do filtro
		for r: CanvasItem in n.find_children("*", "ColorRect", true, false):
			if r.material is ShaderMaterial:
				r.visible = false
	if "escritorio" in quais:
		n._mostrar()
		for giro: float in [0.0, -0.9, 0.9]:
			n._alvo_giro = giro
			n._mostrar()
			await _sem_desenhar(1.2)
			await foto("escritorio" + ("" if giro == 0.0 else ("_e" if giro < 0 else "_d")))
	n._monitor()
	for s in quais:
		if s in ["escritorio", "cru"]:
			continue
		n._trocar_sala(StringName(s))
		n._mostrar()
		for v: float in [0.0, -90.0, 90.0]:
			n._vira_alvo = v
			await _sem_desenhar(1.5)
			n._chiado = 0.0
			await foto(s + ("" if v == 0.0 else ("_e" if v < 0 else "_d")))


## Espera sem desenhar, que aqui não tem placa de vídeo. Só vale com --fixed-fps.
func _sem_desenhar(s: float) -> void:
	RenderingServer.render_loop_enabled = false
	await esperar(s)
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame


## Os easter eggs. Terceiro argumento: quais (nariz, corredor, pelucia, dourada).
func segredos() -> void:
	var a := OS.get_cmdline_user_args()
	var quais: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray(["nariz", "corredor", "pelucia", "dourada"])
	var n := await _noite()
	var s := n.segredos
	var e: Escritorio = n.salas[&"escritorio"]
	n.hud.visible = false
	n.turno.set_meta("pausado", true)
	if "nariz" in quais:
		n._alvo_giro = -0.5
		await _sem_desenhar(1.0)
		await foto("nariz_antes")
		for i in Segredos.CANSOU:
			s._nariz("p4", "p4")
		await _sem_desenhar(0.3)
		await foto("nariz_depois")
		print("nariz em ", n.camera.unproject_position(e.ponto_do_cartaz("p4", Segredos.DONOS["p4"][1])))
		e.por_cartaz("p4", "p4", "vazio")
		await _sem_desenhar(0.3)
		await foto("cartaz_vazio")
		e.por_cartaz("p4", "p4")
		n._alvo_giro = 0.5
		await _sem_desenhar(1.0)
		await foto("brinquedos")
		for b: Array in Segredos.BRINQUEDOS:
			print("brinquedo em ", n.camera.unproject_position(e.to_global(b[0])))
	if "corredor" in quais:
		n.turno.monitor = true
		for l: StringName in [&"corredor_e", &"corredor_d"]:
			n.turno.sala = l
			n._mostrar()
			for j: String in ["", "torto", "chao", "encostado", "porta"]:
				s.por_no_corredor(n.salas[l], "p3" if l == &"corredor_e" else "p2", j)
				await _sem_desenhar(1.0)
				n._chiado = 0.0
				await foto("%s_%s" % [l, j if j else "normal"])
	if "pelucia" in quais:
		n.turno.monitor = true
		n.turno.sala = &"salao"
		n._mostrar()
		for i in Segredos.PASSOS.size():
			s.andar_pelucia()
			await _sem_desenhar(1.0)
			n._chiado = 0.0
			await foto("pelucia%d" % i)
		n.turno.monitor = false
		s._por_na_mesa()
		n._mostrar()
		n._alvo_giro = -0.4
		await _sem_desenhar(1.0)
		await foto("pelucia_mesa")
	if "dourada" in quais:
		n.turno.monitor = false
		n._alvo_giro = 0.0
		n._mostrar()
		s.aparecer()
		await _sem_desenhar(1.0)
		await foto("dourada")
		s._assustar()
		for i in 4:
			await esperar(0.38)
			await foto("dourada_susto%d" % i)
		await esperar(1.5)
		await foto("dourada_depois")
