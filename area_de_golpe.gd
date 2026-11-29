extends Area2D

@export var centro_do_corpo := Vector2.ZERO
@export var distancia_do_centro := 25.0

@onready var forma: CollisionShape2D = $CollisionShape2D
@onready var dono: CharacterBody2D = get_parent() as CharacterBody2D

var consulta := PhysicsShapeQueryParameters2D.new()
var acertados: Dictionary[int, bool] = {}
var impacto_visivel := false


func _ready() -> void:
	consulta.shape = forma.shape
	consulta.collision_mask = collision_mask
	consulta.exclude = [dono.get_rid()]
	forma.disabled = true


func orientar(direcao: Vector2) -> void:
	# O eixo X do retângulo aponta no sentido do golpe.
	position = centro_do_corpo + direcao * distancia_do_centro
	rotation = direcao.angle()


func iniciar() -> void:
	acertados.clear()
	set_impacto(false)


func contem(alvo: CharacterBody2D) -> bool:
	if not is_instance_valid(alvo):
		return false

	for contato in _contatos():
		if contato.collider == alvo:
			return true
	return false


func golpear(dano: int, alvo: CharacterBody2D = null) -> void:
	for contato in _contatos():
		var corpo := contato.collider as Node2D
		if not is_instance_valid(corpo) or (alvo != null and corpo != alvo):
			continue

		var id := corpo.get_instance_id()
		if acertados.has(id) or not corpo.has_method(&"receber_dano"):
			continue

		acertados[id] = true
		corpo.call(&"receber_dano", dano, dono.global_position)
		if not impacto_visivel:
			break


func set_impacto(ativo: bool) -> void:
	if impacto_visivel == ativo:
		return

	impacto_visivel = ativo
	forma.set_deferred("disabled", not ativo)


func _contatos() -> Array[Dictionary]:
	if consulta.shape == null:
		return []

	# Usa o transform atual. A consulta não depende do cache de sobreposições.
	forma.force_update_transform()
	consulta.transform = forma.global_transform
	return get_world_2d().direct_space_state.intersect_shape(consulta)
