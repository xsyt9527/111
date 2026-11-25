extends Node2D

## donghua_yulan (Animation Preview): instances a rig scene, plays the animation
## specified by YULAN_ANIM, and quits after one pass. Built for Movie Maker mode:
##   Godot --path . --write-movie res://rigs/previews/tmp/f.png --fixed-fps 12 res://rigs/donghua_yulan.tscn
## Env vars: YULAN_SCENE (res:// path to rig .tscn, default TaiSuiRouLingZhiShou),
##           YULAN_ANIM  (animation name, default you_yong)

const DEFAULT_SCENE := "res://rigs/generated/TaiSuiRouLingZhiShou.tscn"

var _elapsed := 0.0
var _duration := 4.0


func _ready() -> void:
	var scene_path := OS.get_environment("YULAN_SCENE")
	if scene_path.is_empty():
		scene_path = DEFAULT_SCENE
	var rig: Node2D = (load(scene_path) as PackedScene).instantiate()
	add_child(rig)
	var win := get_viewport_rect().size
	# rigs are authored on a 1024x1024 canvas; fit and center it
	var s: float = minf(win.x / 1024.0, win.y / 1024.0) * 0.96
	rig.scale = Vector2(s, s)
	rig.position = win * 0.5 - Vector2(512, 512) * s

	var ap: AnimationPlayer = rig.get_node("AnimationPlayer")
	var names := ap.get_animation_list()
	var anim_name := OS.get_environment("YULAN_ANIM")
	if anim_name.is_empty() or not names.has(anim_name):
		anim_name = "you_yong"
	ap.play(anim_name)
	_duration = ap.get_animation(anim_name).length + 0.05


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		get_tree().quit()
