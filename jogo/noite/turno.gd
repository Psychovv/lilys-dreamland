class_name Turno
extends Node
## Regras de uma noite: relógio, energia, portas e quem está onde.
## Não sabe nada de imagem nem de som, então dá para testar sem abrir o jogo.

signal hora_mudou(hora: int)
signal energia_acabou
signal alguem_moveu(id: String, de: StringName, para: StringName)
signal ed_correu
signal ed_bateu
signal coruja_saiu(lado: String)
signal coruja_arrastou(lugar: StringName)
signal coruja_arranhou(lado: String)
signal atacado(id: String)
signal venceu

const HORAS := 6

@export var segundos_por_hora := 60.0
## Porcentagem de energia gasta por segundo para cada ponto de uso.
@export var gasto := 0.095

var numero := 1
var config: NoiteConfig
var tempo := 0.0
var hora := 0
var energia := 100.0
var portas := {"E": false, "D": false, "V": false}
var luz := ""              ## "", "E" ou "D"
var monitor := false
var sala: StringName = &"palco"
var ativo := false
var sem_energia := false
var ias: Array[IA] = []


func comecar(n: int) -> void:
	numero = n
	config = Elenco.noite(n)
	tempo = 0.0
	hora = 0
	energia = 100.0
	portas = {"E": false, "D": false, "V": false}
	luz = ""
	monitor = false
	sem_energia = false
	ias.clear()
	for ia: IA in get_children():
		ias.append(ia)
		ia.preparar(self, config.agressividade(ia.id), config.folga)
		if not ia.moveu.is_connected(_ao_mover):
			ia.moveu.connect(_ao_mover)
			ia.atacou.connect(_ao_atacar)
			if ia is IACorredor:
				ia.correu.connect(func(_i: IA) -> void: ed_correu.emit())
				ia.bateu.connect(_ao_bater)
			elif ia is IAEspreita:
				ia.saiu.connect(func(_i: IA, lado: String) -> void: coruja_saiu.emit(lado))
				ia.arrastou.connect(func(_i: IA, lugar: StringName) -> void: coruja_arrastou.emit(lugar))
				ia.arranhou.connect(_ao_arranhar)
	ativo = true


func _ao_mover(ia: IA, de: StringName, para: StringName) -> void:
	alguem_moveu.emit(ia.id, de, para)


func _ao_atacar(ia: IA) -> void:
	if ativo:
		ativo = false
		atacado.emit(ia.id)


func _ao_bater(ia: IA) -> void:
	energia = maxf(1.0, energia - (ia as IACorredor).custo_batida)
	ed_bateu.emit()


func _ao_arranhar(ia: IA, lado: String) -> void:
	energia = maxf(1.0, energia - (ia as IAEspreita).custo)
	coruja_arranhou.emit(lado)


func fechado(lado: String) -> bool:
	return portas[lado]


func alternar_porta(lado: String) -> void:
	if ativo and not sem_energia:
		portas[lado] = not portas[lado]


func alternar_luz(lado: String) -> void:
	if ativo and not sem_energia:
		luz = "" if luz == lado else lado


func abrir_monitor(valor: bool) -> void:
	if ativo and not sem_energia:
		monitor = valor
		if valor:
			luz = ""


func uso() -> int:
	return 1 + int(portas["E"]) + int(portas["D"]) + int(portas["V"]) + int(luz != "") + int(monitor)


## O jogador está vendo este lugar pela câmera?
func sendo_visto(lugar: StringName) -> bool:
	return monitor and sala_de(lugar) == sala


## A câmera desta sala está sem sinal? Só a imagem some: quem é segurado pela câmera continua segurado.
func sem_sinal(s: StringName) -> bool:
	return ias.any(func(i: IA) -> bool: return i is IAEspreita and i.atrapalha(s))


## Junta os estágios de uma mesma sala (duto e duto2, por exemplo).
static func sala_de(lugar: StringName) -> StringName:
	return StringName(String(lugar).rstrip("0123456789"))


## Portas, grade e corredores são estreitos: entra um de cada vez.
static func so_cabe_um(lugar: StringName) -> bool:
	return lugar in [&"porta_e", &"porta_d", &"grade", &"corredor_e", &"corredor_d"]


## Tem alguém neste lugar? Quem corre ocupa o corredor e a porta até o fim da corrida.
func ocupado(lugar: StringName) -> bool:
	for ia in ias:
		if ia.local() == lugar:
			return true
	return ias.any(func(i: IA) -> bool: return i is IACorredor and i.corrida > 0.0 and lugar in [i.porta(), StringName("corredor_" + i.lado.to_lower())])


func quem_esta(lugar: StringName) -> String:
	for ia in ias:
		if ia.local() == lugar:
			return ia.id
	return ""


func onde_esta(id: String) -> StringName:
	for ia in ias:
		if ia.id == id:
			return ia.local()
	return &""


func tique(delta: float) -> void:
	if not ativo:
		return
	tempo += delta
	var h := int(tempo / segundos_por_hora)
	if h != hora:
		hora = h
		hora_mudou.emit(h)
		if h >= HORAS:
			ativo = false
			venceu.emit()
			return
	if sem_energia:
		return
	energia -= gasto * config.gasto * uso() * delta
	if energia <= 0.0:
		energia = 0.0
		sem_energia = true
		portas = {"E": false, "D": false, "V": false}
		luz = ""
		monitor = false
		energia_acabou.emit()
		return
	for ia in ias:
		ia.tique(delta)
		if not ativo:
			return
