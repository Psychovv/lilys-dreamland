extends CanvasLayer
## Troca de cenas com chiado e adaptação para celular em pé ou deitado.

signal formato_mudou

## Linhas da imagem 3D, seja qual for a tela. Pouca resolução deixa com jeito de imagem renderizada antes, e pesa menos no celular.
const LINHAS_3D := 600.0

## Limite de quadros por segundo no celular, para poupar bateria em telas de 90 ou 120 Hz.
const FPS_CELULAR := 60

var em_pe := false
var trocando := false
var _pano: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	if OS.has_feature("mobile"):
		Engine.max_fps = FPS_CELULAR
	_pano = ColorRect.new()
	_pano.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://efeitos/chiado.gdshader")
	_pano.material = _mat
	_pano.visible = false
	add_child(_pano)
	get_tree().root.size_changed.connect(_ajustar)
	_ajustar()


func _ajustar() -> void:
	var t := get_tree().root.size
	em_pe = t.y > t.x
	get_tree().root.content_scale_size = Vector2i(720, 1280) if em_pe else Vector2i(1280, 720)
	get_tree().root.scaling_3d_scale = clampf(LINHAS_3D / maxf(1.0, minf(t.x, t.y)), 0.35, 1.0)
	formato_mudou.emit()


## Tamanho útil da interface, em pontos.
func area() -> Vector2:
	return get_tree().root.get_visible_rect().size


func ir(cena: String) -> void:
	if trocando:
		return
	trocando = true
	_pano.visible = true
	_mat.set_shader_parameter("preto", 0.0)
	Som.tocar("estatica", 0, -10)
	var t := create_tween()
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("quanto", v), 0.0, 1.0, 0.18)
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("preto", v), 0.0, 1.0, 0.25)
	await t.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(cena)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_method(func(v: float) -> void: _mat.set_shader_parameter("quanto", v), 1.0, 0.0, 0.5)
	await t.finished
	_pano.visible = false
	trocando = false
