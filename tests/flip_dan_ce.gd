extends SceneTree

## 翻转镜像逻辑单测：adapter 应把 ben_ti.flip_h 镜像到自身 scale.x

func _init() -> void:
	var yl := YuRigYingLing.new()
	var jing := AnimatedSprite2D.new()
	jing.sprite_frames = load("res://data/donghua/jinhua_tai_sui_rou_ling_zhi_shou_6zhen.tres")
	yl.add_child(jing)
	yl.ben_ti = jing
	print("xian_shi=", yl.xian_shi(&"tai_sui_rou_ling_zhi_shou"))
	yl._process(0.016)
	print("right: scale=", yl.scale, " pos=", yl.position)
	jing.flip_h = true
	yl._process(0.016)
	print("flip : scale=", yl.scale, " pos=", yl.position)
	print("FLIP_OK" if yl.scale.x < 0.0 else "FLIP_BAD")
	quit(0)
