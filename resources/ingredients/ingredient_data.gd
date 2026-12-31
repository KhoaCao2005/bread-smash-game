class_name IngredientData
extends Resource

enum Kind {
	MEAT,
	CHEESE,
	CHILLI,
	WALNUT,
	SHRIMP,
	SAUCE_SLOW,
	SAUCE_CLEAN,
}

@export var display_name: String = "Ingredient"
@export var kind: Kind = Kind.MEAT
@export var texture: Texture2D
@export var fallback_color: Color = Color(0.85, 0.35, 0.35)
@export var hitbox_size: Vector2 = Vector2(16, 16)
@export var score_value: int = 10
@export var trash_on_miss: int = 1
@export var fall_speed: float = 65.0
@export var requires_charge: bool = false
@export var zigzag_speed: float = 68.0
@export var zigzag_interval: float = 0.6
