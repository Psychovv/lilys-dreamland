class_name Lugares
## Onde cada personagem fica em cada lugar do mapa. Quem mexe no mapa mexe só aqui.
## O jeito do corpo e a expressão ficam em personagens/poses.gd. Lugar novo sem pose lá aparece em pé, com os braços soltos.
##   pos: posição dentro da sala   mira: vira para a câmera e soma este giro (graus)   giro: giro fixo   escala: tamanho
##   perto: no lugar de pos, põe o rosto colado na câmera: direita, cima e distância, em metros. Os pés ficam fora da imagem
##   como: pega emprestada a pose de outro lugar enquanto este não tem uma própria em poses.gd
##   tomba: deita o corpo inteiro na tela, em graus. 90 entra pela direita, 180 vem de cima
## Outro jeito de aparecer no mesmo lugar: repita o nome com .b, .c... A noite sorteia um a cada visita (Lugares.sortear).

const LUGARES := {
	"lily": {
		&"palco": {"pos": Vector3(-1.0, 0.44, -1.15), "giro": 14.0},
		&"salao": {"perto": Vector3(-0.12, -0.10, 1.2), "mira": 0.0},
		&"salao.b": {"perto": Vector3(0.22, -0.40, 1.0), "mira": 0.0},
		&"duto": {"pos": Vector3(0.02, -0.32, -3.7), "giro": 0.0, "escala": 0.92},
		&"duto2": {"perto": Vector3(-0.10, 0.0, 0.78), "giro": 0.0, "escala": 0.92},
		&"grade": {"pos": Vector3(0.47, 1.52, -3.78), "giro": 0.0, "escala": 0.95},
		&"vulto": {"pos": Vector3(-0.10, 1.42, -3.98), "giro": 0.0, "escala": 0.95}, ## o fim do duto, visto do escritório
		&"apagao": {"pos": Vector3(-2.93, 0, -1.80), "mira": 0.0},
	},
	"lola": {
		&"palco": {"pos": Vector3(0.12, 0.44, -1.3), "giro": -12.0},
		&"salao": {"pos": Vector3(-2.8, 0, 0.5), "mira": 14.0},
		&"salao.b": {"pos": Vector3(-0.6, 0, -1.3), "mira": 0.0},
		&"cozinha": {"perto": Vector3(-0.36, -0.02, 0.86), "mira": 0.0},
		&"cozinha.b": {"pos": Vector3(-0.3, 0, -1.5), "giro": 160.0},
		&"corredor_e": {"pos": Vector3(-0.80, 0, 0.9), "mira": 24.0},
		&"corredor_e.b": {"pos": Vector3(0.55, 0, -2.6), "mira": 0.0},
		&"porta_e": {"pos": Vector3(-3.19, 0, -1.41), "mira": 8.0},
	},
	"kiki": {
		&"playground": {"pos": Vector3(-0.75, 0, 0.6), "mira": -38.0},
		&"playground.b": {"pos": Vector3(0.95, 0, -1.9), "mira": 0.0, "escala": 1.1},
		&"playground.c": {"pos": Vector3(2.75, 0.15, -2.75), "mira": 0.0, "escala": 1.1},
		&"playground2": {"perto": Vector3(-0.30, -0.03, 0.95), "mira": 0.0},
		&"playground2.b": {"perto": Vector3(0.10, 0.02, 0.90), "mira": 0.0, "tomba": 82.0},
		&"playground2.c": {"perto": Vector3(-0.22, 0.10, 0.80), "mira": 0.0, "tomba": 190.0},
		&"corredor_d": {"pos": Vector3(-0.15, 0, 0.5), "mira": 0.0},
		&"corredor_d.b": {"pos": Vector3(-0.50, 0, -2.5), "mira": 0.0, "escala": 1.12},
		&"corredor_d.c": {"perto": Vector3(-0.10, 0.0, 0.95), "mira": 0.0, "tomba": -74.0},
		&"porta_d": {"pos": Vector3(3.19, 0, -1.41), "mira": -8.0},
		&"porta_d.b": {"pos": Vector3(3.02, 3.66, -1.50), "mira": 0.0, "tomba": 170.0},
	},
	"cao": {
		&"sala_jogos": {"pos": Vector3(-1.0, 0, 0.3), "mira": 0.0},
		&"sala_jogos.b": {"perto": Vector3(0.34, -0.10, 1.1), "mira": 0.0},
		&"salao": {"pos": Vector3(-0.9, 0, -1.0), "mira": 0.0},
		&"salao.b": {"pos": Vector3(-2.4, 0, 1.2), "mira": 0.0},
		&"festas": {"pos": Vector3(1.40, 0, -1.90), "mira": 0.0}, ## atrás do bolo, como quem vai cantar parabéns
		&"festas.b": {"perto": Vector3(-0.34, -0.12, 1.15), "mira": 0.0},
		&"corredor_e": {"pos": Vector3(-0.55, 0, 0.9), "mira": 0.0},
		&"corredor_e.b": {"pos": Vector3(0.30, 0, -2.6), "mira": 0.0},
		&"porta_e": {"pos": Vector3(-2.858, 0, -1.873), "mira": 0.0, "escala": 1.05},
	},
	"ed": {
		&"estoque": {"pos": Vector3(-0.7, 0, -0.7), "mira": 22.0},
		&"estoque2": {"perto": Vector3(-0.34, -0.05, 0.95), "mira": 0.0},
		&"corredor_d": {"pos": Vector3(0, 0, -3.8), "mira": 0.0},
		&"porta_d": {"pos": Vector3(2.98, 0, -1.962), "mira": -6.0},
	},
	"coruja": {
		&"oficina": {"pos": Vector3(3.2, 0, -4.4), "giro": 0.0},
		&"oficina2": {"pos": Vector3(-1.78, 0, -4.3), "mira": 0.0},
		&"oficina3": {"pos": Vector3(-0.40, 0, -2.45), "mira": 0.0},
		&"oficina4": {"pos": Vector3(-0.72, 0, -2.05), "mira": 0.0},
		&"cozinha": {"pos": Vector3(0.25, -0.45, -1.15), "giro": -62.0},
		&"salao": {"pos": Vector3(-0.7, -0.45, 2.15), "mira": 0.0},
		&"corredor_e": {"pos": Vector3(-0.1, -0.45, -1.6), "mira": 6.0},
		&"corredor_d": {"pos": Vector3(0.1, -0.45, -1.6), "mira": -6.0},
		&"porta_e": {"pos": Vector3(-4.35, -0.43, -0.75), "giro": 118.0, "escala": 0.95},
		&"porta_d": {"pos": Vector3(4.10, 0, -1.43), "mira": -4.0, "escala": 0.95},
	},
}

