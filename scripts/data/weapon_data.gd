class_name WeaponData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var weapon_type: String = "sword"
@export var rank: int = 1
@export var shop_rank: int = 0
@export var obtain_method: String = "shop"
@export var price: int = 0
@export var hp: int = 0
@export var sp: int = 0
@export var atk: int = 0
@export var def: int = 0
@export var int_stat: int = 0
@export var res: int = 0
@export var hit: int = 0
@export var spd: int = 0
@export var mv: int = 0
@export var jm: int = 0
@export var crt: int = 0
@export var attack_range: int = 1
@export var other: String = ""
@export var flavor_text: String = ""


func stat_block() -> Dictionary:
	return {
		"hp": hp, "sp": sp, "atk": atk, "def": def,
		"int": int_stat, "res": res, "hit": hit, "spd": spd,
	}


static func from_dict(data: Dictionary) -> WeaponData:
	var w := WeaponData.new()
	w.id = String(data.get("id", ""))
	w.display_name = String(data.get("name", data.get("display_name", "")))
	w.weapon_type = String(data.get("type", data.get("weapon_type", "sword")))
	w.rank = int(data.get("rank", 1))
	var shop: Variant = data.get("shop_rank", 0)
	w.shop_rank = 0 if shop == null else int(shop)
	w.obtain_method = String(data.get("obtain_method", "shop"))
	var price_v: Variant = data.get("price", 0)
	w.price = 0 if price_v == null else int(price_v)
	var stats := JsonLoader.as_dict(data.get("stats", {}))
	w.hp = int(stats.get("hp", 0))
	w.sp = int(stats.get("sp", 0))
	w.atk = int(stats.get("atk", 0))
	w.def = int(stats.get("def", 0))
	w.int_stat = int(stats.get("int", stats.get("int_stat", 0)))
	w.res = int(stats.get("res", 0))
	w.hit = int(stats.get("hit", 0))
	w.spd = int(stats.get("spd", 0))
	w.mv = int(data.get("mv", 0))
	w.jm = int(data.get("jm", 0))
	w.crt = int(data.get("crt", 0))
	w.attack_range = int(data.get("range", 1))
	var other_v: Variant = data.get("other", "")
	w.other = "" if other_v == null else String(other_v)
	w.flavor_text = String(data.get("flavor_text", ""))
	return w
