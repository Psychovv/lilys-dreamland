class_name Elenco
## Lista dos personagens, na ordem usada pelo menu e pelas noites.

const ORDEM: Array[String] = ["lily", "lola", "kiki", "ed", "cao", "coruja"]


static var _fichas := {}


## Fica guardada na memória, para a troca de telas não recarregar modelos e texturas.
static func ficha(id: String) -> Personagem:
	if not _fichas.has(id):
		_fichas[id] = load("res://dados/personagens/%s.tres" % id)
	return _fichas[id]


static func noite(n: int) -> NoiteConfig:
	if n == Estado.PERSONALIZADA:
		return NoiteConfig.dos_niveis(Estado.niveis, Estado.desafios)
	return load("res://dados/noites/noite_%d.tres" % n)


## A noite personalizada não tem ligação: devolve null.
static func ligacao(n: int) -> Ligacao:
	if n == Estado.PERSONALIZADA:
		return null
	return load("res://dados/ligacoes/ligacao_%d.tres" % n)
