class_name ItemData extends Resource
enum Category { WEAPON, COMPONENT }
enum IconShape { BOX, BAR }
enum MeshKind { BOX, CYLINDER }
var id := &""; var display_name := ""; var description := ""; var ammo_item_id := &""; var damage := 24.0; var attack_cooldown := 0.09
var magazine_size := 30; var attack_range := 60.0; var spread_degrees := 2.2; var projectile_speed := 60.0; var knockback := 1.0; var dismember := 0.0
var dismember_range := 0.0; var pellet_count := 1; var automatic := true; var sell_value := 1; var buy_price := 1; var unlock_tier := 0; var world_scene: PackedScene
var hand_scene: PackedScene; var hand_offset := Vector3.ZERO; var tp_hold_offset := Vector3.ZERO; var icon: Texture2D; var category := Category.WEAPON; var max_stack := 1
var long_gun := true; var gun := false; var illegal := false; var tint := Color.WHITE; var icon_shape := IconShape.BOX; var mesh_kind := MeshKind.BOX; var mesh_size := Vector3.ONE
func is_gun() -> bool: return gun
func uses_magazine() -> bool: return magazine_size > 0
