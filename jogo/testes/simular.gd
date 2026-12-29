extends Node
## Joga noites inteiras só com as regras (sem imagem) para medir a dificuldade.
##   godot --headless --scene res://testes/simular.tscn -- [partidas]
## "atento" usa só o que um jogador percebe; "ignora_coruja" faz tudo menos tocar o áudio;
## "so_ouve" nunca olha: ouviu passos, fecha as duas portas por um tempo, ouviu metal, fecha a grade. "parado" não faz nada.

const PASSO := 0.05


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vezes := int(a[0]) if a.size() > 0 else 20
	var falhou := not _conferir_coruja()
	for modo: String in ["atento", "ignora_coruja", "so_ouve", "parado"]:
		for n in range(1, Estado.TOTAL_NOITES + 1):
			var vitorias := 0
			var energia := 0.0
			var causas := {}
			var batidas := 0
			for i in vezes:
				var r := _jogar(n, modo)
				batidas += r.batidas
				if r.venceu:
					vitorias += 1
					energia += r.energia
				else:
					causas[r.quem] = causas.get(r.quem, 0) + 1
			print("%s noite %d: %d/%d vitórias, sobra %d%% de energia, a coruja bate %.1f vezes no vidro, derrotas %s" % [modo, n, vitorias, vezes, energia / maxi(1, vitorias), float(batidas) / vezes, causas])
			falhou = falhou or (modo == "atento" and n == 1 and vitorias < vezes * 0.8) or (modo in ["parado", "so_ouve"] and n > 1 and vitorias > vezes * 0.25)
	falhou = not _conferir_personalizada(vezes) or falhou
	falhou = not _conferir_desafios(vezes) or falhou
	print("FALHOU" if falhou else "OK")
	get_tree().quit(1 if falhou else 0)


## Níveis iguais para todos, de 0 a 20. No 0 ninguém sai do lugar, nem para quem não faz nada.
func _conferir_personalizada(vezes: int) -> bool:
	var certo := true
	var guardados := Estado.niveis.duplicate()
	var ligados := Estado.desafios.duplicate()
	for d: String in ligados:
		Estado.desafios[d] = false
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
	Estado.desafios = ligados
	return certo


## Cada desafio sozinho e os três juntos, com os níveis da noite 5 e com todos no 20. Na noite 5, todos têm que dar para vencer.
func _conferir_desafios(vezes: int) -> bool:
	var certo := true
	var guardados := [Estado.niveis, Estado.desafios]
	for niveis: Dictionary in [NoiteConfig.NOITE_5, {"lily": 20, "lola": 20, "kiki": 20, "ed": 20, "cao": 20, "coruja": 20}]:
		Estado.niveis = niveis.duplicate()
		for quais: Array in [["bateria"], ["fiacao"], ["alto_falante"], ["bateria", "fiacao", "alto_falante"]]:
			Estado.desafios = {"bateria": false, "fiacao": false, "alto_falante": false}
			for d: String in quais:
				Estado.desafios[d] = true
			var vitorias := 0
			var energia := 0.0
			for i in vezes:
				var r := _jogar(Estado.PERSONALIZADA, "atento")
				vitorias += int(r.venceu)
				energia += r.energia if r.venceu else 0.0
			print("desafios %s, dificuldade %d: %d/%d vitórias, sobra %d%%" % [quais, Estado.soma_niveis(), vitorias, vezes, energia / maxi(1, vitorias)])
			certo = certo and (vitorias > 0 or niveis != NoiteConfig.NOITE_5)
	Estado.niveis = guardados[0]
	Estado.desafios = guardados[1]
	return certo


