extends Node
## Joga noites inteiras só com as regras (sem imagem) para medir a dificuldade.
##   godot --headless --scene res://testes/simular.tscn -- [partidas]
## "atento" usa só o que um jogador percebe; "ignora_coruja" faz tudo menos
## abrir a câmera 5. "parado" não faz nada.

const PASSO := 0.05


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vezes := int(a[0]) if a.size() > 0 else 20
	var falhou := not _conferir_coruja()
	for modo: String in ["atento", "ignora_coruja", "parado"]:
		for n in range(1, Estado.TOTAL_NOITES + 1):
			var vitorias := 0
			var energia := 0.0
			var causas := {}
			var saidas := 0
			for i in vezes:
				var r := _jogar(n, modo)
				saidas += r.saidas
				if r.venceu:
					vitorias += 1
					energia += r.energia
				else:
					causas[r.quem] = causas.get(r.quem, 0) + 1
			print("%s noite %d: %d/%d vitórias, sobra %d%% de energia, a coruja sai %.1f vezes, derrotas %s" % [modo, n, vitorias, vezes, energia / maxi(1, vitorias), float(saidas) / vezes, causas])
			falhou = falhou or (modo == "atento" and n == 1 and vitorias < vezes * 0.8) or (modo == "parado" and vitorias > 0)
	falhou = not _conferir_personalizada(vezes) or falhou
	print("FALHOU" if falhou else "OK")
	get_tree().quit(1 if falhou else 0)


## Níveis iguais para todos, de 0 a 20. No 0 ninguém sai do lugar, nem para quem não faz nada.
func _conferir_personalizada(vezes: int) -> bool:
	var certo := true
	var guardados := Estado.niveis.duplicate()
	for nivel: int in [0, 5, 10, 15, 20]:
		for id: String in Estado.niveis:
			Estado.niveis[id] = nivel
		for modo: String in ["atento", "parado"]:
			var vitorias := 0
			var energia := 0.0
			var causas := {}
			for i in vezes:
				var r := _jogar(Estado.PERSONALIZADA, modo)
				vitorias += int(r.venceu)
				energia += r.energia if r.venceu else 0.0
				if not r.venceu:
					causas[r.quem] = causas.get(r.quem, 0) + 1
			print("%s personalizada, todos no %d: %d/%d vitórias, sobra %d%% de energia, derrotas %s" % [modo, nivel, vitorias, vezes, energia / maxi(1, vitorias), causas])
			certo = certo and (vitorias > 0 if nivel == 0 or modo == "atento" else vitorias == 0) # o 20 em todos tem que ser possível
	Estado.niveis = guardados
	return certo


## Sozinha na noite, sem ninguém olhar: ela sai, passa por todas as salas do caminho, com a câmera de cada uma sem sinal só enquanto se arrasta, e chega na porta.
## Com a porta fechada volta para a oficina; com a porta aberta, ataca.
func _conferir_coruja() -> bool:
	var certo := true
	for fechada: bool in [true, false]:
		var t := Turno.new()
		var c := IAEspreita.new()
		c.id = "coruja"
		t.add_child(c)
		add_child(t)
		var visto := {"lado": "", "porta": false, "voltou": false, "atacou": false, "passou": [], "sinal": true}
		t.coruja_saiu.connect(func(l: String) -> void:
			visto.lado = l
			if fechada:
				t.portas[l] = true)
		t.alguem_moveu.connect(func(_id: String, de: StringName, para: StringName) -> void:
			if de != para and c.lado != "":
				visto.passou.append(para)
			visto.porta = visto.porta or para == IAEspreita.PORTAS.get(visto.lado)
			visto.voltou = visto.voltou or (de in IAEspreita.PORTAS.values() and para == &"oficina"))
		t.atacado.connect(func(_id: String) -> void: visto.atacou = true)
		t.comecar(4)
		while t.ativo and not visto.voltou:
			t.tique(PASSO)
			var sala := Turno.sala_de(c.local())
			visto.sinal = visto.sinal and t.sem_sinal(sala) == (c.arrasto > 0.0) and not t.sem_sinal(&"estoque") and not t.sem_sinal(&"sala_jogos")
		var ok: bool = visto.sinal and visto.passou == Array(IAEspreita.CAMINHOS.get(visto.lado, [])) and visto.lado != "" and visto.porta and visto.voltou == fechada and visto.atacou != fechada
		print("coruja com a porta %s: %s" % ["fechada" if fechada else "aberta", "ok" if ok else "ERRO %s" % visto])
		certo = certo and ok
		t.free()
	return certo


func _jogar(n: int, modo: String) -> Dictionary:
	var noite: Node = load("res://noite/noite.tscn").instantiate()
	var t: Turno = noite.get_node("Turno")
	noite.remove_child(t)
	noite.free()
	add_child(t)
	var r := {"venceu": false, "quem": "", "energia": 0.0, "saidas": 0}
	t.coruja_saiu.connect(func(_l: String) -> void: r.saidas += 1)
	t.atacado.connect(func(id: String) -> void: r.quem = id)
	t.venceu.connect(func() -> void: r.venceu = true)
	t.energia_acabou.connect(func() -> void:
		r.quem = "energia"
		t.ativo = false)
	t.comecar(n)
	var espera := 0.0
	var fase := 0
	while t.ativo:
		if modo != "parado":
			espera -= PASSO
			if espera <= 0.0:
				espera = 0.7
				fase = (fase + 1) % 9
				_agir(t, fase, modo == "atento")
		t.tique(PASSO)
	r.energia = t.energia
	t.free()
	return r


func _agir(t: Turno, fase: int, olha_oficina: bool) -> void:
	var ed: IACorredor = t.get_node("Ed")
	if ed.corrida > 0.0: # dá para ouvir a corrida
		t.abrir_monitor(false)
		t.portas[ed.lado] = true
		return
	var coruja: IAEspreita = t.get_node("Coruja")
	if coruja.na_porta(): # dá para ouvir ela se arrastando até a porta
		t.portas[coruja.lado] = true
	if t.monitor and fase == 1 and olha_oficina:
		t.sala = &"oficina"
	if t.monitor and fase >= 3:
		t.abrir_monitor(false)
	if t.monitor:
		return
	t.portas["V"] = t.quem_esta(&"grade") != "" # aparece na frente do jogador
	match fase:
		0:
			t.sala = &"estoque"
			t.abrir_monitor(true)
		4, 7:
			t.luz = "E"
			t.portas["E"] = t.quem_esta(&"porta_e") != "" or (coruja.na_porta() and coruja.lado == "E")
		5, 8:
			t.luz = "D"
			t.portas["D"] = t.quem_esta(&"porta_d") != "" or (coruja.na_porta() and coruja.lado == "D")
		_:
			t.luz = ""
