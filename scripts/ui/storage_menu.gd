class_name StorageMenu
extends OverlayScreen
## A store's screen (opened from a Ranger House or an Exploration Ship): every item it keeps,
## how many are stored (shared by all of that kind on every island) and how many are carried,
## and one button to store everything carried. Nothing needs taking out: building, planting
## and the shovel use what's stored directly. Ranger Houses keep wood and saplings; Exploration Ships
## keep everything else (BuildingData.stores).

var _store: Building


func _enter_tree() -> void:
	add_to_group("storage_menu")


func _ready() -> void:
	super()
	_title.text = "Storage"


## Opens for `store`.
func open_for(store: Building) -> void:
	_store = store
	open()


func _fill() -> void:
	if not is_instance_valid(_store):
		return
	var data := _store.data
	_head(data.tier_textures[clampi(_store.tier, 1, data.tier_textures.size()) - 1] if not data.tier_textures.is_empty() else data.texture, "%s storage" % data.display_name)
	var carried := _store.storable_carried()
	var top := _row(_section(_content, "Bag"))
	top.add_child(_words("Building and planting use what's stored here, on any island.", 0.95, SOFT_INK))
	var all := _key("Store all (%d)" % carried)
	all.name = "StoreAll"
	all.disabled = carried <= 0
	all.pressed.connect(func() -> void:
		_store.store_all()
		refresh.call_deferred())
	top.add_child(all)
	var tiles := _grid(_content, 3, 2)
	for item: ItemData in _store.kept_items():
		tiles.add_child(_item(item))
	# More stored than there's room for now (e.g. sand kept in a Ranger House before ships held
	# it): it can be taken out at any store, so nothing is ever stuck.
	for item: ItemData in Building.storable_items():
		if item not in _store.kept_items() and Inventory.stored(item.id) > Building.storage_space(_store.get_tree(), item.id):
			tiles.add_child(_item(item))
	_even_out(tiles)


func _item(item: ItemData) -> Control:
	var space := Building.storage_space(_store.get_tree(), item.id)
	var stored := Inventory.stored(item.id)
	var tile := PanelContainer.new()
	tile.name = String(item.id)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	tile.add_child(row)
	row.add_child(light_tile(_picture(item.icon, 3.0)))
	var lines := _stack(row)
	var names := _row(lines)
	names.add_child(_words(item.display_name, 1.05, HEAD_INK))
	var amount := _words("%d / %d" % [stored, space], 1.05)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.size_flags_stretch_ratio = 0.6
	names.add_child(amount)
	lines.add_child(_bar(float(stored) / maxf(space, 1.0), 0.6, Color("e0b13e")))
	if Inventory.count(item.id) > 0:
		lines.add_child(_words("+ %d in your bag" % Inventory.count(item.id), 0.85, SOFT_INK))
	return tile
