class_name BuildPanel
extends PanelContainer
## Overview of the current run: picked cards (grouped, with counts) and the
## important stats. Used by the hold-Tab overlay and the pause menu.

const ELEMENT_ORDER: Array[StringName] = [&"fire", &"ice", &"electro"]
const HEADER_COLOR := Color(1.0, 0.85, 0.4)
const DIM_COLOR := Color(0.7, 0.7, 0.75)
const FONT_SIZE := 14
const HEADER_SIZE := 18

@onready var rows: VBoxContainer = %Rows


func _ready() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.08, 0.1, 0.85)
	box.border_color = Color(0.4, 0.4, 0.45)
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(12)
	add_theme_stylebox_override("panel", box)


func refresh(stats: PlayerStats) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()
	if stats == null:
		return
	_add_build(stats)
	rows.add_child(HSeparator.new())
	_add_stats(stats)


# --- Build ------------------------------------------------------------------

func _add_build(stats: PlayerStats) -> void:
	_label("Build", HEADER_COLOR, HEADER_SIZE)
	if stats.picked_cards.is_empty():
		_label("No cards yet", DIM_COLOR)
		return
	# Group by card, keep the order of the first pick
	var order: Array[StatUpgrade] = []
	var counts := {}
	for card in stats.picked_cards:
		if not counts.has(card.resource_path):
			order.append(card)
			counts[card.resource_path] = 0
		counts[card.resource_path] += 1

	for element in _owned_elements(stats):
		var color := ElementFx.color(element)
		_label("%s · Tier %d" % [String(element).capitalize(), stats.element_level(element)], color, FONT_SIZE + 2)
		for card in order:
			if card is ElementUpgrade and card.element == element:
				_label("  " + _card_text(card, counts), color.lightened(0.4))

	var stat_cards := order.filter(func(card): return not card is ElementUpgrade)
	if not stat_cards.is_empty():
		_label("Upgrades", Color.WHITE, FONT_SIZE + 2)
		for card in stat_cards:
			_label("  " + _card_text(card, counts), DIM_COLOR)


func _owned_elements(stats: PlayerStats) -> Array[StringName]:
	var result: Array[StringName] = []
	for element in ELEMENT_ORDER:
		if stats.has_element(element):
			result.append(element)
	for element in stats.elements:  # elements added later that aren't in ELEMENT_ORDER
		if not element in result:
			result.append(element)
	return result


func _card_text(card: StatUpgrade, counts: Dictionary) -> String:
	var count: int = counts[card.resource_path]
	return card.title if count == 1 else "%s x%d" % [card.title, count]


# --- Stats ------------------------------------------------------------------

func _add_stats(stats: PlayerStats) -> void:
	_label("Stats", HEADER_COLOR, HEADER_SIZE)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	rows.add_child(grid)

	_row(grid, "HP", "%d / %d" % [ceili(stats.health), roundi(stats.max_health)])
	_row(grid, "Damage", _num(stats.get_total_damage()))
	_row(grid, "Damage %", _pct(stats.damage_multiplier))
	_row(grid, "Attack speed", "%s /s" % _num(stats.attack_speed))
	_row(grid, "Pierce", str(stats.pierce))
	_row(grid, "Move speed", _num(stats.movement_speed))
	_row(grid, "Pickup radius", _num(stats.pickup_radius))
	_row(grid, "XP gain", _pct(stats.xp_gain))
	if stats.elemental_damage > 0.0:
		_row(grid, "Elemental dmg", "+" + _num(stats.elemental_damage))

	if stats.has_element(&"fire"):
		var color := ElementFx.color(&"fire")
		_row(grid, "Burn dmg/s", _num(stats.get_burn_dps() * stats.burn_tick_rate), color)
		_row(grid, "Burn duration", "%ss" % _num(stats.burn_duration), color)
		_row(grid, "Burn stacks", "max %d" % stats.burn_max_stacks, color)
		if stats.explosion_radius > 0.0:
			_row(grid, "Explosion dmg", _num(stats.get_elemental_damage(stats.explosion_damage)), color)
		if stats.bonus_vs_burning > 0.0:
			_row(grid, "vs burning", "+" + _pct(stats.bonus_vs_burning), color)

	if stats.has_element(&"ice"):
		var color := ElementFx.color(&"ice")
		_row(grid, "Slow", _pct(stats.slow_amount), color)
		if stats.frost_trail:
			_row(grid, "Icy ground", "%s dmg/s, size %s" % [
				_num(stats.get_elemental_damage(stats.frost_ground_dps)), _pct(stats.frost_patch_scale)], color)
		if stats.freeze_duration > 0.0:
			_row(grid, "Freeze", "%ss" % _num(stats.freeze_duration), color)
		if stats.shard_count > 0:
			_row(grid, "Ice shards", "%d, %d px" % [
				stats.shard_count, roundi(PlayerStats.SHARD_BASE_RANGE + stats.shard_range_bonus)], color)
		if stats.shatter_bonus > 0.0:
			_row(grid, "Shatter", "+" + _pct(stats.shatter_bonus), color)

	if stats.has_element(&"electro"):
		var color := ElementFx.color(&"electro")
		_row(grid, "Jumps", str(stats.chain_count), color)
		_row(grid, "Jump dmg", _pct(stats.chain_damage_ratio), color)
		if stats.thunder_damage > 0.0:
			_row(grid, "Thunderstrike", "%s every %d hits" % [
				_num(stats.get_elemental_damage(stats.thunder_damage)), PlayerStats.THUNDER_HITS], color)


# --- Helpers ----------------------------------------------------------------

func _label(text: String, color := Color.WHITE, size := FONT_SIZE, parent: Node = null) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	(parent if parent else rows).add_child(label)
	return label


func _row(grid: GridContainer, name: String, value: String, color := Color.WHITE) -> void:
	_label(name, DIM_COLOR, FONT_SIZE, grid)
	_label(value, color, FONT_SIZE, grid)


func _num(value: float) -> String:
	var text := "%.1f" % value
	return text.trim_suffix(".0")


func _pct(ratio: float) -> String:
	return "%d%%" % roundi(ratio * 100.0)
