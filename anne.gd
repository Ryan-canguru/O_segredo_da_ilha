extends CharacterBody2D

signal vida_alterada(valor: int)

const AreaDeGolpe := preload("res://area_de_golpe.gd")

const VIDA_MAXIMA := 3
const TEMPO_PROTECAO := 0.45
const ATAQUES := {
	Vector2.LEFT: &"ataque",
	Vector2.RIGHT: &"ataque",
	Vector2.UP: &"ataque_cima",
	Vector2.DOWN: &"ataque_baixo",
}
const SUFIXOS := {
	Vector2.LEFT: "direction",
	Vector2.RIGHT: "direction",
	Vector2.UP: "up",
	Vector2.DOWN: "down",
}

@export_range(1, 100) var dano_ataque := 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var espada: AreaDeGolpe = $Areadeataque
@onready var corpo: CollisionShape2D = $CollisionShape2D

var vida := VIDA_MAXIMA
var direcao := Vector2.DOWN
var atacando := false
var protecao := 0.0
var recuo := Vector2.ZERO
var efeito := ShaderMaterial.new()


func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING
	sprite.sprite_frames = sprite.sprite_frames.duplicate() as SpriteFrames
	for animacao: StringName in [&"ataque", &"ataque_cima", &"ataque_baixo", &"morte"]:
		if sprite.sprite_frames.has_animation(animacao):
			sprite.sprite_frames.set_animation_loop(animacao, false)

	sprite.animation_finished.connect(_on_animacao_terminou)
	_tocar(&"idle_down")

	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float intensidade = 0.0;
void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), intensidade);
}
"""
	efeito.shader = shader
	sprite.material = efeito


func _physics_process(delta: float) -> void:
	if vida == 0 or EstadoViagem.mudando_de_cena:
		return

	protecao = maxf(protecao - delta, 0.0)
	if not recuo.is_zero_approx():
		velocity = recuo
		move_and_slide()
		recuo = recuo.move_toward(Vector2.ZERO, 1800.0 * delta)
		return

	if atacando:
		var impacto := sprite.frame >= 2 and sprite.frame <= 3
		espada.set_impacto(impacto)
		if impacto:
			espada.golpear(dano_ataque)
		return

	var entrada := Input.get_vector(&"esquerda", &"direita", &"cima", &"baixo")
	if not entrada.is_zero_approx():
		if absf(entrada.x) >= absf(entrada.y):
			direcao = Vector2(signf(entrada.x), 0.0)
		else:
			direcao = Vector2(0.0, signf(entrada.y))
		sprite.flip_h = direcao == Vector2.RIGHT

	if Input.is_action_just_pressed(&"ataque") and _tocar(ATAQUES[direcao]):
		velocity = Vector2.ZERO
		espada.orientar(direcao)
		espada.iniciar()
		atacando = true
		return

	var correndo := Input.is_action_pressed(&"correr")
	velocity = entrada * (300.0 if correndo else 150.0)
	move_and_slide()

	var prefixo := "idle"
	if not entrada.is_zero_approx():
		prefixo = "run" if correndo else "walk"
	_tocar(StringName(prefixo + "_" + SUFIXOS[direcao]))


func receber_dano(valor: int, origem: Vector2) -> void:
	if vida == 0 or EstadoViagem.mudando_de_cena or valor <= 0 or protecao > 0.0:
		return

	vida = maxi(vida - valor, 0)
	vida_alterada.emit(vida)
	atacando = false
	espada.set_impacto(false)
	velocity = Vector2.ZERO

	if vida == 0:
		corpo.set_deferred("disabled", true)
		if not _tocar(&"morte"):
			_reiniciar_fase()
		return

	protecao = TEMPO_PROTECAO
	var para_longe := origem.direction_to(global_position)
	if para_longe.is_zero_approx():
		para_longe = -direcao
	recuo = para_longe * 240.0
	_tocar(StringName("idle_" + SUFIXOS[direcao]))
	efeito.set_shader_parameter("intensidade", 1.0)
	create_tween().tween_property(efeito, "shader_parameter/intensidade", 0.0, 0.14)


func _on_animacao_terminou() -> void:
	if vida == 0:
		_reiniciar_fase()
	elif atacando:
		atacando = false
		espada.set_impacto(false)
		_tocar(StringName("idle_" + SUFIXOS[direcao]))


func _reiniciar_fase() -> void:
	# Reinstancia a fase atual na posição de partida salva no editor.
	var fase := get_tree().current_scene
	if fase != null and not fase.scene_file_path.is_empty():
		EstadoViagem.trocar_cena(fase.scene_file_path)


func _tocar(animacao: StringName) -> bool:
	var quadros := sprite.sprite_frames
	if not quadros.has_animation(animacao) or quadros.get_frame_count(animacao) == 0:
		return false

	if sprite.animation != animacao or not sprite.is_playing():
		sprite.play(animacao)
	return true
