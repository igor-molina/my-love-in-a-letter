class_name PontoDeControle
extends Area3D
## Quando o jogador passa por aqui, este vira o lugar onde ele volta
## se for pego por um guarda.

signal ativado(ponto: PontoDeControle)

var tamanho := Vector3(6, 3, 2.5)
var rotacao_graus := 180.0
var ja_ativado := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tamanho
	cs.shape = b
	cs.position.y = tamanho.y * 0.5
	add_child(cs)
	body_entered.connect(_entrou)


func _entrou(corpo: Node3D) -> void:
	if corpo is Jogador and Jogo.carta_escrita:
		Jogo.ponto_controle = global_position
		Jogo.ponto_controle_rotacao = deg_to_rad(rotacao_graus)
		if not ja_ativado:
			ja_ativado = true
			ativado.emit(self)
