extends RefCounted
## The playable progression for SCN-M01–M03. Data only: usable without a renderer.
var stage := "entry"
var facts := {}
var trust := 0
var choice := ""
var attempts := 0
var result := ""
var last_error := ""
var pulse_index := 0
var pulse_progress := 0.0
const CORRECT := {"ledger":"last_truck","notice":"upper_only","crate":"lower_three"}

func enter_market() -> bool:
	if stage != "entry": return false
	stage = "meet"
	return true

func meet() -> bool:
	if stage != "meet": return false
	stage = "investigate"
	return true

func mark_fact(source:String, fact:String) -> bool:
	if stage != "investigate" or not CORRECT.has(source): return false
	if fact != CORRECT[source]:
		last_error = source
		attempts += 1
		return false
	facts[source] = fact
	if facts.size() == CORRECT.size(): stage = "compare"
	return true

func deduce(conclusion:String) -> bool:
	if stage != "compare": return false
	if conclusion != "received_after":
		attempts += 1
		return false
	stage = "decide"
	return true

func decide(value:String) -> bool:
	if stage != "decide" or value not in ["copy","publish"]: return false
	choice = value
	trust = 1 if value == "copy" else 0
	stage = "listen"
	return true

func tune(channel:int) -> bool:
	if stage != "listen": return false
	if channel != [2,1,3][pulse_index]:
		pulse_index = 0
		attempts += 1
		return false
	pulse_index += 1
	if pulse_index == 3: stage = "rally"
	return true

func finish() -> bool:
	if stage != "rally": return false
	stage = "done"
	result = "witness" if choice == "copy" else "broadcast"
	return true
