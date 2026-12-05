extends RefCounted

const MAX_ENTRIES := 24
var entries: Array[String] = []
var _index := -1
var _draft := ""

func reset() -> void:
	entries.clear()
	finish_edit()

func finish_edit() -> void:
	_index = -1
	_draft = ""

func remember(command: String) -> void:
	finish_edit()
	var item := command.strip_edges().left(48)
	if item.is_empty() or (not entries.is_empty() and entries.back() == item):
		return
	entries.append(item)
	if entries.size() > MAX_ENTRIES:
		entries.pop_front()

func recall(step: int, current: String) -> String:
	if entries.is_empty() or step == 0:
		return current
	if _index < 0:
		if step > 0:
			return current
		_draft = current
		_index = entries.size()
	_index = clampi(_index + step, 0, entries.size())
	if _index == entries.size():
		var original := _draft
		finish_edit()
		return original
	return entries[_index]
