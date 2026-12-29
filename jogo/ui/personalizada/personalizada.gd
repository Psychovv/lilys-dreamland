extends Control
## Noite personalizada: o jogador escolhe o nível de cada um, de 0 a 20. Só aparece no menu para quem passou da noite 5.

const CARTAO := preload("res://ui/personalizada/cartao.tscn")
## Atalhos: um número só vale para todos.
const PRONTOS := {
	"Zerar": 0, "Noite 5": NoiteConfig.NOITE_5, "Todos no 10": 10, "Todos no 20": 20}

var cartoes: Array[Cartao] = []

@onready var grade: GridContainer = $Margem/Lista/Grade
@onready var prontos: BoxContainer = $Margem/Lista/Prontos
@onready var desafios: BoxContainer = $Margem/Lista/Desafios
@onready var soma: Label = $Margem/Lista/Soma
@onready var botoes: BoxContainer = $Margem/Lista/Botoes


func _ready() -> void:
	for id in Elenco.ORDEM:
		var c: Cartao = CARTAO.instantiate()
		grade.add_child(c)
		c.montar(id)
		c.mudou.connect(_somar)
		cartoes.append(c)
	for nome: String in PRONTOS:
		var b := Button.new()
		b.text = nome
		b.name = nome.replace(" ", "")
		b.custom_minimum_size.y = 58
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 22)
		b.pressed.connect(_usar.bind(PRONTOS[nome]))
		prontos.add_child(b)
	for d: String in NoiteConfig.DESAFIOS:
		var b := Button.new()
		b.name = d
		b.tooltip_text = NoiteConfig.DESAFIOS[d][1]
		b.custom_minimum_size.y = 58
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_alternar.bind(d))
		desafios.add_child(b)
		_escrever(d)
	botoes.get_node("Comecar").pressed.connect(_comecar)
	botoes.get_node("Voltar").pressed.connect(_voltar)
	Tela.formato_mudou.connect(_arrumar)
	_arrumar()
	_somar()
	Som.laco("menu", -12, 1.0)
	botoes.get_node("Comecar").grab_focus()


func _exit_tree() -> void:
	Estado.salvar()
	Som.parar_tudo()


func _arrumar() -> void:
	var t := Tela.area()
	desafios.vertical = Tela.em_pe
	grade.columns = 3 if Tela.em_pe else 6
	# no celular comprido os cartões não esticam até as pontas
	var lado := 22.0 if Tela.em_pe else maxf(40.0, (t.x - 1360.0) * 0.5)
	for m: String in ["margin_left", "margin_right"]:
		$Margem.add_theme_constant_override(m, int(lado))


func _usar(niveis: Variant) -> void:
	Som.tocar("ui_ok")
	for c in cartoes:
		c.por(niveis if niveis is int else niveis[c.id])


func _alternar(d: String) -> void:
	Som.tocar("ui_ok")
	Estado.desafios[d] = not Estado.desafios[d]
	_escrever(d)


func _escrever(d: String) -> void:
	var b: Button = desafios.get_node(d)
	var ligado: bool = Estado.desafios[d]
	b.text = "%s: %s" % [NoiteConfig.DESAFIOS[d][0], "ligado" if ligado else "desligado"]
	b.modulate = Color(1.0, 0.78, 0.45) if ligado else Color.WHITE


func _somar() -> void:
	soma.text = "Dificuldade %d de %d" % [Estado.soma_niveis(), Estado.NIVEL_MAXIMO * Estado.niveis.size()]
	if Estado.recorde >= 0:
		soma.text += "   ·   recorde %d" % Estado.recorde


func _comecar() -> void:
	Som.tocar("ui_ok")
	Estado.noite_escolhida = Estado.PERSONALIZADA
	Tela.ir("res://noite/noite.tscn")


func _voltar() -> void:
	Som.tocar("ui_ok")
	Tela.ir("res://ui/menu/menu.tscn")


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		_voltar()
