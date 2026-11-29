extends Area2D

@export_file("*.tscn") var cena_da_ilha: String
@export var ponto_de_retorno: Marker2D

var ignorar_ate_barco_sair := false


func _ready() -> void:
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.name != &"barco_pirata" or ignorar_ate_barco_sair or EstadoViagem.mudando_de_cena:
		return
	if not EstadoViagem.missao_ativa:
		EstadoViagem.aviso.emit("Fale com Antônio antes de navegar.")
		return
	if cena_da_ilha in EstadoViagem.chaves:
		EstadoViagem.aviso.emit("Você já pegou a chave desta ilha.")
		return
	if not is_instance_valid(ponto_de_retorno):
		EstadoViagem.aviso.emit("O ponto de retorno deste portal ainda precisa ser configurado.")
		return

	var caminho := get_tree().current_scene.get_path_to(self)
	EstadoViagem.trocar_cena(cena_da_ilha, ponto_de_retorno, caminho)


func _on_body_exited(body: Node2D) -> void:
	if body.name == &"barco_pirata":
		ignorar_ate_barco_sair = false
