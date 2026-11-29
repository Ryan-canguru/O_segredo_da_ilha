extends "res://inimigo_base.gd"


func _init() -> void:
	animacao_ataque = &"atacar"
	velocidade = 55.0
	intervalo_ataque = 1.2
	primeiro_quadro_impacto = 4
	ultimo_quadro_impacto = 5
