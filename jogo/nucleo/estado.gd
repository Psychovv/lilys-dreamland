extends Node
## Progresso e opções do jogador, salvos em user://progresso.cfg.

const ARQUIVO := "user://progresso.cfg"
const TOTAL_NOITES := 5
const PERSONALIZADA := TOTAL_NOITES + 1 ## número da noite em que o jogador escolhe os níveis
const NIVEL_MAXIMO := 20

var noite_atual := 1       ## noite que o "Continuar" abre
var noite_escolhida := 1   ## noite que vai começar agora
var venceu_tudo := false   ## passou da noite 5: libera a noite personalizada e os extras
var niveis := NoiteConfig.NOITE_5.duplicate() ## os da noite personalizada, 0 a 20
## Os da noite personalizada que estão ligados.
var desafios := {"bateria": false, "fiacao": false, "alto_falante": false}
var recorde := -1          ## maior soma de níveis vencida na noite personalizada. -1: nenhuma
var volume := 0.8
var sensibilidade := 1.0
var menos_flashes := false
var barra_com_mouse := true ## subir o mouse pela barra abre as câmeras ou vira, sem clicar


func _ready() -> void:
	carregar()


func carregar() -> void:
	var c := ConfigFile.new()
	if c.load(ARQUIVO) != OK:
		return
	noite_atual = clampi(c.get_value("jogo", "noite", 1), 1, TOTAL_NOITES)
	venceu_tudo = c.get_value("jogo", "venceu_tudo", false)
	for id: String in niveis:
		niveis[id] = clampi(c.get_value("personalizada", id, niveis[id]), 0, NIVEL_MAXIMO)
	for d: String in desafios:
		desafios[d] = c.get_value("desafios", d, false)
	recorde = c.get_value("personalizada", "recorde", -1)
	volume = c.get_value("opcoes", "volume", 0.8)
	sensibilidade = c.get_value("opcoes", "sensibilidade", 1.0)
	menos_flashes = c.get_value("opcoes", "menos_flashes", false)
	barra_com_mouse = c.get_value("opcoes", "barra_com_mouse", true)


func salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("jogo", "noite", noite_atual)
	c.set_value("jogo", "venceu_tudo", venceu_tudo)
	for id: String in niveis:
		c.set_value("personalizada", id, niveis[id])
	for d: String in desafios:
		c.set_value("desafios", d, desafios[d])
	c.set_value("personalizada", "recorde", recorde)
	c.set_value("opcoes", "volume", volume)
	c.set_value("opcoes", "sensibilidade", sensibilidade)
	c.set_value("opcoes", "menos_flashes", menos_flashes)
	c.set_value("opcoes", "barra_com_mouse", barra_com_mouse)
	c.save(ARQUIVO)


func venceu_noite(n: int) -> void:
	if n == PERSONALIZADA:
		recorde = maxi(recorde, soma_niveis())
	elif n == TOTAL_NOITES:
		venceu_tudo = true
	else:
		noite_atual = maxi(noite_atual, n + 1)
	salvar()


func soma_niveis() -> int:
	return niveis.values().reduce(func(a: int, b: int) -> int: return a + b, 0)


static func nome_noite(n: int) -> String:
	return "Noite personalizada" if n == PERSONALIZADA else "Noite %d" % n
