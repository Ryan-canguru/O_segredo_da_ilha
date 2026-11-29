extends Node

signal progresso_alterado
signal aviso(texto: String)

const MENU := "res://menu.tscn"
const MAPA := "res://mapa_do_mundo.tscn"
const INICIO := "res://fase_2.tscn"
const VITORIA := "res://vitoria.tscn"
const ILHAS_DAS_CHAVES := ["res://fase_1.tscn", "res://fase_3.tscn", "res://fase_4.tscn"]
const TOTAL_CHAVES := 3

enum Etapa { CONHECER_ANTONIO, PROCURAR_BAU, CONTAR_A_ANTONIO, BUSCAR_CHAVES }

var etapa := Etapa.CONHECER_ANTONIO
var missao_ativa: bool:
	get:
		return etapa == Etapa.BUSCAR_CHAVES
var chaves: Array[String] = []
var inimigos_restantes := -1
var dica := ""
var mudando_de_cena := false

var tem_retorno := false
var posicao_retorno := Vector2.ZERO
var portal_de_retorno: NodePath
var cobertura: ColorRect


func _ready() -> void:
	var cena_hud := load("res://hud_missao.tscn") as PackedScene
	add_child(cena_hud.instantiate())

	var camada := CanvasLayer.new()
	camada.layer = 30
	add_child(camada)
	cobertura = ColorRect.new()
	cobertura.color = Color.BLACK
	cobertura.modulate.a = 0.0
	cobertura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cobertura.hide()
	camada.add_child(cobertura)
	cobertura.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func nova_partida() -> void:
	etapa = Etapa.CONHECER_ANTONIO
	chaves.clear()
	inimigos_restantes = -1
	dica = ""
	tem_retorno = false
	posicao_retorno = Vector2.ZERO
	portal_de_retorno = NodePath()
	progresso_alterado.emit()


func avancar_para(proxima: Etapa) -> void:
	if int(proxima) != int(etapa) + 1:
		return
	etapa = proxima
	progresso_alterado.emit()


func definir_inimigos(total: int) -> void:
	inimigos_restantes = total
	progresso_alterado.emit()


func definir_dica(texto: String) -> void:
	if dica != texto:
		dica = texto
		progresso_alterado.emit()


func coletar_chave(ilha: String) -> bool:
	if not missao_ativa or ilha not in ILHAS_DAS_CHAVES or ilha in chaves:
		return false

	chaves.append(ilha)
	progresso_alterado.emit()
	return true


func trocar_cena(destino: String, retorno: Marker2D = null, portal: NodePath = NodePath()) -> void:
	if mudando_de_cena:
		return
	if not ResourceLoader.exists(destino, "PackedScene"):
		aviso.emit("Esta fase ainda não está disponível.")
		return

	mudando_de_cena = true
	var guardar_retorno := is_instance_valid(retorno)
	var posicao := retorno.global_position if guardar_retorno else Vector2.ZERO
	_transicionar.call_deferred(destino, guardar_retorno, posicao, portal)


func _transicionar(destino: String, guardar_retorno: bool, posicao: Vector2, portal: NodePath) -> void:
	cobertura.show()
	cobertura.mouse_filter = Control.MOUSE_FILTER_STOP
	await create_tween().tween_property(cobertura, "modulate:a", 1.0, 0.18).finished

	var arvore := get_tree()
	var erro := arvore.change_scene_to_file(destino)
	if erro == OK:
		if guardar_retorno:
			tem_retorno = true
			posicao_retorno = posicao
			portal_de_retorno = portal
		dica = ""
		inimigos_restantes = -1
		await arvore.scene_changed
	else:
		aviso.emit("Não foi possível abrir a fase.")

	await create_tween().tween_property(cobertura, "modulate:a", 0.0, 0.22).finished
	cobertura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cobertura.hide()
	mudando_de_cena = false
