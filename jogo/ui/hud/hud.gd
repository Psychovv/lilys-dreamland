class_name Hud
extends CanvasLayer
## Interface da noite: energia, relógio, botões, mapa, recados e pausa.
## Funciona com o celular deitado ou em pé (veja _arrumar).

signal porta(lado: String)
signal luz(lado: String)
signal monitor
signal sala(id: StringName)
signal desligar
signal virar
signal audio
signal disjuntor
signal sair

var turno: Turno
var _fila: PackedStringArray = []
var _tempo_recado := 0.0
var _fala := "" ## legenda da ligação
var _em_chamada := false
var _letras := 0.0
var _apagado := false
var _vira := 0.0 ## -1 a 1: para onde a câmera está virada

var _mouse := Vector2.INF ## onde o mouse estava no último movimento

@onready var energia: Label = $Raiz/Energia
@onready var uso: Control = $Raiz/Uso
@onready var hora: Label = $Raiz/Hora
@onready var noite: Label = $Raiz/Noite
@onready var nome_sala: Label = $Raiz/NomeSala
@onready var rec: Label = $Raiz/Rec
@onready var vira: Control = $Raiz/Vira
@onready var recado: Label = $Raiz/Recado
@onready var mapa: Mapa = $Raiz/Mapa
@onready var barra: BarraMonitor = $Raiz/Barra
@onready var grade: BotaoPainel = $Raiz/Grade
@onready var costas: BarraMonitor = $Raiz/Costas ## virar para o vidro de trás
@onready var chave: BotaoPainel = $Raiz/Disjuntor
@onready var som: BotaoPainel = $Raiz/Audio
@onready var ar: Label = $Raiz/Ar
@onready var botoes := {"pE": $Raiz/PortaE, "lE": $Raiz/LuzE, "pD": $Raiz/PortaD, "lD": $Raiz/LuzD}
@onready var pausa: Control = $Pausa


func _ready() -> void:
	botoes.pE.pressed.connect(func() -> void: porta.emit("E"))
	botoes.pD.pressed.connect(func() -> void: porta.emit("D"))
	botoes.lE.pressed.connect(func() -> void: luz.emit("E"))
	botoes.lD.pressed.connect(func() -> void: luz.emit("D"))
	grade.pressed.connect(func() -> void: porta.emit("V"))
	for b: Array in [[barra, monitor], [costas, virar]]:
		(b[0] as BarraMonitor).pressed.connect(func() -> void:
			if (b[0] as BarraMonitor).clique_vale():
				(b[1] as Signal).emit())
	som.pressed.connect(audio.emit)
	chave.pressed.connect(disjuntor.emit)
	mapa.escolheu.connect(sala.emit)
	uso.draw.connect(_desenhar_uso)
	vira.draw.connect(_desenhar_vira)
	$Raiz/Pausar.pressed.connect(pausar)
	$Raiz/Desligar.pressed.connect(desligar.emit)
	$Pausa/Centro/Painel/Lista/Continuar.pressed.connect(pausar)
	$Pausa/Centro/Painel/Lista/Sair.pressed.connect(sair.emit)
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()


