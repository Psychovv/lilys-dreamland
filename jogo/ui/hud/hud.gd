class_name Hud
extends CanvasLayer
## Interface da noite: energia, relógio, botões, mapa, recados e pausa.
## Funciona com o celular deitado ou em pé (veja _arrumar).

signal porta(lado: String)
signal luz(lado: String)
signal monitor
signal sala(id: StringName)
signal sair

var turno: Turno
var _fila: PackedStringArray = []
var _tempo_legenda := 0.0
var _letras := 0.0
var _apagado := false

@onready var energia: Label = $Raiz/Energia
@onready var uso: Control = $Raiz/Uso
@onready var hora: Label = $Raiz/Hora
@onready var noite: Label = $Raiz/Noite
@onready var nome_sala: Label = $Raiz/NomeSala
@onready var rec: Label = $Raiz/Rec
@onready var recado: Label = $Raiz/Recado
@onready var mapa: Mapa = $Raiz/Mapa
@onready var barra: BarraMonitor = $Raiz/Barra
@onready var grade: BotaoPainel = $Raiz/Grade
@onready var botoes := {"pE": $Raiz/PortaE, "lE": $Raiz/LuzE, "pD": $Raiz/PortaD, "lD": $Raiz/LuzD}
@onready var pausa: Control = $Pausa


func _ready() -> void:
	botoes.pE.pressed.connect(func() -> void: porta.emit("E"))
	botoes.pD.pressed.connect(func() -> void: porta.emit("D"))
	botoes.lE.pressed.connect(func() -> void: luz.emit("E"))
	botoes.lD.pressed.connect(func() -> void: luz.emit("D"))
	grade.pressed.connect(func() -> void: porta.emit("V"))
	barra.pressed.connect(monitor.emit)
	mapa.escolheu.connect(sala.emit)
	uso.draw.connect(_desenhar_uso)
	$Raiz/Pausar.pressed.connect(pausar)
	$Pausa/Centro/Painel/Lista/Continuar.pressed.connect(pausar)
	$Pausa/Centro/Painel/Lista/Sair.pressed.connect(sair.emit)
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()


func comecar(t: Turno) -> void:
	turno = t
	noite.text = "Noite %d" % t.numero
	atualizar()


func _arrumar() -> void:
	var t := Tela.area()
	var m := 22.0
	# folga para câmera frontal e cantos arredondados do celular
	var s := DisplayServer.get_display_safe_area()
	var j := Vector2(DisplayServer.screen_get_size())
	var esq := m
	var topo := m
	if OS.has_feature("mobile") and j.x > 0.0:
		esq = maxf(m, s.position.x / j.x * t.x + 8.0)
		topo = maxf(m, s.position.y / j.y * t.y + 8.0)
	energia.position = Vector2(esq, topo)
	uso.position = Vector2(esq, topo + 40)
	uso.size = Vector2(230, 30)
	_por(hora, Vector2(t.x - esq - 220, topo - 8), Vector2(220, 54))
	_por(noite, Vector2(t.x - esq - 220, topo + 42), Vector2(220, 34))
	_por(nome_sala, Vector2(t.x - esq - 420, topo + 78), Vector2(420, 34))
	_por(rec, Vector2(t.x / 2 - 60, topo), Vector2(120, 34))
	if Tela.em_pe:
		var b := Vector2((t.x - 2 * m - 3 * 12) / 4.0, 138)
		var y := t.y - m - 92 - 14 - b.y
		_por(barra, Vector2(m, t.y - m - 92), Vector2(t.x - 2 * m, 92))
		_por(botoes.pE, Vector2(m, y), b)
		_por(botoes.lE, Vector2(m + b.x + 12, y), b)
		_por(botoes.lD, Vector2(m + (b.x + 12) * 2, y), b)
		_por(botoes.pD, Vector2(m + (b.x + 12) * 3, y), b)
		_por(grade, Vector2(t.x / 2 - 90, y - 12 - 116), Vector2(180, 116))
		_por(mapa, Vector2(m + 10, t.y - m - 92 - 30 - (t.x - 2 * m) * 0.66), Vector2(t.x - 2 * m - 20, (t.x - 2 * m) * 0.66))
		_por(recado, Vector2(m, topo + 130), Vector2(t.x - 2 * m, 120))
		_por($Raiz/Pausar, Vector2(t.x / 2 - 32, topo + 38), Vector2(64, 56))
	else:
		var b := Vector2(112, 118)
		var y := t.y * 0.40
		_por(botoes.pE, Vector2(esq, y), b)
		_por(botoes.lE, Vector2(esq, y + b.y + 12), b)
		_por(botoes.pD, Vector2(t.x - esq - b.x, y), b)
		_por(botoes.lD, Vector2(t.x - esq - b.x, y + b.y + 12), b)
		_por(grade, Vector2(t.x / 2 - 260 - 16 - 128, t.y - m - 96), Vector2(128, 96))
		var l := minf(430.0, t.x * 0.40)
		_por(mapa, Vector2(t.x - esq - l, t.y - m - l * 0.70), Vector2(l, l * 0.70))
		if mapa.visible:
			# com o monitor aberto, a barra e os recados saem de baixo do mapa
			_por(barra, Vector2(esq, t.y - m - 66), Vector2(t.x - 2 * esq - l - 24, 66))
			_por(recado, Vector2(esq, t.y - m - 66 - 112), Vector2(t.x - 2 * esq - l - 24, 96))
		else:
			_por(barra, Vector2(t.x / 2 - 260, t.y - m - 66), Vector2(520, 66))
			_por(recado, Vector2(t.x / 2 - 330, t.y - m - 66 - 112), Vector2(660, 96))
		_por($Raiz/Pausar, Vector2(esq, topo + 78), Vector2(56, 48))


