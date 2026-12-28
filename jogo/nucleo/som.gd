extends Node
## Toca os sons do jogo. Efeitos: Som.tocar("porta_fecha", -0.7). Contínuos: Som.laco("ambiente").

const PASTA := "res://sons/%s.ogg"
const JOGO_DB := -4.0 ## volume de tudo que não é o grito do susto

var _lacos := {}
var _cache := {}
var _barramentos := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	aplicar_volume()
	# tudo passa por "jogo", um pouco mais baixo. Só o grito do susto vai direto para a saída, e por isso salta
	AudioServer.add_bus(1)
	AudioServer.set_bus_name(1, "jogo")
	AudioServer.set_bus_volume_db(1, JOGO_DB)
	# barramentos com o som jogado para um lado, para efeitos vindos dos corredores
	for lado: String in ["esq", "dir"]:
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, lado)
		AudioServer.set_bus_send(i, &"jogo")
		var p := AudioEffectPanner.new()
		p.pan = -0.75 if lado == "esq" else 0.75
		AudioServer.add_bus_effect(i, p)


func aplicar_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Estado.volume, 0.0001)))
	AudioServer.set_bus_mute(0, Estado.volume <= 0.001)


func _stream(nome: String) -> AudioStream:
	if not _cache.has(nome):
		_cache[nome] = load(PASTA % nome)
	return _cache[nome]


## lado: -1 esquerda, 0 centro, 1 direita.
func tocar(nome: String, lado := 0.0, db := 0.0, tom := 1.0) -> AudioStreamPlayer:
	return tocar_stream(_stream(nome), lado, db, tom)


func tocar_stream(s: AudioStream, lado := 0.0, db := 0.0, tom := 1.0) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	p.pitch_scale = tom
	p.bus = &"esq" if lado < -0.3 else (&"dir" if lado > 0.3 else &"jogo")
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()
	return p


func laco(nome: String, db := 0.0, entrada := 0.6) -> void:
	if _lacos.has(nome):
		return
	var s: AudioStreamOggVorbis = _stream(nome)
	s.loop = true
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = -60.0
	p.bus = &"jogo"
	add_child(p)
	p.play()
	_lacos[nome] = p
	create_tween().tween_property(p, "volume_db", db, entrada)


func parar(nome: String, saida := 0.4) -> void:
	if not _lacos.has(nome):
		return
	var p: AudioStreamPlayer = _lacos[nome]
	_lacos.erase(nome)
	var t := create_tween()
	t.tween_property(p, "volume_db", -60.0, saida)
	t.tween_callback(p.queue_free)


func parar_tudo(saida := 0.3) -> void:
	for n: String in _lacos.keys():
		parar(n, saida)


## Corta na hora tudo o que está tocando (usado antes do susto).
func silencio() -> void:
	_lacos.clear()
	for p in get_children():
		if p is AudioStreamPlayer:
			p.queue_free()
