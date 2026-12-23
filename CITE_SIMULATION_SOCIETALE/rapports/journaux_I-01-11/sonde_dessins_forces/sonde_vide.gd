extends SceneTree
var n := 0
var t := 0.0
var f := 0
func _initialize() -> void:
	RenderingServer.frame_pre_draw.connect(func(): n += 1)
	var cam := Camera3D.new()
	root.add_child(cam)
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.position = Vector3(0, 0, -3)
	root.add_child(m)
	Engine.max_fps = 20
func _process(d: float) -> bool:
	t += d
	f += 1
	if f == 20:
		RenderingServer.render_loop_enabled = false
		n = 0
		print("coupé à t=%.1f" % t)
	if t > 12.0:
		print("SONDE moteur seul : %d dessins en %d images après la coupure" % [n, f - 20])
		quit()
	return false
