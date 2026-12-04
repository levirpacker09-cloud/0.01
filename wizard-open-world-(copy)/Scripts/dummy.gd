extends StaticBody3D

func _ready() -> void:
	$Health.damaged.connect(func(a): print("Hit! HP left: ", $Health.current_health))
