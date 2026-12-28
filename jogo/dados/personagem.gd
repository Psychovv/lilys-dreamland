class_name Personagem
extends Resource
## Ficha de um animatrônico. Edite os .tres em dados/personagens pelo inspetor.

@export var id := ""
@export var nome := ""
## Ninguém lembra o nome: aparece em caracteres quebrados (ui/nome.gd).
@export var nome_ilegivel := false
@export var animal := ""
## Noite em que aparece pela primeira vez e onde começa. Aparece nos extras.
@export var estreia := ""
@export_multiline var descricao := ""
## Aparece na tela de fim de turno quando ele te pega.
@export_multiline var dica := ""
@export var cena: PackedScene
## O barulho que entrega que é ele. Toca no botão "Ouvir" dos extras.
@export var som_marca: AudioStream
@export var som_susto: AudioStream
