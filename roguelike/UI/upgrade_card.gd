extends Button
## One clickable card on the level-up screen.

@onready var icon_rect: TextureRect = %Icon
@onready var rarity_label: Label = %Rarity
@onready var title_label: Label = %Title
@onready var description_label: Label = %Description


func setup(upgrade: StatUpgrade, stats: PlayerStats = null) -> void:
	title_label.text = upgrade.title
	description_label.text = upgrade.description
	icon_rect.texture = upgrade.icon
	icon_rect.visible = upgrade.icon != null
	if upgrade is ElementUpgrade:
		title_label.add_theme_color_override("font_color", ElementFx.color(upgrade.element))
	var rarity_color: Color = StatUpgrade.RARITY_COLORS[upgrade.rarity]
	rarity_label.text = StatUpgrade.RARITY_NAMES[upgrade.rarity]
	# Repeatable augments: show how often it was already picked
	if stats and upgrade is ElementUpgrade and upgrade.repeatable:
		var picks: int = upgrade.times_taken(stats)
		if picks > 0:
			rarity_label.text += " · x%d" % picks
	rarity_label.add_theme_color_override("font_color", rarity_color)
	_apply_border(rarity_color)


## Colored border by rarity, a bit brighter on hover/focus.
func _apply_border(color: Color) -> void:
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.1, 0.1, 0.12, 0.95) if state != "pressed" else Color(0.18, 0.18, 0.22, 0.95)
		box.border_color = color if state == "normal" else color.lightened(0.35)
		box.set_border_width_all(2 if state == "normal" else 4)
		box.set_corner_radius_all(4)
		add_theme_stylebox_override(state, box)
