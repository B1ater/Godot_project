extends MonitorScreenUI

var _desktop_ui: VigilDesktopUI

func _build_app() -> void:
	_desktop_ui = VigilDesktopUI.new()
	_app_root.add_child(_desktop_ui)
	_desktop_ui.setup(size)

func _refresh_app(is_focused: bool) -> void:
	_desktop_ui.refresh(is_focused, _cursor_blink)

func _update_app() -> void:
	if _app_root.visible:
		_desktop_ui.update_clock()

func use_checklist_shortcut(toggle: bool) -> void:
	if _desktop_ui != null:
		if toggle:
			_desktop_ui.toggle_checklist()
		else:
			_desktop_ui.open_checklist()

func set_checklist_intro_preview(active: bool) -> void:
	if _desktop_ui != null:
		_desktop_ui.checklist_intro_preview = active

func handle_scroll_wheel(uv: Vector2, dir_step: float) -> bool:
	if _desktop_ui != null and _app_root != null and _app_root.visible:
		return _desktop_ui.handle_scroll_wheel(uv, dir_step)
	return false

func get_selected_text() -> String:
	if _desktop_ui != null and _app_root.visible:
		return _desktop_ui.get_selected_text()
	return ""

func is_dragging_desktop_window() -> bool:
	if _desktop_ui != null and _app_root != null and _app_root.visible:
		return _desktop_ui.is_dragging_window()
	return false
