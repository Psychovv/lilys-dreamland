class_name Lugares
## Onde cada personagem fica em cada lugar do mapa. Quem mexe no mapa mexe só aqui.
## O jeito do corpo e a expressão ficam em personagens/poses.gd. Lugar novo sem pose lá aparece em pé, com os braços soltos.
##   pos: posição dentro da sala   mira: vira para a câmera e soma este giro (graus)   giro: giro fixo   escala: tamanho

const LUGARES := {
	"lily": {
		&"palco": {"pos": Vector3(-1.95, 0.44, -1.2), "giro": 8.0},
		&"salao": {"pos": Vector3(0.3, 0, 1.75), "mira": -20.0},
		&"duto": {"pos": Vector3(0.02, -0.32, -3.7), "giro": 0.0, "escala": 0.92},
		&"duto2": {"pos": Vector3(-0.06, -0.30, 0.55), "giro": 6.0, "escala": 0.92},
		&"grade": {"pos": Vector3(-0.02, 1.6, -3.24), "giro": 0.0, "escala": 0.95},
		&"apagao": {"pos": Vector3(-2.93, 0, -1.80), "mira": 0.0},
	},
	"lola": {
		&"palco": {"pos": Vector3(-0.95, 0.44, -1.55), "giro": -6.0},
		&"salao": {"pos": Vector3(-1.95, 0, -1.15), "mira": 18.0},
		&"corredor_e": {"pos": Vector3(0.3, 0, -1.3), "mira": -8.0},
		&"porta_e": {"pos": Vector3(-2.94, 0, -1.846), "mira": 10.0},
	},
	"kiki": {
		&"palco": {"pos": Vector3(1.15, 0.44, -1.5), "giro": -12.0},
		&"salao": {"pos": Vector3(3.45, 0, -1.2), "mira": -16.0},
		&"corredor_d": {"pos": Vector3(-0.3, 0, -1.5), "mira": 10.0},
		&"porta_d": {"pos": Vector3(2.888, 0, -1.833), "mira": -6.0},
	},
	"cao": {
		&"palco": {"pos": Vector3(0.1, 0.44, -1.15), "giro": 0.0},
		&"salao": {"pos": Vector3(0.55, 0, -3.55), "mira": 0.0},
		&"corredor_d": {"pos": Vector3(0.32, 0, 0.1), "mira": -6.0},
		&"porta_d": {"pos": Vector3(2.858, 0, -1.873), "mira": 0.0, "escala": 1.05},
	},
	"ed": {
		&"oficina": {"pos": Vector3(-1.15, 0, -1.75), "mira": 14.0},
		&"oficina2": {"pos": Vector3(0.5, 0, 0.1), "mira": -10.0},
		&"corredor_e": {"pos": Vector3(0, 0, -3.8), "mira": 0.0},
		&"porta_e": {"pos": Vector3(-2.98, 0, -1.962), "mira": 6.0},
	},
	"coruja": {
		&"deposito": {"pos": Vector3(-0.62, 0, -2.45), "mira": -3.0},
		&"deposito2": {"pos": Vector3(-0.35, 0, -0.35), "mira": 4.0},
		&"porta_e": {"pos": Vector3(-3.5, 0, -2.42), "mira": 2.0, "escala": 0.95},
		&"porta_d": {"pos": Vector3(3.5, 0, -2.42), "mira": -2.0, "escala": 0.95},
	},
}

const SALAS_DAS_PORTAS := [&"porta_e", &"porta_d", &"grade", &"apagao"]


## Sala onde fica um lugar.
static func sala(lugar: StringName) -> StringName:
	if lugar in SALAS_DAS_PORTAS:
		return &"escritorio"
	return Turno.sala_de(lugar)


## Põe o boneco no lugar, virado para onde deve. `camera` é usada por quem encara o jogador.
static func por(b: Animatronico, id: String, lugar: StringName, no_sala: Node3D, camera: Vector3) -> void:
	var d: Dictionary = LUGARES[id][lugar]
	b.global_position = no_sala.to_global(d.pos)
	b.scale = Vector3.ONE * float(d.get("escala", 1.0))
	if d.has("mira"):
		var v := camera - b.global_position
		b.rotation = Vector3(0, atan2(v.x, v.z) + deg_to_rad(d.mira), 0)
	else:
		b.rotation = Vector3(0, deg_to_rad(d.giro), 0)
