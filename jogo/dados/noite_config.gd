class_name NoiteConfig
extends Resource
## Dificuldade de uma noite. Agressividade vai de 0 (parado) a 20 (anda sempre que pode).
## -10 deixa o personagem fora da noite.

@export_range(-10, 20) var lily := 0.0
@export_range(-10, 20) var lola := 0.0
@export_range(-10, 20) var kiki := 0.0
@export_range(-10, 20) var ed := 0.0
@export_range(-10, 20) var cao := 0.0
## 0 = fica só olhando, sem sair do depósito.
@export_range(-10, 20) var coruja := 0.0
## Segundos antes de alguém se mexer.
@export var folga := 0.0
## Recados que aparecem no começo da noite.
@export var recados: PackedStringArray = []


func agressividade(id: String) -> float:
	return get(id)
