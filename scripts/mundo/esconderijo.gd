class_name Esconderijo
extends Area3D
## Área dentro de um arbusto. Se o jogador estiver aqui dentro E agachado,
## os guardas não conseguem vê-lo.

@export var raio := 1.35


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2   # camada do jogador
	monitorable = false
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = raio
	cs.shape = s
	add_child(cs)
	body_entered.connect(_entrou)
	body_exited.connect(_saiu)


func _entrou(corpo: Node3D) -> void:
	if corpo is Jogador:
		(corpo as Jogador).esconderijos += 1


func _saiu(corpo: Node3D) -> void:
	if corpo is Jogador:
		(corpo as Jogador).esconderijos = maxi(0, (corpo as Jogador).esconderijos - 1)
