extends Node
## Progresso e opções do jogador, salvos em user://progresso.cfg.

const ARQUIVO := "user://progresso.cfg"
const TOTAL_NOITES := 5

var noite_atual := 1       ## noite que o "Continuar" abre
var noite_escolhida := 1   ## noite que vai começar agora
var venceu_tudo := false
var volume := 0.8
var sensibilidade := 1.0
var menos_flashes := false


func _ready() -> void:
	carregar()


func carregar() -> void:
	var c := ConfigFile.new()
	if c.load(ARQUIVO) != OK:
		return
	noite_atual = clampi(c.get_value("jogo", "noite", 1), 1, TOTAL_NOITES)
	venceu_tudo = c.get_value("jogo", "venceu_tudo", false)
	volume = c.get_value("opcoes", "volume", 0.8)
	sensibilidade = c.get_value("opcoes", "sensibilidade", 1.0)
	menos_flashes = c.get_value("opcoes", "menos_flashes", false)


func salvar() -> void:
	var c := ConfigFile.new()
	c.set_value("jogo", "noite", noite_atual)
	c.set_value("jogo", "venceu_tudo", venceu_tudo)
	c.set_value("opcoes", "volume", volume)
	c.set_value("opcoes", "sensibilidade", sensibilidade)
	c.set_value("opcoes", "menos_flashes", menos_flashes)
	c.save(ARQUIVO)


func venceu_noite(n: int) -> void:
	if n >= TOTAL_NOITES:
		venceu_tudo = true
	else:
		noite_atual = maxi(noite_atual, n + 1)
	salvar()
