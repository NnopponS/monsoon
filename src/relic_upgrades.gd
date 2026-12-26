class_name RelicUpgrades
extends RefCounted
## Permanent gear upgrades bought with Brass Spirit Relics (relic_count) found in cursed/padlocked stashes.

const UPGRADES: Array[Dictionary] = [
	{
		"id": "upg_pipe",
		"cost": 1,
		"th": "ท่อนเหล็กลงอาคม",
		"en": "Sacred-Wrapped Pipe",
		"desc_th": "พันสายสิญจน์แน่นรอบท่อเหล็ก — แรงกระแทกและความเสียหายเสถียรภาพผี +30%",
		"desc_en": "Cord-bound dockyard pipe — +30% spirit stability damage & knockback.",
	},
	{
		"id": "upg_knife",
		"cost": 1,
		"th": "มีดอีโต้อาคม",
		"en": "Consecrated E-To Knife",
		"desc_th": "คริติคอลจังหวะ 3 และปัดสวน (Parry) แรงขึ้น +35% และตัดแม่กุญแจกล่องล็อกได้ทันที",
		"desc_en": "+35% crit/parry stability damage and slices padlocked stashes cleanly.",
	},
	{
		"id": "upg_flare",
		"cost": 2,
		"th": "ปืนพลุแฝด",
		"en": "Twin-Chamber Flare",
		"desc_th": "พลุเผาไหม้นานขึ้น +40% และมีโอกาส 30% ไม่เสียลูกพลุเมื่อยิง",
		"desc_en": "+40% flare burn duration and 30% chance to spare the shell.",
	},
	{
		"id": "upg_lantern",
		"cost": 1,
		"th": "ตะเกียงพายุเสริมรังผึ้ง",
		"en": "Reinforced Storm Lantern",
		"desc_th": "ประหยัดน้ำมันตะเกียง -30% และส่องไกลขึ้น +4 ม.",
		"desc_en": "-30% lamp oil drain and +4m high-beam lantern range.",
	},
]


static func all() -> Array[Dictionary]:
	return UPGRADES


static func find(uid: String) -> Dictionary:
	for u in UPGRADES:
		if str(u["id"]) == uid:
			return u
	return {}


static func can_buy(uid: String, rpg) -> bool:
	if rpg == null:
		return false
	if rpg.unlocked_upgrades.has(uid):
		return false
	var u := find(uid)
	if u.is_empty():
		return false
	return int(rpg.relic_count) >= int(u["cost"])


static func buy(uid: String, rpg, host = null) -> bool:
	if not can_buy(uid, rpg):
		return false
	var u := find(uid)
	var cost := int(u["cost"])
	rpg.relic_count = maxi(0, int(rpg.relic_count) - cost)
	rpg.unlocked_upgrades[uid] = true
	if host != null:
		if rpg.has_method("add_xp"):
			rpg.add_xp(50, host, host.t("อัปเกรดเครื่องราง: " + str(u["th"]), "Upgraded: " + str(u["en"])))
		if host.ambience and host.ambience.has_method("play_sfx"):
			host.ambience.play_sfx("res://assets/audio/ward_chime.ogg", -5.0, 0.04, 0.08)
		if host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
			host.rpg_ui.show_toast(host.t("อัปเกรดสำเร็จ: %s" % u["th"], "UPGRADED: %s" % u["en"]), "level")
		if host.has_method("save_game"):
			host.save_game()
	return true
