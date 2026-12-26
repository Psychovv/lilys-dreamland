class_name Resultado
extends Control
## Tela de fim: "6h" quando sobrevive, "Fim do turno" quando é pego.

static var venceu := true
static var noite := 1
static var hora := 6
static var energia := 0
static var quem := ""
static var no_escuro := false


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
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()
	botoes.modulate.a = 0.0
	texto.modulate.a = 0.0
	if venceu:
		await _seis_horas()
	else:
		$Fundo.material.set_shader_parameter("quanto", 0.16)
		Som.laco("chiado_camera", -26, 1.0)
		titulo.text = "Fim do turno"
		var f := Elenco.ficha(quem)
		if no_escuro:
			texto.text = "A energia acabou às %s. A Lily veio cantando." % _h(hora)
		else:
			texto.text = "%s te pegou %s.\n%s" % [{"cao": "O cachorro", "coruja": "A coruja"}.get(quem, f.nome), _as(hora), f.dica]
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
	if noite >= Estado.TOTAL_NOITES:
		texto.text = "Você sobreviveu às cinco noites.\nA Lily disse que vai sentir sua falta."
		$Centro/Lista/Botoes/Principal.text = "Jogar a noite 5 de novo"
	else:
		texto.text = "Você sobreviveu à noite %d. Sobraram %d%% de energia." % [noite, energia]
		$Centro/Lista/Botoes/Principal.text = "Ir para a noite %d" % (noite + 1)
	await get_tree().create_timer(0.8).timeout


func _principal() -> void:
	Som.tocar("ui_ok")
	Estado.noite_escolhida = mini(noite + (1 if venceu else 0), Estado.TOTAL_NOITES)
	Tela.ir("res://noite/noite.tscn")


func _arrumar() -> void:
	texto.custom_minimum_size.x = minf(Tela.area().x - 60.0, 760.0)
	titulo.add_theme_font_size_override("font_size", 78 if Tela.em_pe and not venceu else (150 if venceu else 104))
	(botoes as BoxContainer).vertical = Tela.em_pe
