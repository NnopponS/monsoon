extends RefCounted
## Finite dry-cell economy data. Pure and deterministic: cache payloads are fixed
## by public cache ID rather than the host run seed, so solo guests and the host's
## authoritative mirror reach the same result without replicating the RPG seed.
const ECONOMY_VERSION := 1
const START_RESERVE := 2
const MAX_RESERVE := 12
const MERCHANT_STOCK := 3
const FALLBACK_BASE_COOLDOWN := 1.55
const FALLBACK_MIN_COOLDOWN := 0.90
const FALLBACK_MAX_COOLDOWN := 2.80

# Seven cell-equivalents across the twelve one-shot caches. Sealed cases carry
# most of the supply because they require the tactile mechanism; two loose
# caches teach that field salvage can contain power as well as tape.
const CACHE_CELL_COUNTS := {
	"stash-0":2,
	"stash-2":1,
	"stash-3":1,
	"stash-6":1,
	"stash-8":1,
	"stash-9":1
}

static func valid_cache_id(id:String) -> bool:
	if not id.begins_with("stash-"): return false
	var suffix := id.trim_prefix("stash-")
	if not suffix.is_valid_int(): return false
	var index := int(suffix)
	return index>=0 and index<12 and id=="stash-"+str(index)

static func cache_cells(id:String) -> int:
	if not valid_cache_id(id): return 0
	return clampi(int(CACHE_CELL_COUNTS.get(id,0)),0,2)

static func bounded_int(value:Variant,fallback:int,hi:int,lo:int=0) -> int:
	if typeof(value)!=TYPE_INT and typeof(value)!=TYPE_FLOAT: return fallback
	if not is_finite(float(value)): return fallback
	return clampi(int(value),lo,hi)

static func total_cache_cells() -> int:
	var total := 0
	for id in CACHE_CELL_COUNTS: total += int(CACHE_CELL_COUNTS[id])
	return total

static func fallback_cooldown(energy_rate:Variant,difficulty_mult:Variant) -> float:
	var rate := 22.0
	if energy_rate is float or energy_rate is int:
		if is_finite(float(energy_rate)): rate=float(energy_rate)
	var difficulty := 1.0
	if difficulty_mult is float or difficulty_mult is int:
		if is_finite(float(difficulty_mult)): difficulty=float(difficulty_mult)
	# Existing class energy values were charge-per-second in the regenerating
	# system. In the finite system they tune only the hand-cranked emergency
	# recovery; they never create powered ammunition.
	var role_factor := clampf(rate/22.0,0.80,1.35)
	return clampf(FALLBACK_BASE_COOLDOWN/(role_factor*maxf(0.05,difficulty)),FALLBACK_MIN_COOLDOWN,FALLBACK_MAX_COOLDOWN)
