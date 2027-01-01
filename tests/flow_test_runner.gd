extends Node

## Entry scene for the end-to-end navigation test:
##   godot --headless --path . res://tests/flow_test.tscn
## The runner spawns a persistent driver on the root so it survives the real
## scene changes, then starts the actual main menu.

func _ready() -> void:
	var driver := Node.new()
	driver.name = "FlowTestDriver"
	driver.set_script(load("res://tests/flow_test_driver.gd") as GDScript)
	get_tree().root.add_child.call_deferred(driver)
	get_tree().change_scene_to_file.call_deferred("res://scenes/ui/main_menu.tscn")