func _por(c: Control, p: Vector2, s: Vector2) -> void:
	c.position = p
	c.size = s


func atualizar() -> void:
	if turno == null or _apagado:
		return
	var no_monitor := turno.monitor
	for b: String in botoes:
		botoes[b].visible = not no_monitor
	botoes.pE.ligado = turno.fechado("E")
	botoes.pD.ligado = turno.fechado("D")
	botoes.lE.ligado = turno.luz == "E"
	botoes.lD.ligado = turno.luz == "D"
	grade.ligado = turno.fechado("V")
	grade.visible = not no_monitor
	if mapa.visible != no_monitor:
		mapa.visible = no_monitor
		_arrumar()
	mapa.atual = turno.sala
	nome_sala.visible = no_monitor
	nome_sala.text = "CAM %d  %s" % [Mapa.SALAS[turno.sala][0], {&"corredor_e": "Corredor esquerdo", &"corredor_d": "Corredor direito"}.get(turno.sala, Mapa.SALAS[turno.sala][1])]
	barra.aberto = no_monitor
	hora.text = "%dh" % turno.hora
	uso.queue_redraw()


## Sem energia: some tudo, menos a pausa.
func apagar() -> void:
	_apagado = true
	recado.text = ""
	for c: Control in $Raiz.get_children():
		c.visible = c == $Raiz/Pausar


func recados(lista: PackedStringArray) -> void:
	_fila = lista.duplicate()
	_tempo_legenda = 0.8


func legenda(texto: String, tempo: float) -> void:
	recado.text = texto
	recado.visible_characters = -1
	_letras = -1.0
	_tempo_legenda = tempo


func _process(delta: float) -> void:
	if turno == null or _apagado or not visible:
		return
	energia.text = "Energia %d%%" % ceili(turno.energia)
	energia.modulate = Color(1, 0.4, 0.35) if turno.energia < 20.0 else Color.WHITE
	rec.visible = turno.monitor and fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.7
	uso.queue_redraw()
	if _letras >= 0.0 and recado.text != "":
		_letras += delta * 34.0
		recado.visible_characters = int(_letras)
	_tempo_legenda -= delta
	if _tempo_legenda <= 0.0:
		if _fila.is_empty():
			recado.text = ""
		else:
			recado.text = _fila[0]
			_fila.remove_at(0)
			_letras = 0.0
			recado.visible_characters = 0
			_tempo_legenda = 2.6 + recado.text.length() * 0.062


func _desenhar_uso() -> void:
	if turno == null:
		return
	var f: Font = preload("res://ui/fontes/ShareTechMono.ttf")
	uso.draw_string(f, Vector2(0, 22), "Uso", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.93, 0.87, 0.8))
	for i in 5:
		var c := Color(0.35, 0.8, 0.35) if i < 2 else (Color(0.95, 0.75, 0.2) if i < 3 else Color(0.93, 0.22, 0.2))
		uso.draw_rect(Rect2(58 + i * 19, 3, 14, 23), c if i < turno.uso() else Color(1, 1, 1, 0.13))


func pausar() -> void:
	get_tree().paused = not get_tree().paused
	pausa.visible = get_tree().paused
	if pausa.visible:
		$Pausa/Centro/Painel/Lista/Continuar.grab_focus()


func _notification(o: int) -> void:
	if (o == NOTIFICATION_APPLICATION_PAUSED or o == NOTIFICATION_WM_GO_BACK_REQUEST) and is_inside_tree() and visible and not get_tree().paused:
		pausar()


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused and ev.is_action_pressed("pausar"):
		pausar()
