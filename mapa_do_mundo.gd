extends Node2D

@onready var barco: CharacterBody2D = $barco_pirata


func _ready() -> void:
	if not EstadoViagem.tem_retorno:
		return

	barco.global_position = EstadoViagem.posicao_retorno
	barco.velocity = Vector2.ZERO
	barco.reset_physics_interpolation()
	var camera := barco.get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.reset_smoothing()

	var portal := get_node_or_null(EstadoViagem.portal_de_retorno)
	EstadoViagem.tem_retorno = false
	if portal != null:
		_esperar_barco_afastar(portal)


func _esperar_barco_afastar(portal: Area2D) -> void:
	portal.ignorar_ate_barco_sair = true
	await get_tree().physics_frame
	await get_tree().physics_frame
	if is_instance_valid(portal) and not portal.overlaps_body(barco):
		portal.ignorar_ate_barco_sair = false
