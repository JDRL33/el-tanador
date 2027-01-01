extends ColorRect

## Keeps the aspect uniform of the procedural sunset shader in sync with the
## real control size. This avoids relying on viewport-specific shader built-ins.

@onready var _material: ShaderMaterial = material as ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_update_aspect)
	_update_aspect()


func _update_aspect() -> void:
	if _material == null:
		return
	_material.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
