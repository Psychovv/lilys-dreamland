class_name Lugares
## Onde cada personagem fica em cada lugar do mapa. Quem mexe no mapa mexe só aqui.
## O jeito do corpo e a expressão ficam em personagens/poses.gd. Lugar novo sem pose lá aparece em pé, com os braços soltos.
##   pos: posição dentro da sala   mira: vira para a câmera e soma este giro (graus)   giro: giro fixo   escala: tamanho
##   perto: no lugar de pos, põe o rosto colado na câmera: direita, cima e distância, em metros. Os pés ficam fora da imagem
##   recua: só nas portas e na grade. Metros que ele dá para trás quando ela fecha, para nada atravessar a chapa (testes/sobrepor.gd confere)
##   como: pega emprestada a pose de outro lugar enquanto este não tem uma própria em poses.gd

const LUGARES := {
	"lily": {
		&"palco": {"pos": Vector3(-1.0, 0.44, -1.15), "giro": 14.0},
		&"salao": {"perto": Vector3(-0.12, -0.10, 1.2), "mira": 0.0},
		&"duto": {"pos": Vector3(0.02, -0.32, -3.7), "giro": 0.0, "escala": 0.92},
		&"duto2": {"perto": Vector3(-0.10, 0.0, 0.78), "giro": 0.0, "escala": 0.92},
		&"grade": {"pos": Vector3(-0.02, 1.55, -3.32), "giro": 0.0, "escala": 0.95, "recua": 0.62},
		&"apagao": {"pos": Vector3(-2.93, 0, -1.80), "mira": 0.0},
	},
	"lola": {
		&"palco": {"pos": Vector3(0.12, 0.44, -1.3), "giro": -12.0},
		&"salao": {"pos": Vector3(-2.8, 0, 0.5), "mira": 14.0},
		&"cozinha": {"perto": Vector3(-0.36, -0.02, 0.86), "mira": 0.0},
		&"corredor_e": {"pos": Vector3(-0.80, 0, 0.9), "mira": 24.0},
		&"porta_e": {"pos": Vector3(-3.19, 0, -1.41), "mira": 8.0, "recua": 0.30},
	},
	"kiki": {
		&"playground": {"pos": Vector3(-0.75, 0, 0.6), "mira": -38.0},
		&"playground2": {"perto": Vector3(-0.30, -0.03, 0.95), "mira": 0.0},
		&"corredor_d": {"pos": Vector3(-0.15, 0, 0.5), "mira": 0.0},
		&"porta_d": {"pos": Vector3(3.19, 0, -1.41), "mira": -8.0, "recua": 0.33},
	},
	"cao": {
		&"sala_jogos": {"pos": Vector3(-1.0, 0, 0.3), "mira": 0.0},
		&"salao": {"pos": Vector3(-0.9, 0, -1.0), "mira": 0.0},
		&"corredor_e": {"pos": Vector3(-0.55, 0, 0.9), "mira": 0.0},
		&"porta_e": {"pos": Vector3(-2.858, 0, -1.873), "mira": 0.0, "escala": 1.05, "recua": 0.14},
	},
	"ed": {
		&"estoque": {"pos": Vector3(-0.7, 0, -0.7), "mira": 22.0},
		&"estoque2": {"perto": Vector3(-0.34, -0.05, 0.95), "mira": 0.0},
		&"corredor_d": {"pos": Vector3(0, 0, -3.8), "mira": 0.0},
		&"porta_d": {"pos": Vector3(2.98, 0, -1.962), "mira": -6.0, "recua": 0.45},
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
		&"porta_e": {"pos": Vector3(-4.35, -0.43, -0.75), "giro": 118.0, "escala": 0.95, "recua": 1.1},
		&"porta_d": {"pos": Vector3(4.10, 0, -1.43), "mira": -4.0, "escala": 0.95, "recua": 0.64},
	},
}

const SALAS_DAS_PORTAS := [&"porta_e", &"porta_d", &"grade", &"apagao"]


## Sala onde fica um lugar.
static func sala(lugar: StringName) -> StringName:
	if lugar in SALAS_DAS_PORTAS:
		return &"escritorio"
	return Turno.sala_de(lugar)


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


static func colado(id: String, lugar: StringName) -> bool:
	return (LUGARES[id][lugar] as Dictionary).has("perto")


## Leva o rosto para o ponto pedido em "perto", já com a pose pronta.
static func aproximar(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D) -> void:
	if colado(id, lugar):
		var p: Vector3 = LUGARES[id][lugar].perto
		if Tela.em_pe: # a tela estreita cortaria quem está na beirada
			p.x *= 0.3
		b.global_position += (no_sala as Sala).camera.global_transform * Vector3(p.x, p.y, -p.z) - b.rosto()
