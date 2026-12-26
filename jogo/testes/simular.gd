extends Node
## Joga noites inteiras só com as regras (sem imagem) para medir a dificuldade.
##   godot --headless --scene res://testes/simular.tscn -- [partidas]
## "atento" usa só o que um jogador percebe; "parado" não faz nada.

const PASSO := 0.05


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vezes := int(a[0]) if a.size() > 0 else 20
	var falhou := false
	for modo: String in ["atento", "parado"]:
		for n in range(1, Estado.TOTAL_NOITES + 1):
			var vitorias := 0
			var energia := 0.0
			var causas := {}
			for i in vezes:
				var r := _jogar(n, modo)
				if r.venceu:
					vitorias += 1
					energia += r.energia
				else:
					causas[r.quem] = causas.get(r.quem, 0) + 1
			print("%s noite %d: %d/%d vitórias, sobra %d%% de energia, derrotas %s" % [modo, n, vitorias, vezes, energia / maxi(1, vitorias), causas])
			falhou = falhou or (modo == "atento" and n == 1 and vitorias < vezes * 0.8) or (modo == "parado" and vitorias > 0)
	print("FALHOU" if falhou else "OK")
	get_tree().quit(1 if falhou else 0)


func _jogar(n: int, modo: String) -> Dictionary:
	var noite: Node = load("res://noite/noite.tscn").instantiate()
	var t: Turno = noite.get_node("Turno")
	noite.remove_child(t)
	noite.free()
	add_child(t)
	var r := {"venceu": false, "quem": "", "energia": 0.0}
	t.atacado.connect(func(id: String) -> void: r.quem = id)
	t.venceu.connect(func() -> void: r.venceu = true)
	t.energia_acabou.connect(func() -> void:
		r.quem = "energia"
		t.ativo = false)
	t.comecar(n)
	var espera := 0.0
	var fase := 0
	while t.ativo:
		if modo == "atento":
			espera -= PASSO
			if espera <= 0.0:
				espera = 0.7
				fase = (fase + 1) % 9
				_agir(t, fase)
		t.tique(PASSO)
	r.energia = t.energia
	t.free()
	return r


func _agir(t: Turno, fase: int) -> void:
	var ed: IACorredor = t.get_node("Ed")
	if ed.corrida > 0.0: # dá para ouvir a corrida
		t.abrir_monitor(false)
		t.portas["E"] = true
		return
	if t.monitor and fase >= 3:
		t.abrir_monitor(false)
	if t.monitor:
		return
	t.portas["V"] = t.quem_esta(&"grade") != "" # aparece na frente do jogador
	match fase:
		0:
			t.sala = &"oficina"
			t.abrir_monitor(true)
		4, 7:
			t.luz = "E"
			t.portas["E"] = t.quem_esta(&"porta_e") != ""
		5, 8:
			t.luz = "D"
			t.portas["D"] = t.quem_esta(&"porta_d") != ""
		_:
			t.luz = ""
