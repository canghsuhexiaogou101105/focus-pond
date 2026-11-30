extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("FOCUS_POND_SAVE_PATH", "user://focus_pond_capture_save.json")
	var save_path := ProjectSettings.globalize_path("user://focus_pond_capture_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene := load("res://scenes/main.tscn") as PackedScene
	var main_scene := scene.instantiate() as Control
	root.add_child(main_scene)
	await process_frame
	await process_frame

	main_scene.task_input.text = "整理今天的工作台"
	main_scene._add_task_from_input()
	main_scene._toggle_task(str(main_scene.tasks[0].get("id", "")))
	main_scene.focus_duration_seconds = 30
	main_scene._on_cast_pressed()
	main_scene.focus_end_unix = int(Time.get_unix_time_from_system()) - 1
	await process_frame
	await create_timer(1.15).timeout
	await process_frame

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)
