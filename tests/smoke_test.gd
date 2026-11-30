extends SceneTree

var failures: Array[String] = []
var main_scene: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	OS.set_environment("FOCUS_POND_SAVE_PATH", "user://focus_pond_test_save.json")
	var save_path := ProjectSettings.globalize_path("user://focus_pond_test_save.json")
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene := load("res://scenes/main.tscn") as PackedScene
	main_scene = scene.instantiate() as Control
	root.add_child(main_scene)
	await process_frame
	await process_frame
	await process_frame

	_expect(main_scene.pond_view.size.x >= 500.0, "池塘区域宽度应至少为 500px")
	_expect(main_scene.sidebar.size.x >= 332.0, "任务栏宽度应至少为 332px")
	_expect(main_scene.tasks.size() == 1, "首次启动应有一条引导任务")
	_expect(main_scene.always_on_top, "窗口默认应处于置顶状态")
	_expect(main_scene.focus_timer_label.text == "01:00", "默认专注时长应为 1 分钟")
	_expect(main_scene.duration_buttons[0].text == "30秒", "第一个档位应显示 30 秒")
	_expect(main_scene.duration_buttons[1].text == "1分钟", "第二个档位应显示 1 分钟")
	main_scene.pin_button.button_pressed = false
	main_scene._toggle_always_on_top()
	_expect(not main_scene.always_on_top, "置顶按钮应可取消置顶")
	main_scene.pin_button.button_pressed = true
	main_scene._toggle_always_on_top()
	_expect(main_scene.always_on_top, "置顶按钮应可恢复置顶")

	main_scene._select_duration(30)
	_expect(main_scene.focus_duration_seconds == 30, "应支持 30 秒专注档位")
	_expect(main_scene.focus_timer_label.text == "00:30", "30 秒档位应显示 00:30")
	main_scene._select_duration(60)
	_expect(main_scene.focus_duration_seconds == 60, "应支持 1 分钟专注档位")

	main_scene.task_input.text = "自动测试任务"
	main_scene._add_task_from_input()
	await process_frame
	_expect(main_scene.tasks.size() == 2, "添加任务后数量应增加")

	var test_task_id := str(main_scene.tasks[1].get("id", ""))
	main_scene._toggle_task(test_task_id)
	await process_frame
	_expect(bool(main_scene.tasks[1].get("done", false)), "任务应可勾选")
	_expect(main_scene.tree_view.level == 1, "勾选一项后小树应成长一级")

	main_scene.focus_duration_seconds = 30
	main_scene._on_cast_pressed()
	_expect(main_scene.focus_active, "甩杆后应进入专注状态")
	main_scene.focus_end_unix = int(Time.get_unix_time_from_system()) - 1
	await process_frame
	await process_frame
	_expect(not main_scene.focus_active, "倒计时结束应退出专注状态")
	_expect(main_scene.catch_active, "倒计时结束应进入上鱼动画")
	_expect(main_scene.fish_count == 1, "首次完成专注应获得一条鱼")
	_expect(FileAccess.file_exists(save_path), "任务与鱼获应写入存档")

	main_scene._finish_catch_flow()
	await process_frame
	_expect(not main_scene.catch_active, "收下鱼获后应恢复甩杆按钮")

	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	if failures.is_empty():
		print("PASS: focus pond smoke test")
		quit(0)
	else:
		for failure in failures:
			printerr("FAIL: %s" % failure)
		quit(1)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
