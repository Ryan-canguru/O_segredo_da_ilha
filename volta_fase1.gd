extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group(&"jogadora") and body.vida > 0:
		tentar_embarcar()


func tentar_embarcar() -> void:
	if EstadoViagem.mudando_de_cena:
		return

	var fase := get_tree().current_scene
	if fase != null and fase.has_method(&"pode_embarcar") and fase.pode_embarcar():
		EstadoViagem.trocar_cena(EstadoViagem.MAPA)
