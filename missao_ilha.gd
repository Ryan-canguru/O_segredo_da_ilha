extends Node2D

const TEXTURA_CHAVE := preload("res://Mini FX, Items & UI/chave abre bau.png")
const REGIAO_CHAVE := Rect2(233, 253, 686, 761)
const ALCANCE_INTERACAO := 92.0
const TAMANHO_PASSO := 48.0
const PASSOS_ATE_BAU := 16
const RAIO_DA_BUSCA := 32.0

@export var antonio: Node2D
@export var bau: CharacterBody2D
@export var inicio_da_pista: Marker2D

@onready var anne := get_tree().get_first_node_in_group(&"jogadora") as CharacterBody2D
@onready var portal: Area2D = $AnimatedSprite2D/Area2D

var etapa_da_chave := false
var inimigos_vivos := 0
var chave: Area2D


func _ready() -> void:
	if is_instance_valid(bau):
		bau.global_position = _local_da_busca() + Vector2.UP * 72.0
		_exibir_bau(EstadoViagem.etapa >= EstadoViagem.Etapa.CONTAR_A_ANTONIO)
	etapa_da_chave = EstadoViagem.missao_ativa and scene_file_path in EstadoViagem.ILHAS_DAS_CHAVES
	if not etapa_da_chave or scene_file_path in EstadoViagem.chaves:
		return

	for inimigo in get_tree().get_nodes_in_group(&"inimigos_da_ilha"):
		if is_ancestor_of(inimigo):
			inimigos_vivos += 1
			inimigo.derrotado.connect(_contar_derrota, CONNECT_ONE_SHOT)

	EstadoViagem.definir_inimigos(inimigos_vivos)
	if inimigos_vivos == 0:
		# Uma fase sem encontros continua jogável durante a montagem no editor.
		_soltar_chave.call_deferred(anne.global_position)


func _process(_delta: float) -> void:
	var dica := ""
	if is_instance_valid(anne) and anne.vida > 0 and not EstadoViagem.mudando_de_cena:
		if _perto(antonio):
			dica = "E  Falar com Antônio"
		elif _pode_cavar():
			dica = "E  Cavar na areia"
		elif is_instance_valid(bau) and bau.visible and _perto(bau):
			dica = "E  Abrir o baú"
		elif portal.overlaps_body(anne) and _embarque_liberado():
			dica = "E  Embarcar"
		elif is_instance_valid(antonio):
			match EstadoViagem.etapa:
				EstadoViagem.Etapa.CONHECER_ANTONIO:
					dica = "Fale com Antônio para começar."
				EstadoViagem.Etapa.PROCURAR_BAU:
					dica = _orientacao_da_busca()
				EstadoViagem.Etapa.CONTAR_A_ANTONIO:
					dica = "Volte e conte a Antônio que achou o baú."

	EstadoViagem.definir_dica(dica)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed(&"interagir") or EstadoViagem.mudando_de_cena:
		return
	if not is_instance_valid(anne) or anne.vida <= 0:
		return

	if _perto(antonio):
		_falar_com_antonio()
	elif _pode_cavar():
		EstadoViagem.avancar_para(EstadoViagem.Etapa.CONTAR_A_ANTONIO)
		_exibir_bau(true)
		EstadoViagem.aviso.emit("Você desenterrou o baú! Ele está trancado. Conte a Antônio o que encontrou.")
	elif is_instance_valid(bau) and bau.visible and _perto(bau):
		_abrir_bau()
	elif portal.overlaps_body(anne):
		portal.tentar_embarcar()
	else:
		return

	get_viewport().set_input_as_handled()


func pode_embarcar() -> bool:
	if _embarque_liberado():
		return true

	if not EstadoViagem.missao_ativa:
		match EstadoViagem.etapa:
			EstadoViagem.Etapa.CONHECER_ANTONIO:
				EstadoViagem.aviso.emit("Fale com Antônio antes de embarcar.")
			EstadoViagem.Etapa.PROCURAR_BAU:
				EstadoViagem.aviso.emit("Encontre o baú escondido antes de embarcar. Antônio pode repetir a pista.")
			EstadoViagem.Etapa.CONTAR_A_ANTONIO:
				EstadoViagem.aviso.emit("Conte a Antônio que encontrou o baú antes de embarcar.")
	elif inimigos_vivos > 0:
		EstadoViagem.aviso.emit("Derrote os inimigos restantes para liberar a chave.")
	else:
		EstadoViagem.aviso.emit("Pegue a chave da ilha antes de embarcar.")
	return false


func _embarque_liberado() -> bool:
	if scene_file_path == EstadoViagem.INICIO:
		return EstadoViagem.missao_ativa
	return not etapa_da_chave or scene_file_path in EstadoViagem.chaves


