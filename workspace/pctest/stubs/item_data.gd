class_name ItemData
extends Resource
enum Category { MATERIAL, COMPONENT, FOOD, TOOL, PLACEABLE, VALUABLE, WEAPON, ARMOR }
enum ArmorSlot { NONE, HEAD, BODY, LEGS, BOOTS, CHEST, LEGS_ARMOR, GLOVES, GLASSES, MASK }
@export var id: StringName
@export var display_name := ""
@export var description := ""
@export var category: Category = Category.MATERIAL
@export var armor_slot: ArmorSlot = ArmorSlot.NONE
@export var damage_reduction := 0.0
@export var max_durability := 0.0
@export var armor_scene: PackedScene
@export var world_scene: PackedScene
@export var max_stack := 10
@export var buy_price := 0
@export var sell_value := 0
@export var is_scrappable := true
@export var icon: Texture2D
var carry_only := false
func is_carry_only() -> bool:
	return carry_only
static func wears(_id: StringName) -> bool:
	return false
