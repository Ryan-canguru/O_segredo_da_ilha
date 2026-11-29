extends CanvasLayer

@onready var painel_vida: Control = $Interface/Vida
@onready var coracoes := $Interface/Vida/Coracoes.get_children()
@onready var icones_chaves: Array[TextureRect] = [
	$Interface/Painel/Contadores/Chaves/Chave1,
	$Interface/Painel/Contadores/Chaves/Chave2,
	$Interface/Painel/Contadores/Chaves/Chave3,
]
@onready var total_chaves: Label = $Interface/Painel/Contadores/Chaves/Total
@onready var total_inimigos: Label = $Interface/Painel/Contadores/Inimigos
@onready var caixa_aviso: Control = $Interface/Aviso
@onready var mensagem: Label = $Interface/Aviso/Mensagem
@onready var dica: Label = $Interface/Dica
@onready var duracao: Timer = $Duracao


func _ready() -> void:
	EstadoViagem.progresso_alterado.connect(_atualizar)
	EstadoViagem.aviso.connect(_mostrar_aviso)
	get_tree().scene_changed.connect(_ao_trocar_cena)
	duracao.timeout.connect(caixa_aviso.hide)
	_ao_trocar_cena()


func _ao_trocar_cena() -> void:
	var anne := get_tree().get_first_node_in_group(&"jogadora")
	painel_vida.visible = is_instance_valid(anne)
	if painel_vida.visible:
		if not anne.vida_alterada.is_connected(_atualizar_vida):
			anne.vida_alterada.connect(_atualizar_vida)
		_atualizar_vida(anne.vida)
	duracao.stop()
	caixa_aviso.hide()
	_atualizar()


func _atualizar_vida(vida: int) -> void:
	for i in coracoes.size():
		coracoes[i].modulate = Color.WHITE if i < vida else Color(0.36, 0.42, 0.53, 0.42)


func _atualizar() -> void:
	var cena := get_tree().current_scene
	var jogando := cena != null and cena.scene_file_path not in [EstadoViagem.MENU, EstadoViagem.VITORIA]
	$Interface.visible = jogando
	if not jogando:
		caixa_aviso.hide()
		return

	$Interface/Painel.visible = EstadoViagem.missao_ativa
	var quantidade := EstadoViagem.chaves.size()
	total_chaves.text = "Chaves  %d/%d" % [quantidade, EstadoViagem.TOTAL_CHAVES]
	for indice in icones_chaves.size():
		icones_chaves[indice].modulate = Color.WHITE if indice < quantidade else Color(0.46, 0.52, 0.62, 0.45)
	total_inimigos.visible = EstadoViagem.missao_ativa and EstadoViagem.inimigos_restantes >= 0
	total_inimigos.text = "Inimigos restantes  %d" % EstadoViagem.inimigos_restantes
	dica.text = EstadoViagem.dica
	dica.visible = not dica.text.is_empty()


func _mostrar_aviso(texto: String) -> void:
	mensagem.text = texto
	caixa_aviso.show()
	duracao.start(10.0 if texto.length() > 110 else 5.0)
	_atualizar()
