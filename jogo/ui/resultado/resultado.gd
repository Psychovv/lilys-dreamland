class_name Resultado
extends Control
## Tela de fim: "6h" quando sobrevive, "Fim do turno" quando é pego.

## A carta que aparece depois das 6h: imagem, música e o pedaço que interessa quando a tela está em pé.
const CARTAS := {
	Estado.TOTAL_NOITES: ["res://ui/resultado/carta.webp", "carta", Rect2(110, 0, 1540, 941)],
	Estado.PERSONALIZADA: ["res://ui/resultado/desligamento.webp", "desligamento", Rect2(560, 0, 850, 941)],
}

signal _carta_lida

static var venceu := true
static var noite := 1
static var hora := 6
static var energia := 0
static var quem := ""
static var no_escuro := false

var _papel: TextureRect ## a carta na tela; null quando não há
var _pode_fechar := false


static func guardar(v: bool, t: Turno, id: String) -> void:
	venceu = v
	noite = t.numero
	hora = t.hora
	energia = ceili(t.energia)
	quem = id
	no_escuro = t.sem_energia


@onready var titulo: Label = $Centro/Lista/Titulo
@onready var texto: Label = $Centro/Lista/Texto
@onready var botoes: Control = $Centro/Lista/Botoes


func _ready() -> void:
	$Centro/Lista/Botoes/Principal.pressed.connect(_principal)
	$Centro/Lista/Botoes/Menu.pressed.connect(func() -> void: Tela.ir("res://ui/menu/menu.tscn"))
	$Centro/Lista/Botoes/Niveis.pressed.connect(func() -> void: Tela.ir("res://ui/personalizada/personalizada.tscn"))
	$Centro/Lista/Botoes/Niveis.visible = noite == Estado.PERSONALIZADA
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()
	botoes.modulate.a = 0.0
	texto.modulate.a = 0.0
	if venceu:
		await _seis_horas()
		if CARTAS.has(noite):
			await _mostrar_carta()
	else:
		$Fundo.material.set_shader_parameter("quanto", 0.16)
		Som.laco("chiado_camera", -26, 1.0)
		titulo.text = "Fim do turno"
		var f := Elenco.ficha(quem)
		if no_escuro:
			texto.text = "A energia acabou às %s. A Lily veio cantando." % _h(hora)
		else:
			texto.text = "%s te pegou %s.\n%s" % [Nome.texto(f), _as(hora), f.dica]
		$Centro/Lista/Botoes/Principal.text = "Tentar de novo"
	var t := create_tween()
	t.tween_property(texto, "modulate:a", 1.0, 0.6)
	t.tween_property(botoes, "modulate:a", 1.0, 0.4)
	$Centro/Lista/Botoes/Principal.grab_focus()


func _exit_tree() -> void:
	Som.parar_tudo()


static func _h(h: int) -> String:
	return "%dh" % h


static func _as(h: int) -> String:
	return ("à %dh" if h == 1 else "às %dh") % h


func _seis_horas() -> void:
	$Fundo.material.set_shader_parameter("quanto", 0.05)
	titulo.theme_type_variation = &"Relogio"
	titulo.add_theme_font_size_override("font_size", 150)
	titulo.text = "5h"
	await get_tree().create_timer(1.1).timeout
	Som.tocar("seis_horas", 0, 0)
	var t := create_tween()
	t.tween_property(titulo, "modulate:a", 0.0, 0.5)
	t.tween_callback(func() -> void: titulo.text = "6h")
	t.tween_property(titulo, "modulate:a", 1.0, 0.8)
	await t.finished
	if noite == Estado.PERSONALIZADA:
		var soma := Estado.soma_niveis()
		var maximo := Estado.NIVEL_MAXIMO * Estado.niveis.size()
		texto.text = "Você sobreviveu à noite personalizada, com dificuldade %d de %d." % [soma, maximo]
		if soma == maximo:
			texto.text = "Todos no 20, e você ainda está aqui.\nNem a Lily acreditou."
		$Centro/Lista/Botoes/Principal.text = "Jogar de novo"
	elif noite == Estado.TOTAL_NOITES:
		texto.text = "Você sobreviveu às cinco noites. A Lily disse que vai sentir sua falta.\nNo menu: Noite personalizada e Extras."
		$Centro/Lista/Botoes/Principal.text = "Jogar a noite 5 de novo"
	else:
		texto.text = "Você sobreviveu à noite %d. Sobraram %d%% de energia." % [noite, energia]
		$Centro/Lista/Botoes/Principal.text = "Ir para a noite %d" % (noite + 1)
	await get_tree().create_timer(0.8).timeout


## Cobre a tela com a carta até o jogador tocar ou apertar Enter.
func _mostrar_carta() -> void:
	var dados: Array = CARTAS[noite]
	var carta := ColorRect.new()
	carta.name = "Carta"
	carta.color = Color.BLACK
	carta.set_anchors_preset(Control.PRESET_FULL_RECT)
	carta.modulate.a = 0.0
	carta.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_fechar_carta())
	_papel = TextureRect.new()
	_papel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_papel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_papel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_papel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var recorte := AtlasTexture.new()
	recorte.atlas = load(dados[0])
	_papel.texture = recorte
	carta.add_child(_papel)
	var aviso := Label.new()
	aviso.text = "Toque para continuar"
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aviso.offset_bottom = -18.0
	aviso.modulate.a = 0.0
	carta.add_child(aviso)
	add_child(carta)
	_arrumar()
	var musica := Som.tocar(dados[1])
	var t := create_tween()
	t.tween_property(carta, "modulate:a", 1.0, 1.2)
	t.tween_interval(1.3) # sem isto, um toque dado sem querer pula a carta
	t.tween_callback(func() -> void: _pode_fechar = true)
	t.tween_property(aviso, "modulate:a", 0.7, 0.6)
	await _carta_lida
	t.kill()
	Som.tocar("ui_ok")
	_papel = null
	t = create_tween().set_parallel()
	t.tween_property(carta, "modulate:a", 0.0, 0.6)
	if is_instance_valid(musica):
		t.tween_property(musica, "volume_db", -60.0, 0.6)
	await t.finished
	if is_instance_valid(musica):
		musica.queue_free()
	carta.queue_free()


func _fechar_carta() -> void:
	if _pode_fechar:
		_pode_fechar = false
		_carta_lida.emit()


func _unhandled_input(e: InputEvent) -> void:
	if _pode_fechar and (e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		_fechar_carta()


func _principal() -> void:
	Som.tocar("ui_ok")
	Estado.noite_escolhida = noite + 1 if venceu and noite < Estado.TOTAL_NOITES else noite
	Tela.ir("res://noite/noite.tscn")


func _arrumar() -> void:
	texto.custom_minimum_size.x = minf(Tela.area().x - 60.0, 760.0)
	titulo.add_theme_font_size_override("font_size", 78 if Tela.em_pe and not venceu else (150 if venceu else 104))
	(botoes as BoxContainer).vertical = Tela.em_pe
	if _papel:
		var recorte: AtlasTexture = _papel.texture
		recorte.region = CARTAS[noite][2] if Tela.em_pe else Rect2(Vector2.ZERO, recorte.atlas.get_size())