func _perto(alvo: Node2D) -> bool:
	return is_instance_valid(alvo) and anne.global_position.distance_to(alvo.global_position) <= ALCANCE_INTERACAO


func _local_da_busca() -> Vector2:
	return inicio_da_pista.global_position + Vector2.LEFT * PASSOS_ATE_BAU * TAMANHO_PASSO


func _pode_cavar() -> bool:
	return (is_instance_valid(inicio_da_pista)
		and EstadoViagem.etapa == EstadoViagem.Etapa.PROCURAR_BAU
		and anne.global_position.distance_to(_local_da_busca()) <= RAIO_DA_BUSCA)


func _orientacao_da_busca() -> String:
	var deslocamento := anne.global_position - inicio_da_pista.global_position
	if absf(deslocamento.y) > RAIO_DA_BUSCA or deslocamento.x > TAMANHO_PASSO / 2.0:
		return "Parta de baixo da pedra à esquerda de Antônio."
	var passos := maxi(0, roundi(-deslocamento.x / TAMANHO_PASSO))
	return "Passos para oeste: %d  ·  Pista: %d" % [passos, PASSOS_ATE_BAU]


func _exibir_bau(exibir: bool) -> void:
	bau.visible = exibir
	bau.set_collision_layer_value(1, exibir)


func _falar_com_antonio() -> void:
	match EstadoViagem.etapa:
		EstadoViagem.Etapa.CONHECER_ANTONIO, EstadoViagem.Etapa.PROCURAR_BAU:
			EstadoViagem.avancar_para(EstadoViagem.Etapa.PROCURAR_BAU)
			EstadoViagem.aviso.emit("Antônio: Comece logo abaixo da pedra à minha esquerda. Ande %d passos para oeste, cave com E e volte para me contar." % PASSOS_ATE_BAU)
		EstadoViagem.Etapa.CONTAR_A_ANTONIO:
			EstadoViagem.avancar_para(EstadoViagem.Etapa.BUSCAR_CHAVES)
			EstadoViagem.aviso.emit("Antônio: Então achou o baú! Pode embarcar, Rosa Negra. Derrote os inimigos das outras três ilhas e traga uma chave de cada uma para abri-lo.")
		EstadoViagem.Etapa.BUSCAR_CHAVES:
			if EstadoViagem.chaves.size() == EstadoViagem.TOTAL_CHAVES:
				EstadoViagem.aviso.emit("Antônio: Você conseguiu, Rosa Negra! Agora pode abrir o baú.")
			else:
				EstadoViagem.aviso.emit("Antônio: Escolha qualquer uma das três ilhas. Volte quando tiver reunido as chaves.")


func _abrir_bau() -> void:
	if not EstadoViagem.missao_ativa:
		EstadoViagem.aviso.emit("Conte a Antônio que encontrou o baú para descobrir como abri-lo.")
	elif EstadoViagem.chaves.size() < EstadoViagem.TOTAL_CHAVES:
		var faltam := EstadoViagem.TOTAL_CHAVES - EstadoViagem.chaves.size()
		var mensagem := "Falta uma chave para abrir o baú." if faltam == 1 else "Faltam %d chaves para abrir o baú." % faltam
		EstadoViagem.aviso.emit(mensagem)
	else:
		EstadoViagem.trocar_cena(EstadoViagem.VITORIA)


func _contar_derrota(posicao: Vector2) -> void:
	inimigos_vivos -= 1
	EstadoViagem.definir_inimigos(inimigos_vivos)
	if inimigos_vivos == 0:
		_soltar_chave.call_deferred(posicao)


func _soltar_chave(posicao: Vector2) -> void:
	chave = Area2D.new()
	chave.name = "ChaveDaIlha"
	chave.collision_layer = 0

	var colisao := CollisionShape2D.new()
	var forma := CircleShape2D.new()
	forma.radius = 24.0
	colisao.shape = forma
	chave.add_child(colisao)

	var figura := Sprite2D.new()
	figura.texture = TEXTURA_CHAVE
	figura.region_enabled = true
	figura.region_rect = REGIAO_CHAVE
	figura.position.y = -19.0
	figura.scale = Vector2(0.055, 0.055)
	chave.add_child(figura)

	chave.position = to_local(posicao)
	chave.body_entered.connect(_pegar_chave)
	add_child(chave)
	EstadoViagem.aviso.emit("A chave apareceu! Recolha-a para voltar ao mapa.")


func _pegar_chave(body: Node2D) -> void:
	if body != anne or anne.vida <= 0 or EstadoViagem.mudando_de_cena:
		return
	if EstadoViagem.coletar_chave(scene_file_path):
		chave.queue_free()
		EstadoViagem.aviso.emit("Chave coletada! Você já pode voltar ao mapa.")