func comecar(t: Turno) -> void:
	turno = t
	noite.text = "Personalizada" if t.numero == Estado.PERSONALIZADA else Estado.nome_noite(t.numero)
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
	ar.position = Vector2(esq + 178, topo + 42)
	_por(hora, Vector2(t.x - esq - 220, topo - 8), Vector2(220, 54))
	_por(noite, Vector2(t.x - esq - 220, topo + 42), Vector2(220, 34))
	_por(rec, Vector2(t.x / 2 - 60, topo), Vector2(120, 34))
	_por(vira, Vector2(t.x / 2 - 90, topo + (102 if Tela.em_pe else 40)), Vector2(180, 20))
	if Tela.em_pe:
		var b := Vector2((t.x - 2 * m - 3 * 12) / 4.0, 138)
		var y := t.y - m - 92 - 14 - b.y
		var meia := (t.x - 2 * m - 12) / 2.0
		_por(barra, Vector2(m, t.y - m - 92), Vector2(t.x - 2 * m if mapa.visible else meia, 92))
		_por(costas, Vector2(m + meia + 12, t.y - m - 92), Vector2(meia, 92))
		_por(botoes.pE, Vector2(m, y), b)
		_por(botoes.lE, Vector2(m + b.x + 12, y), b)
		_por(botoes.lD, Vector2(m + (b.x + 12) * 2, y), b)
		_por(botoes.pD, Vector2(m + (b.x + 12) * 3, y), b)
		_por(grade, Vector2(t.x / 2 - 90, y - 12 - 116), Vector2(180, 116))
		_por(mapa, Vector2(m + 10, t.y - m - 92 - 30 - (t.x - 2 * m) * Mapa.PROPORCAO), Vector2(t.x - 2 * m - 20, (t.x - 2 * m) * Mapa.PROPORCAO))
		_por(som, Vector2(t.x - m - 10 - 150, mapa.position.y - 112), Vector2(150, 104))
		_por(recado, Vector2(m, topo + 130), Vector2(t.x - 2 * m, 120))
		_por($Raiz/Pausar, Vector2(t.x / 2 - 32, topo + 38), Vector2(64, 56))
		_por($Raiz/Desligar, Vector2(esq, topo + 78), Vector2(210, 48))
	else:
		var b := Vector2(112, 118)
		var y := t.y * 0.40
		_por(botoes.pE, Vector2(esq, y), b)
		_por(botoes.lE, Vector2(esq, y + b.y + 12), b)
		_por(botoes.pD, Vector2(t.x - esq - b.x, y), b)
		_por(botoes.lD, Vector2(t.x - esq - b.x, y + b.y + 12), b)
		# a grade e as duas barras, lado a lado no meio
		var w := minf(480.0, (t.x - 2 * esq - 128 - 2 * 16) / 2.0)
		var x := t.x / 2 - (128 + 16 + w + 16 + w) / 2.0
		_por(grade, Vector2(x, t.y - m - 96), Vector2(128, 96))
		_por(costas, Vector2(x + 128 + 16 + w + 16, t.y - m - 66), Vector2(w, 66))
		var l := minf(500.0, t.x * 0.42)
		_por(mapa, Vector2(t.x - esq - l, t.y - m - l * Mapa.PROPORCAO), Vector2(l, l * Mapa.PROPORCAO))
		if mapa.visible:
			# com o monitor aberto, a barra e os recados saem de baixo do mapa
			_por(barra, Vector2(esq, t.y - m - 66), Vector2(t.x - 2 * esq - l - 24 - 144, 66))
			_por(som, Vector2(t.x - esq - l - 24 - 128, t.y - m - 96), Vector2(128, 96))
			_por(recado, Vector2(esq, t.y - m - 66 - 112), Vector2(t.x - 2 * esq - l - 24 - 144, 96))
		else:
			_por(barra, Vector2(x + 128 + 16, t.y - m - 66), Vector2(w, 66))
			_por(recado, Vector2(t.x / 2 - 330, t.y - m - 66 - 112), Vector2(660, 96))
		_por($Raiz/Pausar, Vector2(esq, topo + 78), Vector2(56, 48))
		_por($Raiz/Desligar, Vector2(esq + 68, topo + 78), Vector2(210, 48))
	_por(chave, grade.position, grade.size) # de costas, a grade dá lugar ao disjuntor
	_por($Raiz/SemSinal, Vector2(0, t.y * (0.24 if Tela.em_pe else 0.32)), Vector2(t.x, 60))
	_por(nome_sala, mapa.position - Vector2(0, 54), Vector2(mapa.size.x, 48))


func _por(c: Control, p: Vector2, s: Vector2) -> void:
	c.position = p
	c.size = s


func atualizar() -> void:
	if turno == null or _apagado:
		return
	var no_monitor := turno.monitor
	for b: String in botoes:
		botoes[b].visible = not no_monitor and not turno.costas
	botoes.pE.ligado = turno.fechado("E")
	botoes.pD.ligado = turno.fechado("D")
	botoes.lE.ligado = turno.luz == "E"
	botoes.lD.ligado = turno.luz == "D"
	grade.ligado = turno.fechado("V")
	grade.visible = not no_monitor and not turno.costas
	costas.visible = not no_monitor
	costas.aberto = turno.costas
	som.visible = no_monitor
	chave.visible = turno.costas
	chave.ligado = true
	chave.cor = Color(1.0, 0.25, 0.18) if turno.queda else Color(0.35, 0.8, 0.35)
	for b: Control in botoes.values() + [grade]:
		b.modulate = Color(0.45, 0.45, 0.5) if turno.queda else Color.WHITE
	if mapa.visible != no_monitor:
		mapa.visible = no_monitor
		_arrumar()
	mapa.atual = turno.sala
	nome_sala.visible = no_monitor
	vira.visible = no_monitor
	nome_sala.text = Mapa.SALAS[turno.sala][1]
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
	_tempo_recado = 0.8


## Começo e fim da ligação: mostra o botão de desligar e segura os recados.
func chamada(ativa: bool) -> void:
	_em_chamada = ativa
	$Raiz/Desligar.visible = ativa


## O que ela está dizendo agora.
func fala(texto: String) -> void:
	_fala = texto
	if _tempo_recado <= 0.0:
		_mostrar_fala()


func _mostrar_fala() -> void:
	recado.text = _fala
	recado.visible_characters = -1
	_letras = -1.0


