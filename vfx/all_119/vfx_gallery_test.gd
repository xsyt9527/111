extends Node2D

## 独立画廊测试脚本：挂到任意空 Node2D 场景直接运行
## 按 左/右方向键 切换全部 119 条特效，按 空格键 重新释放

var _idx: int = 0
var _current_fx: PixelVfxNode
var _label: Label

func _ready() -> void:
	_label = Label.new()
	_label.position = Vector2(20, 20)
	_label.add_theme_font_size_override("font_size", 22)
	add_child(_label)
	_spawn_current()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_RIGHT:
			_idx = (_idx + 1) % VfxManager.ALL_IDS.size()
			_spawn_current()
		elif event.keycode == KEY_LEFT:
			_idx = (_idx - 1 + VfxManager.ALL_IDS.size()) % VfxManager.ALL_IDS.size()
			_spawn_current()
		elif event.keycode == KEY_SPACE:
			_spawn_current()

func _spawn_current() -> void:
	if is_instance_valid(_current_fx):
		_current_fx.queue_free()
	var id := VfxManager.ALL_IDS[_idx]
	var center := get_viewport_rect().size * 0.5
	_current_fx = VfxManager.play_vfx(self, id, center, 0.0, 1.5)
	_label.text = "[%d / %d]  %s   (←/→ 切换 · Space 重播)" % [_idx + 1, VfxManager.ALL_IDS.size(), id]
