class_name Placeholder
static func visual_for(item: ItemData) -> Node3D: return item.hand_scene.instantiate() as Node3D if item.hand_scene != null else null
