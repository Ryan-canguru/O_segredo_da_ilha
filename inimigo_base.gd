extends CharacterBody2D

signal derrotado(posicao: Vector2)

const AreaDeGolpe := preload("res://area_de_golpe.gd")

enum Estado { LIVRE, ATACANDO, FERIDO, MORTO }

@export_range(1, 100) var vida_maxima := 3
@export_range(1, 100) var dano_ataque := 1
@export var velocidade := 70.0
@export var raio_deteccao := 200.0
@export var intervalo_ataque := 0.9
@export var primeiro_quadro_impacto := 1
@export var ultimo_quadro_impacto := 2

var animacao_andar: StringName = &"andar"
var animacao_ataque: StringName = &"ataque"
var arte_olha_direita := true

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var golpe: AreaDeGolpe = $Area2D
@onready var corpo: CollisionShape2D = $CollisionShape2D
@onready var vida: int = vida_maxima

var estado := Estado.LIVRE
var alvo: CharacterBody2D
var recuo := Vector2.ZERO
var espera_ataque := 0.0


func _ready() -> void:
	add_to_group(&"inimigos_da_ilha")
	motion_mode = MOTION_MODE_FLOATING
	sprite.sprite_frames = sprite.sprite_frames.duplicate() as SpriteFrames
	for animacao: StringName in [animacao_ataque, &"dano", &"morte"]:
		if sprite.sprite_frames.has_animation(animacao):
			sprite.sprite_frames.set_animation_loop(animacao, false)

	sprite.animation_finished.connect(_on_animacao_terminou)
	_tocar(&"idle")


func _physics_process(delta: float) -> void:
	if EstadoViagem.mudando_de_cena:
		return

	espera_ataque = maxf(espera_ataque - delta, 0.0)
	match estado:
		Estado.LIVRE:
			_perseguir_anne()
		Estado.ATACANDO:
			var impacto := sprite.frame >= primeiro_quadro_impacto and sprite.frame <= ultimo_quadro_impacto
			golpe.set_impacto(impacto)
			if impacto and _alvo_vivo():
				golpe.golpear(dano_ataque, alvo)
		Estado.FERIDO:
			velocity = recuo
			move_and_slide()
			recuo = recuo.move_toward(Vector2.ZERO, 1600.0 * delta)
			if recuo.is_zero_approx() and not sprite.is_playing():
				_voltar_ao_idle()


func _perseguir_anne() -> void:
	if not is_instance_valid(alvo):
		alvo = get_tree().get_first_node_in_group(&"jogadora") as CharacterBody2D

	velocity = Vector2.ZERO
	if not _alvo_vivo():
		_tocar(&"idle")
		return

	var deslocamento := alvo.global_position - global_position
	if deslocamento.length_squared() > raio_deteccao * raio_deteccao:
		_tocar(&"idle")
		return

	if not is_zero_approx(deslocamento.x):
		sprite.flip_h = (deslocamento.x > 0.0) != arte_olha_direita

	var direcao := Vector2(0.0, signf(deslocamento.y))
	if absf(deslocamento.x) >= absf(deslocamento.y):
		direcao = Vector2(signf(deslocamento.x), 0.0)
	if direcao == Vector2.ZERO:
		direcao = Vector2.DOWN

	golpe.orientar(direcao)
	if golpe.contem(alvo):
		if espera_ataque <= 0.0 and _tocar(animacao_ataque):
			golpe.iniciar()
			estado = Estado.ATACANDO
		else:
			_tocar(&"idle")
		return

	velocity = deslocamento.normalized() * velocidade
	move_and_slide()
	_tocar(animacao_andar if velocidade > 0.0 else &"idle")


func receber_dano(valor: int, origem: Vector2) -> void:
	if vida == 0 or valor <= 0:
		return

	vida = maxi(vida - valor, 0)
	velocity = Vector2.ZERO
	golpe.set_impacto(false)

	if vida == 0:
		estado = Estado.MORTO
		corpo.set_deferred("disabled", true)
		if not _tocar(&"morte"):
			_remover_derrotado()
		return

	estado = Estado.FERIDO
	espera_ataque = intervalo_ataque
	var para_longe := origem.direction_to(global_position)
	if para_longe.is_zero_approx():
		para_longe = Vector2.DOWN
	recuo = para_longe * 200.0
	if not _tocar(&"dano"):
		sprite.stop()


func _on_animacao_terminou() -> void:
	if estado == Estado.MORTO:
		_remover_derrotado()
	elif estado == Estado.ATACANDO:
		golpe.set_impacto(false)
		espera_ataque = intervalo_ataque
		_voltar_ao_idle()


func _remover_derrotado() -> void:
	derrotado.emit(global_position)
	queue_free()


func _voltar_ao_idle() -> void:
	estado = Estado.LIVRE
	velocity = Vector2.ZERO
	_tocar(&"idle")


func _alvo_vivo() -> bool:
	return is_instance_valid(alvo) and alvo.get("vida") > 0


func _tocar(animacao: StringName) -> bool:
	var quadros := sprite.sprite_frames
	if not quadros.has_animation(animacao) or quadros.get_frame_count(animacao) == 0:
		return false

	if sprite.animation != animacao or not sprite.is_playing():
		sprite.play(animacao)
	return true
