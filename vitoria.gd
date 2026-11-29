extends Control

var voltando := false


func _ready() -> void:
	$Centro/Conteudo/Voltar.pressed.connect(_voltar_ao_menu)
	$Tempo.timeout.connect(_voltar_ao_menu)
	$Centro/Conteudo/Voltar.grab_focus()


func _voltar_ao_menu() -> void:
	if voltando:
		return

	voltando = true
	EstadoViagem.nova_partida()
	EstadoViagem.trocar_cena(EstadoViagem.MENU)
