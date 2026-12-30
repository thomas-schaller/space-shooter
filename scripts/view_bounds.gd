extends RefCounted


static func visible_world_rect(node: CanvasItem) -> Rect2:
	return node.get_canvas_transform().affine_inverse() * node.get_viewport_rect()