## A lâmpada do botão acompanha a do corredor.
func fraca(lado: String, valor: bool) -> void:
	botoes["l" + lado].fraco = valor


func _process(delta: float) -> void:
	if turno == null or _apagado or not visible:
		return
	energia.text = "Energia %d%%" % ceili(turno.energia)
	energia.modulate = Color(1, 0.4, 0.35) if turno.energia < 20.0 else Color.WHITE
	rec.visible = turno.monitor and fmod(Time.get_ticks_msec() / 1000.0, 1.2) < 0.7
	uso.queue_redraw()
	som.carga = 1.0 - turno.recarga / turno.espera_do_audio()
	ar.visible = turno.ar < 97.0
	ar.text = "Ar %d%%" % ceili(turno.ar)
	ar.modulate = Color(1, 0.4, 0.35) if turno.ar < 45.0 else Color.WHITE
	if _letras >= 0.0 and recado.text != "":
		_letras += delta * 34.0
		recado.visible_characters = int(_letras)
	_tempo_recado -= delta
	if _tempo_recado <= 0.0:
		if _em_chamada:
			if recado.text != _fala:
				_mostrar_fala()
		elif _fila.is_empty():
			recado.text = ""
		else:
			recado.text = _fila[0]
			_fila.remove_at(0)
			_letras = 0.0
			recado.visible_characters = 0
			_tempo_recado = 2.6 + recado.text.length() * 0.062


func _desenhar_uso() -> void:
	if turno == null:
		return
	var f: Font = preload("res://ui/fontes/ShareTechMono.ttf")
	uso.draw_string(f, Vector2(0, 22), "Uso", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.93, 0.87, 0.8))
	for i in 5:
		var c := Color(0.35, 0.8, 0.35) if i < 2 else (Color(0.95, 0.75, 0.2) if i < 3 else Color(0.93, 0.22, 0.2))
		uso.draw_rect(Rect2(58 + i * 19, 3, 14, 23), c if i < turno.uso() else Color(1, 1, 1, 0.13))


## Aviso no lugar da imagem quando a câmera cai.
func sem_sinal(caiu: bool) -> void:
	$Raiz/SemSinal.visible = caiu and not _apagado and fmod(Time.get_ticks_msec() / 1000.0, 0.9) < 0.6


func mostrar_vira(v: float) -> void:
	if absf(v - _vira) > 0.002:
		_vira = v
		vira.queue_redraw()


## Régua com a posição da câmera. A seta apaga quando não dá para virar mais.
func _desenhar_vira() -> void:
	var c := Color(0.93, 0.87, 0.8)
	var m := vira.size / 2.0
	for l: float in [-1.0, 1.0]:
		var p := Vector2(m.x + l * m.x, m.y)
		vira.draw_colored_polygon([p, p + Vector2(-l * 11, -7), p + Vector2(-l * 11, 7)], Color(c, 0.18 if _vira * l > 0.97 else 0.75))
	var a := m.x - 22.0
	vira.draw_line(m - Vector2(a, 0), m + Vector2(a, 0), Color(c, 0.35), 2.0)
	for i in 5:
		var x := m.x + a * (i / 2.0 - 1.0)
		vira.draw_line(Vector2(x, m.y - 4), Vector2(x, m.y + 4), Color(c, 0.35), 2.0)
	vira.draw_rect(Rect2(m.x + a * _vira - 3, m.y - 8, 6, 16), c)


func pausar() -> void:
	get_tree().paused = not get_tree().paused
	pausa.visible = get_tree().paused
	if pausa.visible:
		$Pausa/Centro/Painel/Lista/Continuar.grab_focus()


func _notification(o: int) -> void:
	if (o == NOTIFICATION_APPLICATION_PAUSED or o == NOTIFICATION_WM_GO_BACK_REQUEST) and is_inside_tree() and visible and not get_tree().paused:
		pausar()


## Subir o mouse pela barra abre e fecha as câmeras, ou vira. O toque do celular não conta, nem quem está arrastando a câmera.
func _input(ev: InputEvent) -> void:
	if not ev is InputEventMouseMotion or ev.device == InputEvent.DEVICE_ID_EMULATION or turno == null:
		return
	var de := _mouse
	_mouse = ev.position
	if not Estado.barra_com_mouse or not visible or get_tree().paused or ev.button_mask or not de.is_finite():
		return
	for b: Array in [[barra, monitor], [costas, virar]]:
		var c: BarraMonitor = b[0]
		if c.is_visible_in_tree() and c.passar(de, ev.position):
			(b[1] as Signal).emit()
			return


func _unhandled_input(ev: InputEvent) -> void:
	if get_tree().paused and ev.is_action_pressed("pausar"):
		pausar()