const SALAS_DAS_PORTAS := [&"porta_e", &"porta_d", &"grade", &"apagao", &"vulto"]


## Sala onde fica um lugar.
static func sala(lugar: StringName) -> StringName:
	lugar = base(lugar)
	if lugar in SALAS_DAS_PORTAS:
		return &"escritorio"
	return Turno.sala_de(lugar)


## O lugar sem o ".b" do jeito sorteado. As regras do jogo só conhecem este.
static func base(lugar: StringName) -> StringName:
	return StringName(String(lugar).get_slice(".", 0))


## Um dos jeitos de `id` aparecer em `lugar`.
static func sortear(id: String, lugar: StringName) -> StringName:
	var jeitos: Array = LUGARES[id].keys().filter(func(l: StringName) -> bool: return base(l) == lugar)
	return jeitos.pick_random() if jeitos else lugar


## De qual lugar este pega a pose emprestada (ele mesmo, se não pega de ninguém).
static func como(id: String, lugar: StringName) -> StringName:
	return (LUGARES[id][lugar] as Dictionary).get("como", lugar)


## Põe o boneco no lugar, virado para onde deve. `camera` é usada por quem encara o jogador.
static func por(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D, camera: Vector3) -> void:
	var d: Dictionary = LUGARES[id][lugar]
	b.global_position = no_sala.to_global(d.pos) if d.has("pos") else (no_sala as Sala).camera.global_transform * Vector3(d.perto.x, d.perto.y - 1.5, -d.perto.z)
	b.scale = Vector3.ONE * float(d.get("escala", 1.0))
	if d.has("mira"):
		var v := camera - b.global_position
		b.rotation = Vector3(0, atan2(v.x, v.z) + deg_to_rad(d.mira), 0)
	else:
		b.rotation = Vector3(0, deg_to_rad(d.giro), 0)
	if d.has("tomba"):
		var eixo := (no_sala as Sala).camera.global_basis.z if d.has("perto") else (camera - b.global_position) * Vector3(1, 0, 1)
		b.global_basis = Basis(eixo.normalized(), deg_to_rad(d.tomba)) * b.global_basis


static func colado(id: String, lugar: StringName) -> bool:
	return (LUGARES[id][lugar] as Dictionary).has("perto")


## Leva o rosto para o ponto pedido em "perto", já com a pose pronta.
static func aproximar(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D) -> void:
	if colado(id, lugar):
		var p: Vector3 = LUGARES[id][lugar].perto
		if Tela.em_pe: # a tela estreita cortaria quem está na beirada
			p.x *= 0.3
		b.global_position += (no_sala as Sala).camera.global_transform * Vector3(p.x, p.y, -p.z) - b.rosto()
