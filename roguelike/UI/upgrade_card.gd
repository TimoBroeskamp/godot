extends Button
## One clickable card on the level-up screen.

@onready var icon_rect: TextureRect = %Icon
@onready var title_label: Label = %Title
@onready var description_label: Label = %Description


func setup(upgrade: StatUpgrade) -> void:
	title_label.text = upgrade.title
	description_label.text = upgrade.description
	icon_rect.texture = upgrade.icon
	icon_rect.visible = upgrade.icon != null
	if upgrade is ElementUpgrade:
		title_label.add_theme_color_override("font_color", ElementFx.color(upgrade.element))
