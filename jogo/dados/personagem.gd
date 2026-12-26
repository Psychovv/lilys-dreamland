class_name Personagem
extends Resource
## Ficha de um animatrônico. Edite os .tres em dados/personagens pelo inspetor.

@export var id := ""
@export var nome := ""
@export_multiline var descricao := ""
## Aparece na tela de fim de turno quando ele te pega.
@export_multiline var dica := ""
@export var cena: PackedScene
@export var som_susto: AudioStream
