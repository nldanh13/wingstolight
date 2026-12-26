extends TestCase
## Các hiệu ứng vẽ trước lúc vào đảo: dựng được, và đủ những thứ rồng chọc phá, rơi xuống nước sẽ dùng.


func test_every_island_effect_is_drawn_ahead() -> void:
	var shaders: Array[Shader] = []
	var ice: bool = false
	var water: bool = false
	var bits: int = 0
	for make: Callable in FirstDraw.samples():
		var before: int = Node.get_orphan_node_ids().size()
		var node: Node3D = make.call()
		check(node != null, "a sample builds nothing")
		ice = ice or node is IceBlock
		water = water or node is WaterFx
		if node is PrankFx:
			bits += 1
		elif node is MeshInstance3D and (node as MeshInstance3D).material_override is ShaderMaterial:
			shaders.append(((node as MeshInstance3D).material_override as ShaderMaterial).shader)
		node.free()
		equal(Node.get_orphan_node_ids().size(), before, "%s left orphan nodes" % make.get_method())
	equal(bits, PrankFx.LOOKS.size())
	check(ice, "the ice block is not drawn ahead")
	check(water, "the splash is not drawn ahead")
	check(shaders.has(FxPool.shader("breath")), "the breath stream is not drawn ahead")
	check(shaders.has(TailFire.FIRE), "the flame is not drawn ahead")
