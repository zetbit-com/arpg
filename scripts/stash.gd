extends RefCounted
## A big chest shared by all characters of this player. Opened from the bag, or at the chest in the hideout.

const SIZE := 120

static var items: Array = []


## Test characters (F1) have a stash of their own, so they do not fill the real one.
static func _file() -> String:
	return Save.path("stash_test.cfg") if Save.info().get("test", false) else Save._start() + "stash.cfg"


static func open() -> void:
	items = []
	var file := ConfigFile.new()
	if Save.fetch(file, _file()) == OK:
		items = file.get_value("stash", "items", [])
	items.resize(SIZE)
	for i in SIZE:
		if items[i] == null:
			items[i] = {}
		Gems.replace_old_gem(items[i])
		if items[i].get("kind", "") == "gear":
			Gear.update_old(items[i])


static func _save() -> bool:
	var file := ConfigFile.new()
	file.set_value("stash", "items", items)
	return Save.store(file, _file()) == OK


## A whole stack from the bag. It leaves the bag only after it is saved here.
## place: where to put it, when that one is free.
static func put(bag_slot: int, place := -1) -> void:
	var item: Dictionary = Gems.bag[bag_slot]
	if item.is_empty():
		return
	var spot := _same(item)
	if spot < 0 and items.find({}) < 0:
		Gems.message.emit("Your stash is full")
		return
	if spot >= 0:
		items[spot].count += item.count
	else:
		var copy := item.duplicate(true)
		copy.erase("new")
		items[place if place >= 0 and items[place].is_empty() else items.find({})] = copy
	if not _save():
		Gems.message.emit("The stash could not be saved")
		open()
		return
	Gems.bag[bag_slot] = {}
	Sound.play("socket")
	Gems.save_bag()


static func move(from: int, to: int) -> void:
	if from == to:
		return
	var item: Dictionary = items[from]
	items[from] = items[to]
	items[to] = item
	Sound.play("socket")
	_save()


## The whole stack on the ground.
static func throw_out(spot: int) -> void:
	var item: Dictionary = _leave(spot)
	if item.is_empty():
		return
	Sound.play("roll")
	Net.local_hero.throw_away(item)


## place: the bag slot to put it in, when that one is free.
static func take(spot: int, place := -1) -> void:
	if items[spot].is_empty():
		return
	if not Gems.has_room(items[spot]):
		Gems.message.emit("Your bag is full")
		return
	var item := _leave(spot)
	if item.is_empty():
		return
	if place >= 0 and Gems.bag[place].is_empty() and Gems.find_same(item) < 0 and (item.kind == "gear") == (place < Gems.GEAR_SLOTS):
		Gems.bag[place] = item.duplicate(true)
		Gems.save_bag()
	else:
		Gems.add_item(item)
	Sound.play("socket")


## Takes it out of the chest. {} = there is nothing, or the stash could not be saved, then it stays.
static func _leave(spot: int) -> Dictionary:
	var item: Dictionary = items[spot]
	if item.is_empty():
		return {}
	items[spot] = {}
	if not _save():
		items[spot] = item
		Gems.message.emit("The stash could not be saved")
		return {}
	return item


static func _same(item: Dictionary) -> int:
	if Gems.is_single(item):
		return -1
	for i in items.size():
		var other: Dictionary = items[i]
		if not other.is_empty() and other.kind == item.kind and other.id == item.id and other.level == item.level \
				and Gems.sockets_of(other) == Gems.sockets_of(item):
			return i
	return -1
