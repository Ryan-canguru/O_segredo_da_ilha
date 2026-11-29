extends Control

const RUMOS := ["L", "SE", "S", "SO", "O", "NO", "N", "NE"]
const DOURADO := Color("#f9ce75")
const BRONZE := Color("#997442")
const CENTRO := Vector2(62, 39)

@onready var legenda: Label = $Legenda
var anne: CharacterBody2D
var direcao := Vector2.UP
var recortes: Dictionary[Texture2D, Rect2] = {}


func _ready() -> void:
	get_tree().scene_changed.connect(_ao_trocar_cena)
	_ao_trocar_cena()


func _ao_trocar_cena() -> void:
	hide()
	recortes.clear()
	anne = null
	var cena := get_tree().current_scene
	if cena != null and cena.scene_file_path in EstadoViagem.ILHAS_DAS_CHAVES:
		anne = cena.get_node_or_null("anne") as CharacterBody2D
	set_process(is_instance_valid(anne))


func _process(_delta: float) -> void:
	if not is_instance_valid(anne) or anne.vida <= 0 or EstadoViagem.mudando_de_cena:
		hide()
		return

	var tela := get_viewport().get_visible_rect()
	var posicao_anne := anne.get_global_transform_with_canvas().origin
	var distancia_minima := INF
	var rumo := Vector2.ZERO
	for inimigo in get_tree().get_nodes_in_group(&"inimigos_da_ilha"):
		if inimigo.vida <= 0 or inimigo.is_queued_for_deletion() or not inimigo.can_process():
			continue
		var sprite: AnimatedSprite2D = inimigo.sprite
		if not sprite.is_visible_in_tree():
			continue
		if _na_tela(sprite, tela):
			hide()
			return
		var vetor: Vector2 = inimigo.get_global_transform_with_canvas().origin - posicao_anne
		if vetor.length_squared() < distancia_minima:
			distancia_minima = vetor.length_squared()
			rumo = vetor

	if rumo.is_zero_approx():
		hide()
		return
	direcao = rumo.normalized()
	var indice := wrapi(roundi(direcao.angle() / (TAU / 8.0)), 0, RUMOS.size())
	legenda.text = "Inimigo · " + RUMOS[indice]
	show()
	queue_redraw()


func _na_tela(sprite: AnimatedSprite2D, tela: Rect2) -> bool:
	var textura := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if textura == null:
		return false
	var tamanho := textura.get_size()
	var origem := sprite.offset - tamanho * 0.5 if sprite.centered else sprite.offset
	var transf := sprite.get_global_transform_with_canvas()
	var quadro := transf * Rect2(origem, tamanho)
	if not tela.intersects(quadro):
		return false
	if tela.encloses(quadro):
		return true

	# Na borda da câmera, a margem transparente de um quadro ainda não revela o inimigo.
	if not recortes.has(textura):
		var imagem := textura.get_image()
		recortes[textura] = Rect2(imagem.get_used_rect()) if imagem != null else Rect2(Vector2.ZERO, tamanho)
	var recorte := recortes[textura]
	if sprite.flip_h:
		recorte.position.x = tamanho.x - recorte.end.x
	if sprite.flip_v:
		recorte.position.y = tamanho.y - recorte.end.y
	recorte.position += origem
	return recorte.has_area() and tela.intersects(transf * recorte)


func _draw() -> void:
	draw_circle(CENTRO, 30.0, Color("#142b36"))
	draw_arc(CENTRO, 30.0, 0, TAU, 64, BRONZE, 2, true)
	for i in 8:
		var eixo := Vector2.RIGHT.rotated(i * TAU / 8.0)
		draw_line(CENTRO + eixo * 24, CENTRO + eixo * 28, BRONZE, 1.5, true)
	var lateral := direcao.orthogonal() * 6.0
	var ponta := CENTRO + direcao * 24
	var base_seta := CENTRO - direcao * 7
	draw_colored_polygon(PackedVector2Array([ponta, base_seta + lateral, CENTRO, base_seta - lateral]), DOURADO)
	draw_circle(CENTRO, 2.5, DOURADO)
