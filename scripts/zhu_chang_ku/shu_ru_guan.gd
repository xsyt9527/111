class_name ShuRuGuan
extends RefCounted
# 输入管家（批次 80，2026-12-14 从 main.gd 分权）：键盘 + 虚拟摇杆的方向/力度读取。
# 只读不改：转多快、游多快由鱼按体型自己算，这里只产出「玩家想要的方向」。
# RefCounted 组件：main 声明成员即实例化，_init 注入 zhu_chang（摇杆节点从 zhu_chang.yao_gan 读）。

var zhu_chang: Node2D = null  # 反向引用主场景（main.gd 在 _init 注入）


func jian_pan_fang_xiang() -> Vector2:
	# PC 键盘原始方向（未归一化）；零向量 = 没按键
	var jian_pan := Vector2(
		(1.0 if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT) else 0.0)
		- (1.0 if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT) else 0.0),
		(1.0 if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
		- (1.0 if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP) else 0.0)
	)
	return jian_pan


func du_qu_fang_xiang() -> Vector2:
	# PC 键盘控制：WASD/方向键全构建生效（键盘优先覆盖摇杆，松开回落摇杆）；手机版无键盘不受影响
	var jian_pan := jian_pan_fang_xiang()
	if jian_pan.length() > 0.0:
		return jian_pan.normalized()  # 键盘优先：按下时覆盖摇杆，松开回到摇杆
	return zhu_chang.yao_gan.fang_xiang


func du_qu_tui_du() -> float:
	# 输入力度 0~1（批次 E1 脱手瞄准分档，2026-11-27）：键盘没有力度概念，按了就是满力 1；
	# 摇杆 = 摇杆头偏移 ÷ 底板半径（轻推小、推满 1）。只在瞄准态由落点指示器读
	return 1.0 if jian_pan_fang_xiang() != Vector2.ZERO else zhu_chang.yao_gan.tui_du()
