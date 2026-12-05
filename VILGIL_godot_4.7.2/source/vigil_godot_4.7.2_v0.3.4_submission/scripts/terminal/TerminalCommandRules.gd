extends RefCounted

## M-06 命令的语法、用法提示与拼写纠正。执行命令的副作用由 GameState 处理。

static func _example(cmd: String) -> String:
	match cmd:
		"wol": return "wol bot"
		"bot", "rover": return cmd + " dock"
		"halt", "poweroff", "shutdown": return cmd + " bot"
		"open", "focus": return cmd + " 3"
		"light": return "light glow"
	return cmd

static func correction(cmd: String, usage: String) -> String:
	if not usage.is_empty():
		var example := _example(cmd)
		if example == usage:
			return "用法：%s" % usage
		return "用法：%s · 例如：%s" % [usage, example]
	var best := ""
	var score_needed := 0.47
	for option: String in ["help", "check", "status", "wol", "bot", "halt", "open", "light", "clear", "rack", "pump"]:
		var similarity := cmd.similarity(option)
		if cmd.length() >= 3 and option.begins_with(cmd):
			similarity = maxf(similarity, 0.9)
		if similarity > score_needed:
			best = option
			score_needed = similarity
	return "未知指令 %s。可以试：%s。" % [cmd, _example(best)] if not best.is_empty() else "未知指令 %s。输入 help 看指令，或试试 status。" % cmd

static func usage_for(cmd: String) -> String:
	match cmd:
		"help", "check", "selfcheck", "diag", "status", "clear", "flicker", "pump", "rack", "exit", "back":
			return cmd
		"wol": return "wol bot"
		"bot", "rover": return cmd + " on|off|eject|dock"
		"halt", "poweroff", "shutdown": return cmd + " [bot]"
		"open", "focus": return cmd + " 1-9"
		"light": return "light dim|glow"
		"elypsycongroo": return "elypsycongroo"
	return ""

static func accepts_arguments(cmd: String, args: PackedStringArray) -> bool:
	match cmd:
		"wol": return args.size() == 1 and args[0] in ["bot", "rover"]
		"bot", "rover":
			return args.size() == 1 and args[0] in ["on", "up", "boot", "off", "down", "halt", "eject", "dock"]
		"halt", "poweroff", "shutdown":
			return args.is_empty() or (args.size() == 1 and args[0] in ["bot", "rover"])
		"open", "focus":
			return args.size() == 1 and args[0].is_valid_int() and args[0].to_int() >= 1 and args[0].to_int() <= Config.monitor_specs.size()
		"light": return args.size() == 1 and args[0] in ["dim", "glow"]
		_: return args.is_empty()