## Sozinha na noite: sem áudio, ela vai e volta entre o corredor e o vidro, bate três vezes e entra. A câmera de cada sala fica sem sinal só
## enquanto ela se arrasta. Com áudio na sala vizinha toda vez que ela chega no vidro, nunca bate.
func _conferir_coruja() -> bool:
	var certo := true
	for chama: bool in [true, false]:
		var t := Turno.new()
		var c := IAEspreita.new()
		c.id = "coruja"
		t.add_child(c)
		add_child(t)
		var visto := {"trincas": 0, "atacou": false, "passou": [], "sinal": true, "vidro": 0, "pulou": false}
		t.coruja_bateu.connect(func(n: int) -> void: visto.trincas = n)
		t.coruja_arrastou.connect(func(l: StringName) -> void:
			var antes: StringName = visto.passou.back() if visto.passou else &"oficina"
			visto.pulou = visto.pulou or absi(IAEspreita.ROTA.find(l) - IAEspreita.ROTA.find(antes)) != 1
			visto.passou.append(l)
			visto.vidro += int(l == &"vidro"))
		t.atacado.connect(func(_id: String) -> void: visto.atacou = true)
		t.comecar(5)
		while t.ativo:
			t.energia = 100.0
			t.tique(PASSO)
			visto.sinal = visto.sinal and t.sem_sinal(IAEspreita.ROTA[c.indice]) == (c.arrasto > 0.0) and not t.sem_sinal(&"estoque") and not t.sem_sinal(&"sala_jogos")
			if chama and (c.no_vidro() or c.indice == 2) and t.recarga <= 0.0:
				t.abrir_monitor(true)
				t.sala = IAEspreita.ROTA[c.indice - 1]
				t.tocar_audio()
				t.abrir_monitor(false)
		var ok: bool = visto.sinal and not visto.pulou and visto.vidro > 0 and visto.atacou != chama and (visto.trincas == 0 if chama else visto.trincas == IAEspreita.TRINCAS - 1)
		print("coruja %s: %s" % ["com áudio" if chama else "sem áudio", "ok" if ok else "ERRO %s" % visto])
		certo = certo and ok
		t.free()
	return certo


func _jogar(n: int, modo: String) -> Dictionary:
	var noite: Node = load("res://noite/noite.tscn").instantiate()
	var t: Turno = noite.get_node("Turno")
	noite.remove_child(t)
	noite.free()
	add_child(t)
	var r := {"venceu": false, "quem": "", "energia": 0.0, "batidas": 0}
	t.coruja_bateu.connect(func(_n: int) -> void: r.batidas += 1)
	var ouvido := {"P": 0.0, "V": 0.0} # quanto falta para reabrir, no "so_ouve"
	if modo == "so_ouve":
		t.alguem_moveu.connect(func(id: String, de: StringName, para: StringName) -> void:
			if de in Noite.DUTO or para in Noite.DUTO:
				ouvido.V = 9.0
			elif id not in ["ed", "coruja"]:
				ouvido.P = 9.0)
		t.ed_correu.connect(func() -> void: ouvido.P = 9.0)
	t.atacado.connect(func(id: String) -> void: r.quem = id)
	t.venceu.connect(func() -> void: r.venceu = true)
	t.energia_acabou.connect(func() -> void:
		r.quem = "energia"
		t.ativo = false)
	t.comecar(n)
	var espera := 0.0
	var fase := 0
	while t.ativo:
		if modo == "so_ouve":
			for l: String in t.portas:
				var k := "V" if l == "V" else "P"
				t.portas[l] = ouvido[k] > 0.0 and ouvido[k] < 8.2 # quase um segundo para reagir
			ouvido.P -= PASSO
			ouvido.V -= PASSO
		elif modo != "parado":
			espera -= PASSO
			if espera <= 0.0:
				espera = 0.7
				fase = (fase + 1) % 9
				_agir(t, fase, modo == "atento")
		t.tique(PASSO)
	r.energia = t.energia
	t.free()
	return r


func _agir(t: Turno, fase: int, usa_audio: bool) -> void:
	if t.queda: # o estalo e o escuro avisam; virar e religar leva um passo cada
		if t.costas:
			t.religar()
			t.virar(false)
		else:
			t.abrir_monitor(false)
			t.virar(true)
		return
	var ed: IACorredor = t.get_node("Ed")
	if ed.corrida > 0.0: # dá para ouvir a corrida
		t.abrir_monitor(false)
		t.portas[ed.lado] = true
		return
	var coruja: IAEspreita = t.get_node("Coruja")
	if usa_audio and t.recarga <= 0.0 and coruja.indice >= IAEspreita.CASA and coruja.arrasto <= 0.0 and coruja.acordada() and (coruja.no_vidro() or coruja.indice == 2 or coruja.curiosidade > 60.0) and t.quem_esta(&"porta_e") == "" and t.quem_esta(&"porta_d") == "":
		t.abrir_monitor(true) # ouviu as unhas no vidro ou viu a câmera voltar com ela lá
		t.sala = IAEspreita.ROTA[coruja.indice - 1]
		t.tocar_audio()
		return
	if t.monitor and fase >= 3:
		t.abrir_monitor(false)
	if t.monitor:
		return
	t.portas["V"] = t.quem_esta(&"grade") != "" and (t.portas["V"] or t.ar > 20.0) # os olhos aparecem na frente do jogador
	match fase:
		0:
			t.sala = &"estoque"
			t.abrir_monitor(true)
		4, 7:
			t.luz = "E"
			t.portas["E"] = t.quem_esta(&"porta_e") != ""
		5, 8:
			t.luz = "D"
			t.portas["D"] = t.quem_esta(&"porta_d") != ""
		_:
			t.luz = ""
