extends SceneTree
## Run with: godot --headless --path . --script res://tests/ch1_market_verdict.gd
const Verdict = preload("res://src/ch1_market_verdict.gd")
var failed := 0
var total := 0

func check(condition: bool, label: String) -> void:
	total += 1
	if not condition:
		failed += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	for th: bool in [true, false]:
		var opts := Verdict.options(th)
		var ids := []
		for item: Array in opts:
			ids.append(item[0])
		check(ids == ["boat_rescue","received_after","same_person"], "IDs and order: " + str(th))
		var supported := String(opts[1][1]).to_lower()
		check(("ท่าล่าง" in supported if th else "lower pier" in supported), "location of rice receipt")
		check(("หลังรถ" in supported if th else "after the last truck" in supported), "reference event is truck, not all-clear")
		check(("ข้าว" in supported if th else "rice" in supported), "supported subject is rice")
		var retry_text := Verdict.retry(th).to_lower()
		check(("ใบรับข้าว" in retry_text if th else "receipt" in retry_text), "retry points to a physical record")
		var decision_text := Verdict.decision(th).to_lower()
		check(("ชื่อ" in decision_text and "อ่านไม่ออก" in decision_text if th else "name" in decision_text and "can't read" in decision_text), "decision keeps recipient unknown")
		var copied := Verdict.recapitulation(th, true).to_lower()
		var broadcast := Verdict.recapitulation(th, false).to_lower()
		check(("สำเนา" in copied if th else "copy" in copied), "M06 copy branch retained")
		check(("ประกาศ" in broadcast if th else "broadcast" in broadcast), "M06 broadcast branch retained")
		for line in [supported, retry_text, decision_text, copied, broadcast]:
			for claim in ["after the all-clear", "forged", "20:18", "21:18", "หลังรายงานว่าอพยพครบ", "ปลอมรายงาน", "๒๐.๑๘", "๒๑.๑๘"]:
				check(not String(line).contains(claim), "unsupported claim or unobserved record: " + claim)
	print("M05 verdict: %d/%d passed" % [total-failed,total])
	quit(1 if failed else 0)
