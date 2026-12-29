extends Node
## Mede quantas vezes por noite cada um chega na porta e quanta energia gasta, com as portas sempre fechadas.
## Da coruja, conta as pancadas no vidro sem ninguém tocar áudio.
## Serve para ver se mexer em um personagem atrapalhou os outros.
##   godot --headless --path jogo --scene res://testes/equilibrio.tscn -- [noites]

const PASSO := 0.05


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vezes := int(a[0]) if a.size() > 0 else 60
	for n in range(1, Estado.TOTAL_NOITES + 1):
		var soma := {}
		for i in vezes:
			var cena: Node = load("res://noite/noite.tscn").instantiate()
			var t: Turno = cena.get_node("Turno")
			cena.remove_child(t)
			cena.free()
			add_child(t)
			t.alguem_moveu.connect(func(id: String, _de: StringName, para: StringName) -> void:
				if para in [&"porta_e", &"porta_d", &"grade"]:
					soma[id] = soma.get(id, 0.0) + 1.0 / vezes)
			t.coruja_bateu.connect(func(_trincas: int) -> void: soma["coruja"] = soma.get("coruja", 0.0) + 1.0 / vezes)
			t.comecar(n)
			while t.ativo:
				t.energia = 100.0
				t.ar = 100.0
				(t.get_node("Coruja") as IAEspreita).trincas = 0 # ninguém cuida do vidro aqui, e a noite precisa ir até o fim
				t.tique(PASSO)
				for l: String in t.portas:
					t.portas[l] = true
			t.free()
		var linha := "noite %d:" % n
		for id: String in Elenco.ORDEM:
			linha += "  %s %.1f" % [id, soma.get(id, 0.0)]
		print(linha)
	get_tree().quit()
