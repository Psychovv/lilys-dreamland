class_name Turno
extends Node
## Regras de uma noite: relógio, energia, portas e quem está onde.
## Não sabe nada de imagem nem de som, então dá para testar sem abrir o jogo.

signal hora_mudou(hora: int)
signal energia_acabou
signal alguem_moveu(id: String, de: StringName, para: StringName)
signal ed_correu
signal ed_bateu
signal coruja_saiu
signal coruja_arrastou(lugar: StringName)
signal coruja_bateu(trincas: int)
signal audio_tocou(sala: StringName, atraiu: bool)
signal audio_falhou(sala: StringName)
signal ar_acabou
signal disjuntor_caiu
signal disjuntor_voltou
signal atacado(id: String)
signal venceu

const HORAS := 6

@export var segundos_por_hora := 60.0
## Porcentagem de energia gasta por segundo para cada ponto de uso.
@export var gasto := 0.095
## Energia que cada áudio gasta, e segundos até poder tocar outro.
@export var custo_audio := 1.0
@export var recarga_audio := 8.0
## Vezes seguidas que o áudio funciona na mesma sala. Depois falha, até tocar em outra.
@export var repeticoes := 2
## Segundos de grade fechada até faltar ar, e de grade aberta até ele voltar todo.
@export var folego := 22.0
@export var respiro := 16.0

var numero := 1
var config: NoiteConfig
var tempo := 0.0
var hora := 0
var energia := 100.0
var portas := {"E": false, "D": false, "V": false}
var luz := ""              ## "", "E" ou "D"
var monitor := false
var costas := false        ## virado para o vidro de trás
var recarga := 0.0         ## segundos até o áudio poder tocar de novo
var ar := 100.0
var sala: StringName = &"palco"
var ativo := false
var sem_energia := false
var ias: Array[IA] = []
var queda := false          ## o disjuntor caiu: portas, luzes e grade não respondem. As câmeras têm bateria
## O que o jogador fez, para o relatório do fim.
var contas := {"portas": 0, "audios": 0, "pancadas": 0, "quedas": 0}
var _quedas: Array[float] = [] ## segundos da noite em que o disjuntor cai
var _ultima_isca: StringName
var _seguidas := 0


func comecar(n: int) -> void:
	numero = n
	config = Elenco.noite(n)
	tempo = 0.0
	hora = 0
	energia = config.carga
	portas = {"E": false, "D": false, "V": false}
	luz = ""
	monitor = false
	costas = false
	recarga = 0.0
	ar = 100.0
	_ultima_isca = &""
	_seguidas = 0
	sem_energia = false
	queda = false
	for c: String in contas:
		contas[c] = 0
	_quedas.clear()
	for i in config.quedas: # uma em cada pedaço da noite, entre 1h e 5h30
		var pedaco := segundos_por_hora * 4.5 / config.quedas
		_quedas.append(segundos_por_hora + pedaco * (i + randf_range(0.1, 0.8)))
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
				ia.saiu.connect(func(_i: IA) -> void: coruja_saiu.emit())
				ia.arrastou.connect(func(_i: IA, lugar: StringName) -> void: coruja_arrastou.emit(lugar))
				ia.bateu.connect(func(_i: IA, trincas: int) -> void:
					contas.pancadas += 1
					coruja_bateu.emit(trincas))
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


func fechado(lado: String) -> bool:
	return portas[lado]


func alternar_porta(lado: String) -> void:
	if ativo and not sem_energia and not costas and not queda:
		portas[lado] = not portas[lado]
		contas.portas += int(portas[lado])


func alternar_luz(lado: String) -> void:
	if ativo and not sem_energia and not costas and not queda:
		luz = "" if luz == lado else lado


func abrir_monitor(valor: bool) -> void:
	if ativo and not sem_energia:
		monitor = valor
		if valor:
			luz = ""
			costas = false


## De costas não dá para mexer em porta, luz nem grade.
func virar(valor: bool) -> void:
	if ativo and not sem_energia and not monitor:
		costas = valor
		if valor:
			luz = ""


func espera_do_audio() -> float:
	return recarga_audio * config.espera_audio


## O disjuntor fica na parede de trás.
func religar() -> void:
	if ativo and queda and costas:
		queda = false
		disjuntor_voltou.emit()


## Só cai com as entradas livres e o Ed parado: ninguém perde por azar.
func _cair() -> void:
	if ocupado(&"porta_e") or ocupado(&"porta_d") or ocupado(&"grade"):
		return
	_quedas.pop_front()
	queda = true
	luz = ""
	contas.quedas += 1
	disjuntor_caiu.emit()


## Toca a cantiga no alto-falante da câmera aberta, para chamar a coruja.
func tocar_audio() -> void:
	if not ativo or sem_energia or not monitor or recarga > 0.0:
		return
	recarga = espera_do_audio()
	contas.audios += 1
	energia = maxf(0.1, energia - custo_audio)
	_seguidas = _seguidas + 1 if sala == _ultima_isca else 1
	_ultima_isca = sala
	if _seguidas > repeticoes:
		audio_falhou.emit(sala)
		return
	var atraiu := false
	for ia in ias:
		if ia.ouvir(sala) and ia is IAEspreita:
			atraiu = true
	audio_tocou.emit(sala, atraiu)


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
	if _quedas and not queda and tempo >= _quedas[0]:
		_cair()
	recarga = maxf(0.0, recarga - delta)
	ar = clampf(ar + (-100.0 / folego if portas["V"] else 100.0 / respiro) * delta, 0.0, 100.0)
	if ar <= 0.0:
		portas["V"] = false
		ar_acabou.emit()
	if energia <= 0.0:
		energia = 0.0
		sem_energia = true
		portas = {"E": false, "D": false, "V": false}
		luz = ""
		monitor = false
		costas = false
		energia_acabou.emit()
		return
	for ia in ias:
		ia.tique(delta)
		if not ativo:
			return
