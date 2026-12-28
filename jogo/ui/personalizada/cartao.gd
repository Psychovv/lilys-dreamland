class_name Cartao
extends PanelContainer
## Um personagem na noite personalizada: o retrato e o nível dele, de 0 a 20.

signal mudou

const RETRATO := "res://ui/personalizada/retratos/%s.webp"
const FAIXAS := [[0, "Fora"], [5, "Fácil"], [10, "Médio"], [15, "Difícil"], [20, "Pesadelo"]] ## até que nível vai cada nome
const ESPERA := 0.4 ## segundos segurando o botão até começar a correr sozinho
const RITMO := 0.06

var id := ""
var nivel := 0
var _sentido := 0 ## botão que está sendo segurado
var _falta := 0.0

@onready var foto: TextureRect = $Lista/Foto
@onready var menos: Button = $Lista/Nivel/Menos
@onready var mais: Button = $Lista/Nivel/Mais


func _ready() -> void:
	for b: Array in [[menos, -1], [mais, 1]]:
		(b[0] as Button).button_down.connect(_segurar.bind(b[1]))
		(b[0] as Button).button_up.connect(_segurar.bind(0))


func montar(quem: String) -> void:
	id = quem
	foto.texture = load(RETRATO % id)
	($Lista/Nome as Nome).mostrar(Elenco.ficha(id))
	por(Estado.niveis[id])


func por(n: int) -> void:
	nivel = clampi(n, 0, Estado.NIVEL_MAXIMO)
	Estado.niveis[id] = nivel
	$Lista/Nivel/Numero.text = str(nivel)
	for f: Array in FAIXAS:
		if nivel <= f[0]:
			$Lista/Faixa.text = f[1]
			break
	# fora, fica quase apagado; quanto mais alto, mais vermelho
	var quanto := float(nivel) / Estado.NIVEL_MAXIMO
	foto.modulate = Color(0.22, 0.22, 0.26) if nivel == 0 else Color(1, 1, 1).lerp(Color(1.25, 0.5, 0.45), quanto * quanto)
	mudou.emit()


func _segurar(sentido: int) -> void:
	_sentido = sentido
	_falta = ESPERA
	if sentido != 0:
		_passo()


func _passo() -> void:
	var antes := nivel
	por(nivel + _sentido)
	if nivel != antes:
		Som.tocar("ui_passar", 0, -8, 0.85 + 0.02 * nivel)


func _process(delta: float) -> void:
	if _sentido == 0:
		return
	_falta -= delta
	if _falta <= 0.0:
		_falta = RITMO
		_passo()
