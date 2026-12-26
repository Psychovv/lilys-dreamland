class_name Elenco
## Lista dos personagens, na ordem em que aparecem na tela de personagens.

const ORDEM: Array[String] = ["lily", "lola", "kiki", "ed", "cao"]


static func ficha(id: String) -> Personagem:
	return load("res://dados/personagens/%s.tres" % id)


static func noite(n: int) -> NoiteConfig:
	return load("res://dados/noites/noite_%d.tres" % n)
