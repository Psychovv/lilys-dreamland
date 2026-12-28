extends Node
## Confere se alguém atravessa a porta ou a grade fechada e se dois dividem um lugar onde só cabe um.
##   godot --headless --path jogo --scene res://testes/sobrepor.tscn -- [noites]

const PASSO := 0.05

var erros := 0


func _ready() -> void:
	Estado.noite_escolhida = 1
	var n: Noite = load("res://noite/noite.tscn").instantiate()
	add_child(n)
	n.set_process(false)
	n.turno.set_meta("pausado", true)
	_portas(n)
	var a := OS.get_cmdline_user_args()
	_encontros(int(a[0]) if a.size() > 0 else 4)
	print("OK" if erros == 0 else "FALHOU: %d" % erros)
	get_tree().quit(1 if erros else 0)


## Com a porta em cada altura, nenhum vértice pode estar do lado de cá da chapa.
func _portas(n: Noite) -> void:
	var e: Escritorio = n.salas[&"escritorio"]
	e.set_process(false)
	for id: String in Lugares.LUGARES:
		for lugar: StringName in Lugares.LUGARES[id]:
			if Lugares.base(lugar) not in [&"porta_e", &"porta_d", &"grade"]:
				continue
			var lado: String = IARota.PORTAS[Lugares.base(lugar)]
			var chapa: MeshInstance3D = {"E": e.porta_e, "D": e.porta_d, "V": e.grade}[lado]
			var caixa: AABB = chapa.global_transform * chapa.mesh.get_aabb()
			var centro := Vector3(caixa.get_center().x, 0, caixa.get_center().z)
			var fora: Vector3 = e.para_fora(lado)
			var ao_longo: Vector3 = fora.cross(Vector3.UP)
			n.sozinho = [id, lugar]
			var pior := -INF
			var parado := Vector3.INF
			for i in range(1, 21):
				e._pos[lado] = i / 20.0
				n._por_boneco(id)
				var b: Animatronico = n.bonecos[id]
				_conferir_calado(parado == Vector3.INF or parado.is_equal_approx(b.global_position), "%s se mexeu em %s" % [id, lugar])
				parado = b.global_position
				var plano: Vector4 = b._materiais[0].get_shader_parameter("chapa")
				var falta: float = 1.0 - float(e._pos[lado])
				# a borda de baixo: a porta desce inteira, a grade estica de cima para baixo
				var base := 2.42 + 0.35 * falta - 0.34 * (1.0 - falta) if lado == "V" else Escritorio.ALTURA_PORTA * falta
				for q: Vector3 in _vertices(b):
					var v := Animatronico.atras_da_chapa(q, plano, e.camera.global_position)
					var d := v - centro
					if v.y > base and v.y < base + 2.9 and absf(d.dot(ao_longo)) < 0.68:
						pior = maxf(pior, -d.dot(fora))
			e._pos[lado] = 0.0
			_conferir(pior < -0.03, "%s em %s: %d cm atrás da porta" % [id, lugar, roundi(-pior * 100.0)])


func _vertices(b: Animatronico) -> PackedVector3Array:
	var r := PackedVector3Array()
	for m: MeshInstance3D in b.get_node("Modelo").find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			r.append_array(m.global_transform * (m.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return r


func _conferir_calado(ok: bool, nome: String) -> void:
	if not ok:
		_conferir(false, nome)


## Joga noites inteiras com as portas fechadas e procura dois no mesmo lugar estreito.
func _encontros(vezes: int) -> void:
	var achados := {}
	for noite in range(1, Estado.TOTAL_NOITES + 1):
		for i in vezes:
			var cena: Node = load("res://noite/noite.tscn").instantiate()
			var t: Turno = cena.get_node("Turno")
			cena.remove_child(t)
			cena.free()
			add_child(t)
			t.comecar(noite)
			while t.ativo:
				t.energia = 100.0
				for l: String in t.portas: # fechadas, para a noite ir até o fim
					t.portas[l] = true
				t.tique(PASSO)
				var vistos := {}
				for ia in t.ias:
					var l := ia.local()
					if Turno.so_cabe_um(l) and vistos.has(l):
						achados["%s e %s em %s" % [vistos[l], ia.id, l]] = true
					vistos[l] = ia.id
			t.free()
	_conferir(achados.is_empty(), "um de cada vez nas portas e corredores %s" % [achados.keys()])


func _conferir(ok: bool, nome: String) -> void:
	erros += 0 if ok else 1
	print("  ok: " if ok else "  ERRO: ", nome)
