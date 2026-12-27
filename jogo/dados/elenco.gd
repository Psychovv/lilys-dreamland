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
	return load("res://dados/noites/noite_%d.tres" % n)


static func ligacao(n: int) -> Ligacao:
	return load("res://dados/ligacoes/ligacao_%d.tres" % n)
