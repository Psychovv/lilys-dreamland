class_name Nome
extends Label
## O nome de um personagem. O de quem tem `nome_ilegivel` na ficha vira caracteres quebrados, que ficam trocando.

## Só letras que as fontes do jogo têm: outra viria da fonte do aparelho, com outra cara.
const LETRAS := "#%&@$§¥¤¢£¶ÆØÞß¿¦"
const TAMANHO := 6

var ficha: Personagem
var _falta := 0.0


static func texto(f: Personagem) -> String:
	return quebrado() if f.nome_ilegivel else f.nome


static func quebrado() -> String:
	var t := ""
	for i in TAMANHO:
		t += LETRAS[randi() % LETRAS.length()]
	return t


func mostrar(f: Personagem) -> void:
	ficha = f
	text = texto(f)


func _process(delta: float) -> void:
	if ficha == null or not ficha.nome_ilegivel:
		return
	_falta -= delta
	if _falta > 0.0:
		return
	# às vezes dispara, às vezes trava num só; com menos flashes, troca devagar
	_falta = 1.2 if Estado.menos_flashes else (randf_range(0.05, 0.12) if randf() < 0.75 else randf_range(0.4, 1.1))
	if randf() < 0.3:
		text = quebrado()
	else:
		text[randi() % text.length()] = LETRAS[randi() % LETRAS.length()]
