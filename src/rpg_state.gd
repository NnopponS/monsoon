class_name RPGState
extends RefCounted
## Authoritative Open World RPG state for MONSOON (Ban Khlong Tan & Ta Lang, Oct 2004).
## Keeps party roster, 36 skills (4 members x 3 branches x 3 tiers), 4 signature tools,
## crafting, renewable supplies, district discovery, 10-ghost bestiary, lore notes,
## quest journal, and evidence board cleanly modularized from main.gd.

const PARTY_ORDER := ["ton", "khim", "aom", "ek"]
const TOOLS := ["tape", "bell", "lantern", "thread"]

const TRUST_BANDS := [
	{"min": 0, "max": 24, "id": "strained", "th": "ตึงเครียด", "en": "Strained", "col": "#b85540"},
	{"min": 25, "max": 49, "id": "guarded", "th": "ระแวดระวัง", "en": "Guarded", "col": "#d79841"},
	{"min": 50, "max": 74, "id": "cooperative", "th": "ร่วมมือ", "en": "Cooperative", "col": "#6da099"},
	{"min": 75, "max": 100, "id": "reconciled", "th": "ไว้ใจเต็มที่", "en": "Reconciled", "col": "#a8d4a0"},
]

const PARTY_META := {
	"ton": {
		"name_th": "ต้น", "name_en": "Ton", "age": 24,
		"role_th": "นักสืบเสียง · เครื่องอัดเทป", "role_en": "Sound Investigator · Tape",
		"bio_th": "ลูกชายช่างสมพร กลับมาพร้อมเทปที่มีเสียงน้องชาย ใช้เครื่องอัดแยกเสียงจริงกับเสียงลวง",
		"bio_en": "Somphon's son. Returned with a cassette bearing his missing brother's voice; reads tape splices and ambient echoes.",
		"affinity_th": "ความถนัด: เครื่องอัดเทป", "affinity_en": "Affinity: Tape Recorder",
		"tool": "tape",
	},
	"khim": {
		"name_th": "ขิม", "name_en": "Khim", "age": 24,
		"role_th": "อาสากู้ภัย · กระดิ่งทองเหลือง", "role_en": "Medic & Rescue · Brass Bell",
		"bio_th": "อดีตอาสากู้ภัยคืนน้ำท่วม ๒๕๔๖ ใช้กระดิ่งทองเหลืองเปิดช่องรักษาและคุมจังหวะทีม",
		"bio_en": "Former flood-night rescue volunteer. Uses the brass bell to interrupt lunges and shield triage.",
		"affinity_th": "ความถนัด: กระดิ่งและปฐมพยาบาล", "affinity_en": "Affinity: Brass Bell & Heal",
		"tool": "bell",
	},
	"aom": {
		"name_th": "อ้อม", "name_en": "Aom", "age": 23,
		"role_th": "พยานท้ายคุ้ง · ตะเกียงสะท้อน", "role_en": "Occult & Witness · Lantern",
		"bio_th": "ลูกสาวแม่คำแก้วแห่งบ้านท้ายคุ้ง จำชื่อผู้สูญหายได้แม่น ใช้ตะเกียงเปิดรอยอาคมและคราบน้ำผิดปกติ",
		"bio_en": "Daughter of Mae Khamkaew from the flooded bend. Her storm lantern exposes ritual residue and wards.",
		"affinity_th": "ความถนัด: ตะเกียงและการจำชื่อ", "affinity_en": "Affinity: Storm Lantern & Names",
		"tool": "lantern",
	},
	"ek": {
		"name_th": "เอก", "name_en": "Ek", "age": 25,
		"role_th": "ช่างไฟ · สายสิญจน์และลวดทองแดง", "role_en": "Engineer & Trapper · Thread/Copper",
		"bio_th": "ช่างไฟท้องถิ่นผู้เดินวงจรสำรองคืนเกิดเหตุ ชำนาญกับดักทองแดง เขตกันภัย และงานซ่อมฉุกเฉิน",
		"bio_en": "Local electrician who wired the backup circuit. Crafts sturdy copper snares and bypass repairs.",
		"affinity_th": "ความถนัด: สายสิญจน์และลวดทองแดง", "affinity_en": "Affinity: Thread & Copper Wire",
		"tool": "thread",
	},
}

## 36 skills (4 party members x 3 branches x 3 tiers) — matching 01_DESIGN_BIBLE_TH.md §9.5
const SKILLS := {
	"ton": [
		{"id": "ton_echo_1", "branch": "echo", "b_th": "สายสะท้อนเสียง", "b_en": "Echo", "tier": 1, "req": "", "th": "ย้อนเสียงเทป", "en": "Echo Trace", "desc_th": "ขยายระยะตรวจจับเสียงผิดปกติของเครื่องอัด +5 ม.", "desc_en": "Extends Tape Echo Trace reveal radius by +5m."},
		{"id": "ton_echo_2", "branch": "echo", "b_th": "สายสะท้อนเสียง", "b_en": "Echo", "tier": 2, "req": "ton_echo_1", "th": "ตัดจังหวะ", "en": "Rhythm Break", "desc_th": "Echo Trace ชะงักผีนานขึ้น +2.0 วินาที", "desc_en": "Echo Trace staggers sound-bound spirits +2.0s longer."},
		{"id": "ton_echo_3", "branch": "echo", "b_th": "สายสะท้อนเสียง", "b_en": "Echo", "tier": 3, "req": "ton_echo_2", "th": "คลื่นเงียบ", "en": "Dead Air", "desc_th": "ลดคูลดาวน์เครื่องอัดลง 35% และลดความหวาดผวาขณะใช้", "desc_en": "-35% Tape cooldown and lowers dread on activation."},
		{"id": "ton_surv_1", "branch": "survival", "b_th": "สายเอาตัวรอด", "b_en": "Survival", "tier": 1, "req": "", "th": "สตินิ่ง", "en": "Steady Nerves", "desc_th": "ความหวาดผวาเพิ่มขึ้นช้าลง 22%", "desc_en": "Dread builds 22% slower during hunts."},
		{"id": "ton_surv_2", "branch": "survival", "b_th": "สายเอาตัวรอด", "b_en": "Survival", "tier": 2, "req": "ton_surv_1", "th": "ถนอมถ่าน", "en": "Battery Saver", "desc_th": "ลดโอกาสเสียถ่านเมื่อใช้ Echo Trace ลง 35%", "desc_en": "35% chance Echo Trace spares the AA battery."},
		{"id": "ton_surv_3", "branch": "survival", "b_th": "สายเอาตัวรอด", "b_en": "Survival", "tier": 3, "req": "ton_surv_2", "th": "เท้าเบา", "en": "Light Feet", "desc_th": "เดินและวิ่งเร็วขึ้น +10% และลดการใช้สตามิน่า", "desc_en": "+10% move speed and lower swing stamina cost."},
		{"id": "ton_inv_1", "branch": "investigation", "b_th": "สายสืบสวน", "b_en": "Investigation", "tier": 1, "req": "", "th": "หูไวรอยต่อ", "en": "Splice Sense", "desc_th": "ได้ XP สืบสวนเพิ่ม +25% จากหลักฐานและบันทึก", "desc_en": "+25% Insight XP from evidence and lore notes."},
		{"id": "ton_inv_2", "branch": "investigation", "b_th": "สายสืบสวน", "b_en": "Investigation", "tier": 2, "req": "ton_inv_1", "th": "แยกชั้นเสียง", "en": "Audio Layering", "desc_th": "ขยายระยะเอื้อมสำรวจสิ่งของ +0.6 ม.", "desc_en": "+0.6m interaction and clue pickup reach."},
		{"id": "ton_inv_3", "branch": "investigation", "b_th": "สายสืบสวน", "b_en": "Investigation", "tier": 3, "req": "ton_inv_2", "th": "เทียบเวลา", "en": "Cross Reference", "desc_th": "เปิดรายละเอียดเบาะแสและคำเตือนผีทั้งหมดบนบอร์ด", "desc_en": "Highlights time contradictions and ghost clues on the board."},
	],
	"khim": [
		{"id": "khim_bell_1", "branch": "bell", "b_th": "สายกระดิ่ง", "b_en": "Bell", "tier": 1, "req": "", "th": "จังหวะขานรับ", "en": "Parry Cadence", "desc_th": "ขยายระยะกระดิ่งขับไล่ผี +2.5 ม.", "desc_en": "Expands Brass Bell pushback range by +2.5m."},
		{"id": "khim_bell_2", "branch": "bell", "b_th": "สายกระดิ่ง", "b_en": "Bell", "tier": 2, "req": "khim_bell_1", "th": "ระฆังสะกด", "en": "Stagger Chime", "desc_th": "เสียงกระดิ่งผลักผีแรงขึ้นและลดความหวาดผวา -12", "desc_en": "Bell pushes spirits harder and calms -12% dread."},
		{"id": "khim_bell_3", "branch": "bell", "b_th": "สายกระดิ่ง", "b_en": "Bell", "tier": 3, "req": "khim_bell_2", "th": "เสียงใส", "en": "Clear Ring", "desc_th": "ลดคูลดาวน์กระดิ่งลง 35%", "desc_en": "-35% Brass Bell cooldown."},
		{"id": "khim_med_1", "branch": "medic", "b_th": "สายปฐมพยาบาล", "b_en": "Medic", "tier": 1, "req": "", "th": "ทำแผลสนาม", "en": "Field Heal+", "desc_th": "ยาและสมุนไพรฟื้นฟูเลือดเพิ่ม +20 HP", "desc_en": "Healing items restore +20 additional HP."},
		{"id": "khim_med_2", "branch": "medic", "b_th": "สายปฐมพยาบาล", "b_en": "Medic", "tier": 2, "req": "khim_med_1", "th": "ช่วยนาทีสุดท้าย", "en": "Last Rescue", "desc_th": "ชุบชีวิตเมื่อหมดสติเร็วขึ้นและฟื้นเลือดเพิ่มเป็น 60%", "desc_en": "Faster auto-revive, restoring to 60% HP."},
		{"id": "khim_med_3", "branch": "medic", "b_th": "สายปฐมพยาบาล", "b_en": "Medic", "tier": 3, "req": "khim_med_2", "th": "มือหมอหมู่บ้าน", "en": "Village Medic", "desc_th": "ขิมช่วยฟื้นฟูเลือดให้ต้นช้า ๆ เมื่อเลือดต่ำกว่า 60%", "desc_en": "Khim gradually patches Ton up while under 60% HP."},
		{"id": "khim_tri_1", "branch": "triage", "b_th": "สายกู้ภัย", "b_en": "Triage", "tier": 1, "req": "", "th": "เช็กอาการ", "en": "Vital Check", "desc_th": "เพิ่มเลือดสูงสุดของทีม +15 HP", "desc_en": "+15 Max HP for Ton and party."},
		{"id": "khim_tri_2", "branch": "triage", "b_th": "สายกู้ภัย", "b_en": "Triage", "tier": 2, "req": "khim_tri_1", "th": "ลุยน้ำกู้คน", "en": "Flood Triage", "desc_th": "เดินแบกของหนักและลุยน้ำเร็วขึ้น +15%", "desc_en": "+15% speed while carrying bundles or coffins."},
		{"id": "khim_tri_3", "branch": "triage", "b_th": "สายกู้ภัย", "b_en": "Triage", "tier": 3, "req": "khim_tri_2", "th": "ปลอบพยาน", "en": "Calm Witness", "desc_th": "ลดความเสียหายจากผีขณะพักใกล้เพื่อน +15%", "desc_en": "-15% spirit contact damage when party stays close."},
	],
	"aom": [
		{"id": "aom_lant_1", "branch": "lantern", "b_th": "สายตะเกียง", "b_en": "Lantern", "tier": 1, "req": "", "th": "แสงแยงตา", "en": "Dazzle Flare", "desc_th": "ตะเกียงส่องแรงชะลอผีในระยะ 8 ม. ได้แรงขึ้น", "desc_en": "High-beam lantern slows spirits within 8m more strongly."},
		{"id": "aom_lant_2", "branch": "lantern", "b_th": "สายตะเกียง", "b_en": "Lantern", "tier": 2, "req": "aom_lant_1", "th": "ลำแสงขับเงา", "en": "Banish Beam", "desc_th": "เพิ่มระยะตะเกียงส่องสูงเป็น 24 ม.", "desc_en": "Extends high-beam lantern range to 24m."},
		{"id": "aom_lant_3", "branch": "lantern", "b_th": "สายตะเกียง", "b_en": "Lantern", "tier": 3, "req": "aom_lant_2", "th": "ไฟคุ้มศาล", "en": "Spirit Ward Light", "desc_th": "อยู่ใต้แสงตะเกียงส่องสูงช่วยลดความหวาดผวา", "desc_en": "High-beam steadies nerves and bleeds dread over time."},
		{"id": "aom_stf_1", "branch": "steadfast", "b_th": "สายตั้งมั่น", "b_en": "Steadfast", "tier": 1, "req": "", "th": "ประหยัดน้ำมัน", "en": "Lamp Economy", "desc_th": "ตะเกียงใช้น้ำมันก๊าดลดลง 35%", "desc_en": "-35% lamp oil consumption while high-beam is active."},
		{"id": "aom_stf_2", "branch": "steadfast", "b_th": "สายตั้งมั่น", "b_en": "Steadfast", "tier": 2, "req": "aom_stf_1", "th": "หลักยึดใจ", "en": "Fear Anchor", "desc_th": "ฟื้นตัวจากความหวาดผวาเร็วขึ้น +40%", "desc_en": "+40% faster dread recovery outside danger."},
		{"id": "aom_stf_3", "branch": "steadfast", "b_th": "สายตั้งมั่น", "b_en": "Steadfast", "tier": 3, "req": "aom_stf_2", "th": "พรศาลเพียงตา", "en": "Shrine Grace", "desc_th": "เพิ่มพลังเขตกันภัยสายสิญจน์ +1.5 ม.", "desc_en": "+1.5m radius for placed Sacred Thread wards."},
		{"id": "aom_occ_1", "branch": "occult", "b_th": "สายรู้เรื่องผี", "b_en": "Occult", "tier": 1, "req": "", "th": "ตาเห็นคราบ", "en": "Residue Sight", "desc_th": "ตรวจพบบันทึกและเบาะแสวิญญาณได้ไกลขึ้น", "desc_en": "Reveals spirit residue and lore glints from farther away."},
		{"id": "aom_occ_2", "branch": "occult", "b_th": "สายรู้เรื่องผี", "b_en": "Occult", "tier": 2, "req": "aom_occ_1", "th": "จำชื่อผู้ตาย", "en": "Name Recall", "desc_th": "ได้ความไว้ใจและ XP เพิ่มเมื่อปลดล็อกสารานุกรมผี", "desc_en": "+25 bonus Insight XP when logging a new ghost entry."},
		{"id": "aom_occ_3", "branch": "occult", "b_th": "สายรู้เรื่องผี", "b_en": "Occult", "tier": 3, "req": "aom_occ_2", "th": "เนตรพื้นบ้าน", "en": "Folklore Eye", "desc_th": "ลดความเสียหายจากวิญญาณลง 15% เมื่อมีบันทึกผี >= 4 ตน", "desc_en": "-15% spirit damage once 4+ ghosts are documented."},
	],
	"ek": [
		{"id": "ek_trap_1", "branch": "trap", "b_th": "สายกับดัก", "b_en": "Trap", "tier": 1, "req": "", "th": "มือหนัก", "en": "Heavy Hand", "desc_th": "ฟาดท่อนเหล็กและมีดแรงขึ้น +30%", "desc_en": "+30% melee pushback power."},
		{"id": "ek_trap_2", "branch": "trap", "b_th": "สายกับดัก", "b_en": "Trap", "tier": 2, "req": "ek_trap_1", "th": "วงลวดทองแดง", "en": "Copper Snare", "desc_th": "เขตกันภัยผลักผีแรงขึ้น +45%", "desc_en": "Wards and snares repel spirits +45% harder."},
		{"id": "ek_trap_3", "branch": "trap", "b_th": "สายกับดัก", "b_en": "Trap", "tier": 3, "req": "ek_trap_2", "th": "ฟาดต่อเนื่อง", "en": "Shock Follow", "desc_th": "ลดคูลดาวน์การฟาดอาวุธลง 20%", "desc_en": "-20% melee swing cooldown."},
		{"id": "ek_crf_1", "branch": "craft", "b_th": "สายช่างฝีมือ", "b_en": "Craft", "tier": 1, "req": "", "th": "เขตกันแน่นหนา", "en": "Strong Ward", "desc_th": "ลดโอกาสเสียสายสิญจน์เมื่อวางเขตกันภัย 35%", "desc_en": "35% chance to preserve sacred thread when binding a ward."},
		{"id": "ek_crf_2", "branch": "craft", "b_th": "สายช่างฝีมือ", "b_en": "Craft", "tier": 2, "req": "ek_crf_1", "th": "เป้ช่างใหญ่", "en": "Pack Mule", "desc_th": "เพิ่มความจุสูงสุดของถ่าน สายสิญจน์ และลวดทองแดง +4", "desc_en": "+4 max capacity for batteries, thread, and copper wire."},
		{"id": "ek_crf_3", "branch": "craft", "b_th": "สายช่างฝีมือ", "b_en": "Craft", "tier": 3, "req": "ek_crf_2", "th": "ซ่อมด่วน", "en": "Quick Repair", "desc_th": "เติมทรัพยากรที่จุดพักได้มากขึ้น 1 หน่วยต่อรอบ", "desc_en": "Village resupply stations yield +1 extra supply."},
		{"id": "ek_eng_1", "branch": "engineer", "b_th": "สายวิศวกร", "b_en": "Engineer", "tier": 1, "req": "", "th": "ไล่สายวงจร", "en": "Circuit Trace", "desc_th": "สตามิน่าสูงสุด +20 และฟื้นเร็วขึ้น", "desc_en": "+20 Max Stamina and faster stamina regen."},
		{"id": "ek_eng_2", "branch": "engineer", "b_th": "สายวิศวกร", "b_en": "Engineer", "tier": 2, "req": "ek_eng_1", "th": "อ่านแบบแปลน", "en": "Blueprint Eye", "desc_th": "ลดคูลดาวน์เขตกันภัยลง 30%", "desc_en": "-30% ward placement cooldown."},
		{"id": "ek_eng_3", "branch": "engineer", "b_th": "สายวิศวกร", "b_en": "Engineer", "tier": 3, "req": "ek_eng_2", "th": "บายพาสฉุกเฉิน", "en": "Emergency Bypass", "desc_th": "ได้เลือดสูงสุดเพิ่ม +10 และกันกระแทกจากกับดัก", "desc_en": "+10 Max HP and steady footing near the sluice."},
	],
}

## 7 Discoverable Open-World Districts (matching world coords in khlong_tan/outskirts/talang)
const DISTRICTS := [
	{"id": "market", "th": "ตลาดคลองตาล", "en": "Khlong Tan Market", "rect": Rect2(-12.0, -18.0, 24.0, 32.0), "travel": Vector3(0.0, 0.2, 6.0), "threat": 1, "desc_th": "ร้านป้ามะลิและตรอกตลาดริมน้ำ ฐานที่มั่นและจุดเสบียงหลัก", "desc_en": "Mali's grocery and wet riverside stalls. Party safe base and supply hub."},
	{"id": "village", "th": "บ้านท้ายคุ้ง · โรงสี · เนินตะวันตก", "en": "Village, Mill & West Ridge", "rect": Rect2(-48.0, 8.0, 102.0, 32.0), "travel": Vector3(0.0, 0.2, 22.0), "threat": 2, "desc_th": "เรือนเสาสูงหลากแบบ เนินสวนตะวันตก แอ่งน้ำท่วมตะวันออก และศาลเพียงตา", "desc_en": "Diverse enterable stilt houses, West Orchard Ridge, East Sunken Basin, and shrine."},
	{"id": "pump", "th": "โรงสูบน้ำ ๒ · สันเขาตะวันตก", "en": "Pump House 2 & West Hilltop", "rect": Rect2(-48.0, -18.0, 36.0, 26.0), "travel": Vector3(-10.2, 0.2, -5.8), "threat": 3, "desc_th": "จุดควบคุมประตูน้ำ ห้องลับใต้ดิน และจุดชมวิวสันเขาตะวันตก", "desc_en": "Backup sluice controls, hidden vault hatch, and West Hilltop overlook."},
	{"id": "tower", "th": "หอกระจายข่าว · ฝั่งเหนือ · หอคอย", "en": "North Bank, Tower & Watchtower", "rect": Rect2(-48.0, -46.0, 102.0, 28.0), "travel": Vector3(12.2, 0.2, -19.5), "threat": 2, "desc_th": "สะพานคลองเหนือ เนินหอกระจายข่าว และเนินหอคอยเฝ้าน้ำ", "desc_en": "North canal bridges, Broadcast Hill, West North Hamlet, and Flood Watchtower Hill."},
	{"id": "temple", "th": "วัดคลองตาล · เนินวัด", "en": "Wat Khlong Tan & Temple Hill", "rect": Rect2(-48.0, 40.0, 62.0, 24.0), "travel": Vector3(6.8, 0.2, 43.2), "threat": 2, "desc_th": "ศาลา เจดีย์เก่า สวนสมุนไพร และเนินวัดตะวันตก", "desc_en": "Quiet courtyard, stupa, herb garden, and western Temple Hill."},
	{"id": "school", "th": "โรงเรียนวัด · เนินครู", "en": "School & Teacher's Hill", "rect": Rect2(14.0, 40.0, 40.0, 24.0), "travel": Vector3(14.0, 0.2, 51.8), "threat": 2, "desc_th": "ห้องเรียนร้าง แผงวัดฝน และบ้านครูแย้มบนเนินตะวันออก", "desc_en": "Abandoned classroom, rain gauge panel, and Teacher's Hill houses."},
	{"id": "talang", "th": "บ้านตาล่าง · เนินดินแดง", "en": "Ta Lang & Red Mound Summit", "rect": Rect2(-48.0, 64.0, 102.0, 62.0), "travel": Vector3(5.6, 0.2, 75.5), "threat": 3, "desc_th": "ชุมชนใต้เขื่อน ฝั่งตะวันตก เรือนแพ และยอดเนินดินแดง", "desc_en": "Downstream settlement, enterable sheds, West-Bank Hamlet, and Red Mound Tier-2 Summit."},
]

## 10 Canon Ghosts for Bestiary (matching 01_DESIGN_BIBLE_TH.md §8)
const BESTIARY := [
	{"id": "g01", "code": "G01", "th": "พรายน้ำผู้รอเรือ", "en": "Phrai Nam (Waiting Water Spirit)", "zone_th": "ท่าน้ำล่าง · คลองตาล", "zone_en": "Lower Pier · Canal", "threat": 3, "tell_th": "เสียงเคาะ ๒-๑-๓ ผิวน้ำกระเพื่อมย้อนกระแส และแสงเขียวหม่น", "tell_en": "2-1-3 knocks, ripples moving against current, cold teal glow.", "counter_th": "เครื่องอัดเทป (Echo Trace) + คืนชื่อและของที่ฝากไว้", "counter_en": "Tape Recorder (Echo Trace) + returning their name and keepsake.", "lore_th": "วิญญาณผู้เสียชีวิตคืนน้ำท่วม ๒๕๔๖ บางตนร้องเตือน บางตนหลอกให้เดินลงน้ำลึก ไม่ใช่ทุกตนที่มุ่งร้าย", "lore_en": "Drowned souls from Oct 2003. Some warn, some lure; not every waiting spirit seeks harm."},
	{"id": "g02", "code": "G02", "th": "ผีตายโหงริมคัน", "en": "Bankside Violent Dead (Preta / Shade)", "zone_th": "แนวต้นไม้วัด · คันดิน", "zone_en": "Temple Treeline · Levee", "threat": 3, "tell_th": "เงาร่างสูงผิดส่วนใต้เงาไม้ เสียงหอบแหบใกล้แนวคัน", "tell_en": "Elongated silhouette in the treeline and dry gasping near the bank.", "counter_th": "กระดิ่งทองเหลืองขัดจังหวะ + ค้นหาความจริงจุดเกิดเหตุ", "counter_en": "Brass Bell interrupt + documenting the true site of death.", "lore_th": "ติดอยู่ในพื้นที่ที่ตัวเองเสียชีวิตอย่างกะทันหัน ไม่ไล่ข้ามเขตอย่างไร้เหตุผล", "lore_en": "Bound to the exact levee ground where tragedy struck; will not chase beyond its tether."},
	{"id": "g03", "code": "G03", "th": "ผีโขมด", "en": "Phi Khomot (Decoy Flame)", "zone_th": "ทุ่งนา · ริมทางเดินกลางคืน", "zone_en": "Paddy Edge · Night Trails", "threat": 2, "tell_th": "ดวงไฟกลมสีเหลืองส้มลอยนิ่งไม่มีเสาไม่มีควัน", "tell_en": "Floating amber flame with no post, wick, or smoke.", "counter_th": "วัดตำแหน่งด้วยเครื่องอัดเทป อย่าเดินตามแสงลวง", "counter_en": "Verify with Tape Recorder / Compass; never chase false lights.", "lore_th": "แสงลวงตาที่พาคนหลงไปขอบคลองหรือบานประตูที่ปิดตาย", "lore_en": "Deceptive swamp light leading walkers toward canal drop-offs and locked sluices."},
	{"id": "g04", "code": "G04", "th": "กระสือ (เงาหลายมือ)", "en": "Krasue / Wall-Shadow Hands", "zone_th": "ซอกบ้านท้ายคุ้ง · ทุ่งมืด", "zone_en": "Village Alleys · Dark Walls", "threat": 3, "tell_th": "เงามือเกาะผนังไม้เป็นจังหวะ และเสียงลมหายใจเหนือหลังคา", "tell_en": "Wall-flattened reaching shadows and rhythmic breath near the eaves.", "counter_th": "ตะเกียงส่องสูง (Banish Beam) และสืบหาหลักฐานจริงก่อนกล่าวหาคนเป็น", "counter_en": "High-beam Lantern dazzle; gather physical clues before accusing the living.", "lore_th": "เรื่องเล่าพื้นบ้านที่ต้องอาศัยการตามรอยและส่องแสงขับไล่ ไม่ใช่การไล่ล่าฆ่ากลางตลาด", "lore_en": "Nocturnal folklore presence driven off by bright light; tied to rumors among scared villagers."},
	{"id": "g05", "code": "G05", "th": "กระหัง", "en": "Krahang (Paddy Night Flyer)", "zone_th": "ทุ่งนากว้าง · คืนลมแรง", "zone_en": "Open Paddies · Storm Wind", "threat": 2, "tell_th": "เงาปีกกระด้งทาบบนเมฆฝนและเสียงลมแหวกก่อนโฉบ", "tell_en": "Winnowing-basket wings against storm clouds and sudden rushing wind.", "counter_th": "หลบใต้ชายคาและใช้กระดิ่งล่อเสียง", "counter_en": "Take cover beneath eaves and redirect with the Brass Bell.", "lore_th": "ตำนานชาวทุ่งที่ปรากฏเฉพาะคืนพายุแรง แยกจากคดีน้ำท่วมปี ๒๕๔๖", "lore_en": "Regional storm folklore stalking open rice fields, predating the 2003 flood."},
	{"id": "g06", "code": "G06", "th": "ผีอำ", "en": "Phi Am (Sleep Pressure)", "zone_th": "มุมพัก · ศาลาตอนดึก", "zone_en": "Rest Corner · Night Sala", "threat": 1, "tell_th": "เสียงฝนเปลี่ยนเป็นจังหวะหัวใจและลมหายใจข้างหู", "tell_en": "Rain cadence turns to slow heartbeat and shallow breath beside your ear.", "counter_th": "จับจังหวะเสียงและตั้งสติ ไม่ใช่ศัตรูที่ตีตายได้", "counter_en": "Audio rhythm and grounding breath; cannot be struck with weapons.", "lore_th": "อาการถูกกดทับในฝันหรือจุดพักชั่วคราว มักสะท้อนความรู้สึกผิดของต้นและทีม", "lore_en": "Waking-nightmare encounter tied to the party's hidden guilt and fatigue."},
	{"id": "g07", "code": "G07", "th": "เจ้าที่ / แม่ย่านาง", "en": "Chao Thi / Mae Ya Nang (Guardians)", "zone_th": "ศาลเพียงตา · หัวเรือ", "zone_en": "Spirit Shrine · Boat Bow", "threat": 0, "tell_th": "ควันธูปลอยตรงขึ้นและแสงเทียนนิ่งกลางลมฝน", "tell_en": "Incense smoke rises straight even in pouring monsoon wind.", "counter_th": "ถวายดอกไม้ ธูป เทียน ด้วยความเคารพ (ช่วยเพิ่มความไว้ใจและเขตคุ้มครอง)", "counter_en": "Tend with flowers, incense, and candle to earn trust and protective wards.", "lore_th": "วิญญาณคุ้มครองสถานที่และเรือ ไม่ใช่ศัตรู หากดูแลดีจะช่วยเปิดทางและลดภัย", "lore_en": "Neutral/protective place and vessel spirits. Honour them rather than fight."},
	{"id": "g08", "code": "G08", "th": "ผีผูกของ", "en": "Bound Keepsake Spirit", "zone_th": "ห้องลับใต้โรงสูบ · เนินดินแดง", "zone_en": "Hidden Chamber · Red Mound", "threat": 3, "tell_th": "เชือกดำ ด้ายสายสิญจน์ขาด และป้ายชื่อกระดาษเปียกฝน", "tell_en": "Blackened cords, scorched ash, and rain-smeared name tags.", "counter_th": "สายสิญจน์/ลวดทองแดงคลายปม + คืนของให้ครอบครัว", "counter_en": "Unbind with Sacred Thread kit + return belongings to living kin.", "lore_th": "ผู้ตายที่ถูกบังคับให้ยืนเฝ้าหลักฐานด้วยพิธีของพ่อครูเพ็ง ปลดได้ด้วยการคืนชื่อ", "lore_en": "Victims forced to guard evidence by Pheng's bindings; freed by truth and return."},
	{"id": "g09", "code": "G09", "th": "ผู้เฝ้าบานเบี่ยง (บอส)", "en": "Diversion Gate Warden (Boss)", "zone_th": "ท่าน้ำล่าง · ประตูระบายน้ำ", "zone_en": "Lower Pier · Sluice Track", "threat": 4, "tell_th": "เชือกลากเรือตึง เสียงเครื่องกว้าน และงอบบังตา", "tell_en": "Taut hauling rope, winch rattle, and wide palm-leaf ngob silhouette.", "counter_th": "หลบ/ยันรับเชือก แล้วให้ขิมตีระฆังตรงจังหวะฟื้นตัว", "counter_en": "Brace or step clear of the rope, then call Khim's bell during recovery.", "lore_th": "ร่างผสมระหว่างความจำของคนลากเรือกับเสียงเครื่องจักรประตูน้ำ ต้องแก้จังหวะไม่ใช่สแปมโจมตี", "lore_en": "Echo of the drowned boat hauler fused with sluice machinery. Beats by rhythm, not brute force."},
	{"id": "g10", "code": "G10", "th": "ผู้ไร้ชื่อในท้องน้ำ", "en": "The Unnamed One of the Canal", "zone_th": "ศาลริมคลอง · คืนเรียกชื่อ", "zone_en": "Canal Shrine · Naming Night", "threat": 5, "tell_th": "น้ำในคลองนิ่งสนิท ตะเกียงลอยวนทวนกระแสน้ำ", "tell_en": "Canal goes dead still; floating lanterns drift upstream.", "counter_th": "เรียกชื่อที่แท้จริง (ช่างตาล) และคืนความรับผิดชอบต่อผู้ตาย ไม่มีหลอดเลือด", "counter_en": "Speak its true name (Tan the woodworker) and honour the covenant; no HP bar.", "lore_th": "สิ่งเก่าแก่ประจำทางน้ำคลองตาล ร้อยปีไม่มีใครเอ่ยชื่อ จบได้ด้วยสัจจะและความจริงเท่านั้น", "lore_en": "Ancient guardian predating the flood. Unkillable; pacified only by truth and naming."},
]

## 14 Open-World Environmental Storytelling Lore Notes across all 7 districts
const LORE_NOTES := [
	{"id": "lore_market_cal", "pos": Vector3(-3.3, 0.45, 2.2), "district": "market", "bestiary": "", "title_th": "ปฏิทินตลาด · เบอร์โทรที่ถูกขีดฆ่า", "title_en": "Market Calendar · Crossed-Out Phone", "body_th": "ตุลาคม ๒๕๔๗ — หน้าปฏิทินร้านตรงข้ามมีเบอร์รถอพยพถูกขีดฆ่าด้วยปากกาแดง เขียนกำกับว่า 'ไม่มีคนรับตั้งแต่ ๑๙.๐๐ น. คืน ๑๔ ต.ค. ๔๖'", "body_en": "October 2004 — A shop calendar has the evacuation truck number slashed through in red ink: 'No answer after 19:00, night of 14 Oct 03.'"},
	{"id": "lore_waterline", "pos": Vector3(-6.8, 0.9, -1.6), "district": "market", "bestiary": "g01", "title_th": "รอยถ่านวัดระดับน้ำข้างวงกบร้าน", "title_en": "Charcoal Waterline on Mali's Door", "body_th": "ขีดถ่านสูง ๑.๔๒ เมตรพร้อมลายมือป้ามะลิ: 'น้ำขึ้นเร็วผิดฝนธรรมดา ฝั่งท้ายคุ้งต่ำกว่าเราครึ่งเมตร'", "body_en": "Charcoal notch at 1.42m in Mali's hand: 'Water rose too fast for ordinary rain. The far bend sits half a metre lower than us.'"},
	{"id": "lore_mill_tally", "pos": Vector3(-7.6, 0.45, 20.6), "district": "village", "bestiary": "g03", "title_th": "ใบชั่งข้าวโรงสีสมหวัง", "title_en": "Rice Mill Weigh Ticket (Oct 2003)", "body_th": "ข้าวสาร ๓ กระสอบถูกลงบัญชี 'ส่งด่วนท่าล่าง' หลังเวลาปิดเรือโดยสารเกือบสองชั่วโมง ลายเซ็นคนขับหมึกเลอะน้ำฝน", "body_en": "Three rice sacks logged 'urgent lower pier' nearly two hours after upper passenger boats stopped. Driver's signature smeared by rain."},
	{"id": "lore_village_photo", "pos": Vector3(4.2, 0.45, 20.2), "district": "village", "bestiary": "g04", "title_th": "รูปครอบครัวเปียกน้ำใต้ถุนบ้าน", "title_en": "Water-Stained Family Photo", "body_th": "ภาพหมู่หน้าเรือนเสาสูงปี ๒๕๔๕ ด้านหลังมีชื่อเขียนด้วยดินสอครบ ๕ คน แต่ในใบอพยพของทางการกลับลงแค่บ้านว่าง", "body_en": "2002 porch portrait naming five family members in pencil on the back. The official evacuation sheet lists the house as vacant."},
	{"id": "lore_shrine_note", "pos": Vector3(0.9, 0.45, 36.2), "district": "village", "bestiary": "g07", "title_th": "กระดาษบันทึกแม่ชื่นใต้ศาลเพียงตา", "title_en": "Mae Chuen's Shrine Note", "body_th": "'เจ้าที่ไม่ได้ทำให้น้ำท่วม คนเป็นต่างหากที่เอาชื่อผีมาบังตา หากจะย้ายสิ่งของใด ให้บอกกล่าวและคืนของให้ครบ'", "body_en": "'The guardian never caused the flood — living men hid behind spirits. Before moving any bound item, speak clearly and return what is owed.'"},
	{"id": "lore_boatyard_note", "pos": Vector3(4.8, 0.45, -10.8), "district": "market", "bestiary": "g09", "title_th": "ใบเสร็จซ่อมท้องเรือลุงขวัญ", "title_en": "Uncle Kwan's Hull Repair Receipt", "body_th": "มีรอยขูดยาวใต้ท้องเรือหางยาวลำหนึ่ง คล้ายเฉี่ยวกับสันเหล็กประตูบานเบี่ยงตอนกลางดึกคืนนั้น", "body_en": "Deep scrape logged along a longtail hull — matching the iron lip of the diversion gate late on flood night."},
	{"id": "lore_temple_merit", "pos": Vector3(7.6, 0.5, 45.6), "district": "temple", "bestiary": "g02", "title_th": "สมุดทำบุญวัดคลองตาล", "title_en": "Wat Khlong Tan Merit Ledger", "body_th": "มีรายชื่อคนท้ายคุ้งถูกเว้นช่องทำบุญอุทิศไว้หลายบรรทัด เพราะผู้ใหญ่บ้านสั่งรอ 'ยืนยันยอดทางการ' ที่ไม่เคยมาถึง", "body_en": "Blank spaces left in the temple memorial book — the headman ordered them held pending an 'official count' that never came."},
	{"id": "lore_school_books", "pos": Vector3(14.5, 0.5, 54.0), "district": "school", "bestiary": "g06", "title_th": "สมุดคัดลายมือตากแห้ง", "title_en": "Drying School Exercise Books", "body_th": "หน้าปกเขียนชื่อเด็กบ้านท้ายคุ้ง ๓ คน แขวนตากเหนือวงกบประตูตั้งแต่ปีก่อน ยังไม่มีใครมารับคืน", "body_en": "Three children's exercise books strung above the classroom doorway since last year. Nobody has come to collect them."},
	{"id": "lore_pump_log", "pos": Vector3(-12.6, 0.45, -6.4), "district": "pump", "bestiary": "g08", "title_th": "ตารางเวรโรงสูบน้ำ ๒", "title_en": "Pump House 2 Shift Log", "body_th": "เวลา ๒๑.๐๗ น. บันทึกเสียงช่างสมพรสั่ง 'เปิดบานหลัก' แต่ log ไฟฟ้ากลับบันทึกการปิดบานจากตู้สำรองอีกฝั่งในนาทีเดียวกัน", "body_en": "21:07 — Somphon's voice tape orders the main outlet open, yet the electrical log records a closure from the secondary panel the exact same minute."},
	{"id": "lore_chamber_note", "pos": Vector3(-12.0, -3.4, -5.0), "district": "pump", "bestiary": "g08", "title_th": "รายการของผูกพิธีในห้องลับ", "title_en": "Hidden Chamber Binding Sheet", "body_th": "ลายมือพ่อครูเพ็งเรียงหมายเลขปมผูก ๒๖ จุดตรงกับสิ่งของส่วนตัวของผู้สูญหาย เพื่อยื้อบางสิ่งไว้ใต้คลอง", "body_en": "Pheng's inventory lists 26 binding knots paired with personal items of the missing — anchoring something far older beneath the canal."},
	{"id": "lore_tower_splice", "pos": Vector3(12.4, 0.45, -19.8), "district": "tower", "bestiary": "g05", "title_th": "เศษเทปตัดต่อใต้หอกระจายข่าว", "title_en": "Spliced Magnetic Tape Scraps", "body_th": "เศษฟิล์มเทปแม่เหล็กถูกตัดเฉียงด้วยใบมีดโกนพร้อมเทปกาวใส ยืนยันว่าเสียง 'กล้า' ทางวิทยุถูกประกอบจากหลายประโยค", "body_en": "Diagonal razor-cut oxide tape strips joined with clear adhesive — proving the radio voice of 'Kla' was spliced from separate takes."},
	{"id": "lore_talang_tag", "pos": Vector3(5.0, 0.4, 75.4), "district": "talang", "bestiary": "g01", "title_th": "ป้ายชื่อผ้าห่อค้างลังตาล่าง", "title_en": "Unclaimed Baggage Tag at Ta Lang", "body_th": "ป้ายกระดาษแข็งเปื่อยน้ำเหลือเพียงคำว่า 'บ้านท้ายคุ้ง · ส่งคืนเจ้าของ'", "body_en": "Soggy cardboard tag bearing only: 'Far bend household · return to owner.'"},
	{"id": "lore_teak_ribbon", "pos": Vector3(10.0, 0.5, 87.9), "district": "talang", "bestiary": "g10", "title_th": "ผ้าสีซีดผูกโคนต้นตะเคียน", "title_en": "Faded Silk Ribbon at the Teak", "body_th": "ชาวบ้านเขียนตัวอักษรจาง ๆ 'ช่างตาล · ผู้ลงน้ำหาทางให้พี่น้อง' ร่องรอยก่อนเหตุการณ์น้ำท่วมหลายสิบปี", "body_en": "Faded ink on cloth: 'Tan the woodworker — who went under to open the channel for his kin.' Older than the flood by decades."},
	{"id": "lore_mound_note", "pos": Vector3(16.2, 1.45, 91.5), "district": "talang", "bestiary": "g02", "title_th": "สมุดขีดรอยผู้ดูแลหลุมศพ", "title_en": "Grave Caretaker's Sketch", "body_th": "หลุมที่ ๔ ถูกขุดฝังลึกกว่าดินน้ำท่วมปี ๒๕๔๖ และมีรอยกระดูกหักเก่าก่อนวันพายุเข้า", "body_en": "Grave four sits deeper than the 2003 silt line, showing an old fracture predating the storm by years."},
]

const CRAFT_RECIPES := [
	{"id": "ward_bundle", "th": "เครื่องรางกันผี (Ward)", "en": "Spirit Ward", "desc_th": "วางกันผีเข้าใกล้และลดความหวาดผวา", "desc_en": "Repels spirits and calms dread inside its circle.", "cost": {"sacred_thread": 1, "copper_wire": 1}, "alt_items": ["item_incense", "item_candle"]},
	{"id": "herbal_poultice", "th": "ยาสมุนไพรพอกแผล", "en": "Herbal Poultice", "desc_th": "ฟื้นฟูเลือด +55 HP (ขิมช่วยเพิ่มเป็น +75)", "desc_en": "Restores +55 HP (+75 with Khim's Field Heal+).", "cost": {"herbs_stock": 1, "lamp_oil_unit": 1}},
	{"id": "copper_snare", "th": "บ่วงทองแดงดักเงา", "en": "Copper Snare", "desc_th": "เพิ่มลวดทองแดงพร้อมสายสิญจน์ (วางได้ไกลขึ้น)", "desc_en": "Refines 1 battery + 1 thread into a reinforced ward charge.", "cost": {"batteries": 1, "sacred_thread": 1}},
	{"id": "lantern_refill", "th": "เติมน้ำมันตะเกียง", "en": "Refill Storm Lantern", "desc_th": "เติมน้ำมันตะเกียง +50% จากน้ำมันหล่อลื่น/สำรอง", "desc_en": "Restores +50% lantern oil from reserve oil.", "cost": {"lamp_oil_unit": 1}},
	{"id": "shrine_offering", "th": "เครื่องไหว้ศาลเพียงตา", "en": "Shrine Offering Bundle", "desc_th": "ใช้ไหว้ศาลเพื่อเพิ่มความไว้ใจทีม +1 และเปิดทาง E5", "desc_en": "Place at the shrine for +1 Trust and E5 care progress.", "cost": {"sacred_thread": 1, "herbs_stock": 1}},
	{"id": "flare_shell", "th": "ลูกพลุสัญญาณ (แดง)", "en": "Red Flare Shell", "desc_th": "ผสมน้ำมันสำรองกับลวดทองแดงเพื่อสร้างลูกพลุกันผี +1 นัด", "desc_en": "Craft 1 extra red flare shell from oil and copper wire.", "cost": {"lamp_oil_unit": 1, "copper_wire": 1}},
	{"id": "incense_decoy", "th": "ธูปล่อวิญญาณ", "en": "Incense Decoy", "desc_th": "ธูปหอมล่อผีให้เบี่ยงทางไปจุดอื่นนาน 12 วินาที", "desc_en": "Lures nearby spirits away from doorways for 12s.", "cost": {"sacred_thread": 1, "herbs_stock": 1}},
	{"id": "blessed_oil", "th": "น้ำมันปลุกเสกทาอาวุธ", "en": "Blessed Weapon Oil", "desc_th": "เคลือบอาวุธระยะประชิดแรงขึ้น +45% นาน 30 วินาที", "desc_en": "Coats melee weapons in ward oil (+45% stability dmg, 30s).", "cost": {"lamp_oil_unit": 1, "sacred_thread": 1}},
]

const COMMAND_ORDERS := [
	{"id": "follow", "th": "ตามมา", "en": "Follow", "icon": "order_follow"},
	{"id": "hold", "th": "รอจุดนี้", "en": "Hold", "icon": "order_hold"},
	{"id": "heal", "th": "รักษา/ช่วย", "en": "Heal / Aid", "icon": "order_heal"},
	{"id": "investigate", "th": "ช่วยสืบ", "en": "Investigate", "icon": "order_investigate"},
	{"id": "defend", "th": "ป้องกันจุด", "en": "Defend", "icon": "order_defend"},
	{"id": "attack", "th": "ล่อ/โจมตี", "en": "Engage", "icon": "order_attack"},
	{"id": "retreat", "th": "ถอย", "en": "Retreat", "icon": "order_retreat"},
	{"id": "conserve", "th": "ประหยัดของ", "en": "Conserve", "icon": "order_conserve"},
]

# ---------- Mutable State ----------
var level := 1
var insight_xp := 0
var skill_points := 1  # 1 starting point after tutorial so player can customize immediately
var active_tool := "tape"
var lantern_high_beam := false
var flood_phase := 0
var weather_id := "monsoon_dusk"
var pinned_quest_id := "main_story"
var active_order := "follow"

# Finite tactical resources (renewable at safe village stations)
var batteries := 4
var lamp_oil := 100.0
var lamp_oil_unit := 2
var sacred_thread := 3
var copper_wire := 2
var herbs_stock := 2
var tool_cd := {"tape": 0.0, "bell": 0.0, "lantern": 0.0, "thread": 0.0}
var resupply_cd := 0.0
var echo_pulse_t := 0.0
var blessed_weapon_t := 0.0
var survey_reveal_t := 0.0
var brightness_mult := 1.0

var unlocked_skills: Dictionary = {}  # skill_id -> true
var unlocked_upgrades: Dictionary = {}
var seen_hints: Dictionary = {}
var member_trust: Dictionary = {"ton": 65, "khim": 58, "aom": 42, "ek": 48}
var member_order: Dictionary = {"khim": "follow", "aom": "follow", "ek": "follow"}
var discovered_districts: Dictionary = {"market": true}
var discovered_bestiary: Dictionary = {"g07": true}
var lore_found: Dictionary = {}
var looted_stashes: Dictionary = {}
var lit_beacons: Dictionary = {}
var purged_totems: Dictionary = {}
var relic_count := 0
var crafted_count := 0
var initial_bonus_granted := false
var audio_mix := {"vo": 1.0, "music": 0.85, "ambience": 0.85}


func xp_for_next_level() -> int:
	return level * 100


func add_xp(amount: int, host = null, reason: String = "") -> int:
	if amount <= 0:
		return 0
	var mult := 1.25 if has_skill_id("ton_inv_1") else 1.0
	var gained := int(round(amount * mult))
	insight_xp += gained
	var leveled := 0
	while insight_xp >= xp_for_next_level():
		insight_xp -= xp_for_next_level()
		level += 1
		skill_points += 1
		leveled += 1
	if host != null and host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
		if leveled > 0:
			host.rpg_ui.show_toast(
				host.t("เลเวลอัป! ระดับ %d (+%d แต้มสกิล)" % [level, leveled], "LEVEL UP! Insight Lv.%d (+%d SP)" % [level, leveled]),
				"level"
			)
		elif reason != "":
			host.rpg_ui.show_toast("+%d XP · %s" % [gained, reason], "xp")
	return gained


func has_skill_id(sid: String) -> bool:
	return unlocked_skills.has(sid)


func all_skills_for(member: String) -> Array:
	return SKILLS.get(member, [])


func find_skill(sid: String) -> Dictionary:
	for m in PARTY_ORDER:
		for sk in SKILLS[m]:
			if sk["id"] == sid:
				return sk
	return {}


func can_unlock_skill(sid: String) -> bool:
	if skill_points <= 0 or unlocked_skills.has(sid):
		return false
	var sk := find_skill(sid)
	if sk.is_empty():
		return false
	var req := str(sk.get("req", ""))
	if req != "" and not unlocked_skills.has(req):
		return false
	return true


func unlock_skill(sid: String, host = null) -> bool:
	if not can_unlock_skill(sid):
		return false
	skill_points -= 1
	unlocked_skills[sid] = true
	if host != null:
		apply_stat_bonuses(host)
		if host.has_method("save_game"):
			host.save_game()
	return true


func max_resource_cap(base: int) -> int:
	return base + (4 if has_skill_id("ek_crf_2") else 0)


func apply_stat_bonuses(host) -> void:
	if host == null:
		return
	var new_hp_max := 100.0 + (15.0 if has_skill_id("khim_tri_1") else 0.0) + (10.0 if has_skill_id("ek_eng_3") else 0.0)
	var new_st_max := 100.0 + (20.0 if has_skill_id("ek_eng_1") else 0.0)
	if host.get("hp_max") != null:
		var delta_hp: float = new_hp_max - float(host.hp_max)
		host.hp_max = new_hp_max
		if delta_hp > 0:
			host.hp = minf(new_hp_max, float(host.hp) + delta_hp)
	if host.get("stamina_max") != null:
		host.stamina_max = new_st_max
		host.stamina = minf(new_st_max, float(host.stamina))


func sync_trust_from_inv(inv_trust: int) -> void:
	# Reflect story trust milestones gently into party trust bands (never wipes below baseline)
	var bonus := clampi(inv_trust * 6, 0, 42)
	member_trust["ton"] = maxi(int(member_trust.get("ton", 65)), 60 + bonus / 2)
	member_trust["khim"] = maxi(int(member_trust.get("khim", 58)), 52 + bonus)
	member_trust["aom"] = maxi(int(member_trust.get("aom", 42)), 38 + bonus)
	member_trust["ek"] = maxi(int(member_trust.get("ek", 48)), 44 + bonus)


func trust_band(val: int) -> Dictionary:
	for b in TRUST_BANDS:
		if val >= int(b["min"]) and val <= int(b["max"]):
			return b
	return TRUST_BANDS[1]


func move_speed_mult() -> float:
	return 1.10 if has_skill_id("ton_surv_3") else 1.0


func carry_speed_mult() -> float:
	return 1.15 if has_skill_id("khim_tri_2") else 1.0


func dread_build_mult() -> float:
	return 0.78 if has_skill_id("ton_surv_1") else 1.0


func dread_decay_mult() -> float:
	return 1.40 if has_skill_id("aom_stf_2") else 1.0


func melee_power_mult() -> float:
	return 1.30 if has_skill_id("ek_trap_1") else 1.0


func melee_cd_mult() -> float:
	return 0.80 if has_skill_id("ek_trap_3") else 1.0


func heal_bonus() -> float:
	return 20.0 if has_skill_id("khim_med_1") else 0.0


func interact_reach_bonus() -> float:
	return 0.6 if has_skill_id("ton_inv_2") else 0.0


func ward_radius() -> float:
	return 4.5 + (1.5 if has_skill_id("aom_stf_3") else 0.0)


func ward_push_mult() -> float:
	return 1.45 if has_skill_id("ek_trap_2") else 1.0


func spirit_damage_mult() -> float:
	var m := 1.0
	if has_skill_id("aom_occ_3") and discovered_bestiary.size() >= 4:
		m *= 0.85
	if has_skill_id("khim_tri_3"):
		m *= 0.85
	return m


func mark_hint_once(hid: String, host, msg: String) -> bool:
	if seen_hints.has(hid):
		return false
	seen_hints[hid] = true
	if host != null and host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
		host.rpg_ui.show_toast(msg, "district")
	return true


func tick(dt: float, host) -> void:
	for k in tool_cd:
		if float(tool_cd[k]) > 0.0:
			tool_cd[k] = maxf(0.0, float(tool_cd[k]) - dt)
	if resupply_cd > 0.0:
		resupply_cd = maxf(0.0, resupply_cd - dt)
	if echo_pulse_t > 0.0:
		echo_pulse_t = maxf(0.0, echo_pulse_t - dt)
	if blessed_weapon_t > 0.0:
		blessed_weapon_t = maxf(0.0, blessed_weapon_t - dt)
	if survey_reveal_t > 0.0:
		survey_reveal_t = maxf(0.0, survey_reveal_t - dt)
	# High-beam lantern drains oil slowly and calms/slows ghosts in sight
	if lantern_high_beam and host != null and not host.ui.modal and host.canon == null:
		var drain := 2.4 * (0.65 if has_skill_id("aom_stf_1") else 1.0) * (0.70 if unlocked_upgrades.has("upg_lantern") else 1.0)
		lamp_oil = maxf(0.0, lamp_oil - drain * dt)
		if lamp_oil <= 0.0:
			lantern_high_beam = false
			if host.ui:
				host.ui.say(host.t("น้ำมันตะเกียงหมด — กดเติมที่กระเป๋าหรือจุดเสบียง", "Lamp oil depleted — refill in Dossier [I] or at a village supply."))
		elif has_skill_id("aom_lant_3") and host.horror:
			host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.06 * dt)
	# Sync player's actual SpotLight3D range/angle with high-beam toggle (+ lantern upgrade)
	if host != null and host.p != null and is_instance_valid(host.p._lantern):
		var lamp: SpotLight3D = host.p._lantern
		var upg_bonus := 4.0 if unlocked_upgrades.has("upg_lantern") else 0.0
		lamp.spot_range = ((24.0 if has_skill_id("aom_lant_2") else 20.0) + upg_bonus) if lantern_high_beam else 11.0
		lamp.spot_angle = 36.0 if lantern_high_beam else 42.0
	# Passive Khim triage (Village Medic Tier 3)
	if has_skill_id("khim_med_3") and host != null and not host.downed and host.hp < host.hp_max * 0.6:
		host.hp = minf(host.hp_max, host.hp + 1.8 * dt)


func select_tool(tool_id: String, host = null) -> bool:
	if tool_id not in TOOLS:
		return false
	active_tool = tool_id
	if tool_id != "lantern":
		lantern_high_beam = false
	if host != null and host.get("rpg_ui") != null and host.rpg_ui.has_method("refresh_hud"):
		host.rpg_ui.refresh_hud()
	return true


func use_active_tool(host) -> Dictionary:
	if host == null or host.inv.stage == "fight":
		return {"ok": false, "reason": "blocked"}
	if host.get("haunt_director") != null and host.haunt_director.phi_am_active:
		host.haunt_director.break_phi_am()
		return {"ok": true, "tool": "wake"}
	# Quick-deploy carried incense decoy if standing near an active threat
	var cd := float(tool_cd.get(active_tool, 0.0))
	if cd > 0.0:
		return {"ok": false, "reason": "cooldown"}
	match active_tool:
		"tape":
			if batteries <= 0:
				host.ui.say(host.t("ถ่านหมด — เติมได้ที่ร้านป้ามะลิหรือจุดเสบียง", "Out of AA batteries — restock at Mali's shop or a supply node."))
				return {"ok": false, "reason": "empty"}
			var spare := has_skill_id("ton_surv_2") and randf() < 0.35
			if not spare:
				batteries = maxi(0, batteries - 1)
			tool_cd["tape"] = 5.0 * (0.65 if has_skill_id("ton_echo_3") else 1.0)
			echo_pulse_t = 3.0
			if has_skill_id("ton_echo_3") and host.horror:
				host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.14)
			var radius := 18.0 + (5.0 if has_skill_id("ton_echo_1") else 0.0)
			var staggered := false
			if host.actors.has("ghost") and is_instance_valid(host.actors.ghost) and host.actors.ghost.visible:
				if host.actors.ghost.global_position.distance_to(host.p.global_position) <= radius:
					host.rush_state = 0
					host.rush_clock = 4.0 + (2.0 if has_skill_id("ton_echo_2") else 0.0)
					staggered = true
					discover_bestiary("g01", host)
			if host.get("haunt_director") != null:
				if host.haunt_director.expose_near(host.p.global_position, radius, "tape", host) > 0:
					staggered = true
			# Record echo-trace bonus clue near 4 side-quest sites
			if host.marks != null:
				for sqk in ["q_shadow", "q_paddy", "q_kiln", "q_observatory"]:
					if host.marks.has(sqk) and not host.has_meta("echo_sq_" + sqk):
						var sqm := host.marks[sqk] as Node3D
						if is_instance_valid(sqm) and sqm.global_position.distance_to(host.p.global_position) <= 12.0:
							host.set_meta("echo_sq_" + sqk, true)
			var stash_hits := 0
			if host.marks != null:
				for mk in host.marks:
					var ks := str(mk)
					if ks.begins_with("stash_") and not looted_stashes.has(ks):
						var sn := host.marks[mk] as Node3D
						if sn != null and is_instance_valid(sn) and sn.global_position.distance_to(host.p.global_position) <= 24.0:
							stash_hits += 1
			if host.ambience:
				host.ambience.play_event("res://assets/audio/radio_static.ogg", -11.0)
			if host.get("input_cfg") != null:
				host.input_cfg.rumble(0.20, 0.14, 0.07, 1)
			var base_th := "เครื่องอัดเล่นเสียงย้อน! พื้นที่รอบตัวสะท้อนร่องรอยออกมา" if not staggered else "เสียงย้อนทำให้ผีริมน้ำชะงักและเปิดจุดอ่อน!"
			var base_en := "Echo Trace played! Nearby acoustic residue resonates." if not staggered else "Echo Trace disrupts and EXPOSES the spirit!"
			if stash_hits > 0:
				base_th += " (พบสัญญาณของซ่อน %d จุดในระยะ!)" % stash_hits
				base_en += " (Echo pings %d hidden stash(es) nearby!)" % stash_hits
			host.ui.say(host.t(base_th, base_en))
			return {"ok": true, "tool": "tape", "staggered": staggered, "stashes": stash_hits}
		"bell":
			tool_cd["bell"] = 6.0 * (0.65 if has_skill_id("khim_bell_3") else 1.0)
			if host.ambience:
				host.ambience.play_event("res://assets/audio/temple_bell.ogg", -9.0)
			if host.get("input_cfg") != null:
				host.input_cfg.rumble(0.38, 0.28, 0.14, 1)
			var range_m := 9.0 + (2.5 if has_skill_id("khim_bell_1") else 0.0)
			var pushed := false
			if host.actors.has("ghost") and is_instance_valid(host.actors.ghost) and host.actors.ghost.visible:
				var to_g: Vector3 = host.actors.ghost.global_position - host.p.global_position
				to_g.y = 0
				if to_g.length() <= range_m and to_g.length() > 0.01:
					host.actors.ghost.global_position += to_g.normalized() * (3.5 if has_skill_id("khim_bell_2") else 2.2)
					host.rush_state = 0
					pushed = true
					discover_bestiary("g02", host)
			if host.get("haunt_director") != null:
				if host.haunt_director.expose_near(host.p.global_position, range_m, "bell", host) > 0:
					pushed = true
			if host.get("party_ai") != null and host.party_ai.has_method("clear_panic"):
				host.party_ai.clear_panic()
			if has_skill_id("khim_bell_2") and host.horror:
				host.horror.dread = maxf(0.0, float(host.horror.dread) - 0.12)
			host.ui.say(host.t("ขิมสั่นกระดิ่งทองเหลือง — เสียงใสก้องตัดความมืด" if not pushed else "เสียงกระดิ่งผลักเงาร้ายถอยห่างและเปิดจุดอ่อน!", "Brass bell chimes cleanly through the rain." if not pushed else "The bell chime forces the spirit back and exposes it!"))
			return {"ok": true, "tool": "bell", "pushed": pushed}
		"lantern":
			if not lantern_high_beam and lamp_oil <= 2.0:
				host.ui.say(host.t("น้ำมันตะเกียงไม่พอ — เติมในแฟ้มภาคสนาม [I]", "Not enough lamp oil — refill in Dossier [I]."))
				return {"ok": false, "reason": "empty"}
			lantern_high_beam = not lantern_high_beam
			tool_cd["lantern"] = 0.5
			if host.get("input_cfg") != null:
				host.input_cfg.rumble(0.22, 0.18, 0.08, 1)
			if lantern_high_beam and host.actors.has("ghost") and is_instance_valid(host.actors.ghost) and host.actors.ghost.visible:
				var d: float = host.actors.ghost.global_position.distance_to(host.p.global_position)
				if d < 8.5:
					discover_bestiary("g04", host)
					host.ui.say(host.t("แสงตะเกียงสาดจับเงาไว้!", "The focused beam catches the shadow!"))
			if lantern_high_beam and host.get("haunt_director") != null:
				host.haunt_director.expose_near(host.p.global_position, 14.0, "lantern", host)
			return {"ok": true, "tool": "lantern", "on": lantern_high_beam}
		"thread":
			if sacred_thread <= 0 and not host.ui.inv_items.has("item_ward"):
				host.ui.say(host.t("สายสิญจน์หมด — คราฟต์หรือรับได้ที่ศาล/วัด", "No sacred thread left — craft or resupply at the shrine/temple."))
				return {"ok": false, "reason": "empty"}
			tool_cd["thread"] = 4.0 * (0.70 if has_skill_id("ek_eng_2") else 1.0)
			if host.ui.inv_items.has("item_ward"):
				host.try_place_ward()
			else:
				var keep := has_skill_id("ek_crf_1") and randf() < 0.35
				if not keep:
					sacred_thread = maxi(0, sacred_thread - 1)
				var spot: Vector3 = host.p.global_position + Vector3(sin(host.p.yaw), 0, cos(host.p.yaw)) * -1.2
				host.ward_positions.append(spot)
				if host.get("open_world") != null and host.open_world.has_method("spawn_ward_visual"):
					host.open_world.spawn_ward_visual(spot, ward_radius())
				if host.get("haunt_director") != null:
					host.haunt_director.expose_near(spot, ward_radius() + 2.5, "thread", host)
				if host.get("input_cfg") != null:
					host.input_cfg.rumble(0.30, 0.22, 0.10, 1)
				discover_bestiary("g08", host)
				host.ui.say(host.t("ผูกวงสายสิญจน์ลงพื้น — ผีจะไม่กล้าก้าวเข้ามา", "Sacred thread bound — spirits recoil from this ring."))
			return {"ok": true, "tool": "thread"}
	return {"ok": false, "reason": "unknown"}


func can_craft(recipe_id: String, host = null) -> bool:
	for r in CRAFT_RECIPES:
		if r["id"] == recipe_id:
			var ok := true
			for k in r["cost"]:
				if int(get_resource(k)) < int(r["cost"][k]):
					ok = false
					break
			if not ok and r.has("alt_items") and host != null:
				ok = true
				for iid in r["alt_items"]:
					if not host.ui.inv_items.has(iid):
						ok = false
						break
			return ok
	return false


func get_resource(k: String) -> float:
	match k:
		"batteries": return float(batteries)
		"lamp_oil": return lamp_oil
		"lamp_oil_unit": return float(lamp_oil_unit)
		"sacred_thread": return float(sacred_thread)
		"copper_wire": return float(copper_wire)
		"herbs_stock": return float(herbs_stock)
	return 0.0


func _spend_resource(k: String, amt: int) -> void:
	match k:
		"batteries": batteries = maxi(0, batteries - amt)
		"lamp_oil_unit": lamp_oil_unit = maxi(0, lamp_oil_unit - amt)
		"sacred_thread": sacred_thread = maxi(0, sacred_thread - amt)
		"copper_wire": copper_wire = maxi(0, copper_wire - amt)
		"herbs_stock": herbs_stock = maxi(0, herbs_stock - amt)


func craft(recipe_id: String, host) -> bool:
	for r in CRAFT_RECIPES:
		if r["id"] != recipe_id:
			continue
		if not can_craft(recipe_id, host):
			return false
		var used_alt := false
		for k in r["cost"]:
			if int(get_resource(k)) < int(r["cost"][k]):
				used_alt = true
				break
		if used_alt and r.has("alt_items"):
			for iid in r["alt_items"]:
				host.ui.remove_inventory(iid)
		else:
			for k in r["cost"]:
				_spend_resource(k, int(r["cost"][k]))
		crafted_count += 1
		match recipe_id:
			"ward_bundle":
				host.ui.add_inventory("item_ward", host.t("เครื่องรางกันผี", "Spirit Ward"))
			"herbal_poultice":
				var pid := "item_poultice_%d" % crafted_count
				host.ui.add_inventory(pid, host.t("ยาสมุนไพรพอกแผล", "Herbal Poultice"))
				host.hp = minf(host.hp_max, host.hp + 55.0 + heal_bonus())
			"copper_snare":
				copper_wire = mini(max_resource_cap(8), copper_wire + 2)
				host.ui.add_inventory("item_ward", host.t("บ่วงทองแดงกันผี", "Copper Snare Ward"))
			"lantern_refill":
				lamp_oil = minf(100.0, lamp_oil + 50.0)
			"shrine_offering":
				host.ui.add_inventory("item_flowers", host.t("ดอกไม้ไหว้ศาล", "Shrine Garland"))
			"flare_shell":
				var fid := "item_flare_c"
				if not host.ui.inv_items.has("item_flare_a"): fid = "item_flare_a"
				elif not host.ui.inv_items.has("item_flare_b"): fid = "item_flare_b"
				host.ui.add_inventory(fid, host.t("ลูกพลุสีแดง", "Red Flare Shell"))
				host.ui.say(host.t("ประกอบลูกพลุสัญญาณแดงเพิ่ม +1 นัด!", "Crafted +1 Red Flare Shell!"))
			"incense_decoy":
				host.ui.add_inventory("item_decoy", host.t("ธูปล่อวิญญาณ", "Incense Decoy"))
				if host.get("haunt_director") != null and host.p != null:
					host.haunt_director.drop_incense_decoy(host.p.global_position + Vector3(sin(host.p.yaw), 0.0, cos(host.p.yaw)) * -2.2)
				host.ui.say(host.t("จุดธูปล่อวิญญาณวางลงพื้น — ผีจะถูกดึงไปทางอื่น 12 วินาที!", "Lit an incense decoy — spirits lured away for 12s!"))
			"blessed_oil":
				blessed_weapon_t = 30.0
				host.ui.say(host.t("ทาน้ำมันปลุกเสกบนอาวุธ! (+45% พลังขับไล่ 30 วินาที)", "Blessed oil coats your weapon! (+45% stability dmg for 30s)"))
		add_xp(15, host, host.t("คราฟต์อุปกรณ์", "Field Craft"))
		if host.has_method("save_game"):
			host.save_game()
		return true
	return false


func resupply_at(station: String, host) -> bool:
	if resupply_cd > 0.0:
		host.ui.say(host.t("เพิ่งเบิกเสบียงไป รอสักพักแล้วค่อยกลับมาใหม่", "Just restocked here — check back in a moment."))
		return false
	resupply_cd = 45.0
	var extra := 1 if has_skill_id("ek_crf_3") else 0
	match station:
		"supply_market":
			batteries = mini(max_resource_cap(10), batteries + 2 + extra)
			lamp_oil_unit = mini(8, lamp_oil_unit + 1 + extra)
			lamp_oil = minf(100.0, lamp_oil + 35.0)
			host.ui.say(host.t("ป้ามะลิแบ่งถ่าน AA กับน้ำมันตะเกียงให้จากใต้เคาน์เตอร์", "Mali passes spare AA batteries and lamp oil from beneath the counter."))
		"supply_temple":
			herbs_stock = mini(10, herbs_stock + 2 + extra)
			sacred_thread = mini(max_resource_cap(8), sacred_thread + 2 + extra)
			host.ui.say(host.t("เก็บสมุนไพรสดและสายสิญจน์จากสวนหลังวัดเรียบร้อย", "Gathered fresh herbs and sacred thread from the temple garden."))
		"supply_pump":
			copper_wire = mini(max_resource_cap(8), copper_wire + 2 + extra)
			lamp_oil_unit = mini(8, lamp_oil_unit + 1)
			host.ui.say(host.t("เก็บขดลวดทองแดงสำรองกับน้ำมันหล่อลื่นจากโรงสูบน้ำ", "Salvaged spare copper wire and oil from the pump workshop."))
	return true


func district_at(pos: Vector3) -> Dictionary:
	var p2 := Vector2(pos.x, pos.z)
	for d in DISTRICTS:
		if (d["rect"] as Rect2).has_point(p2):
			return d
	return DISTRICTS[0]


func check_discovery(pos: Vector3, host) -> void:
	var p2 := Vector2(pos.x, pos.z)
	for d in DISTRICTS:
		var did := str(d["id"])
		if discovered_districts.has(did):
			continue
		if (d["rect"] as Rect2).has_point(p2):
			discovered_districts[did] = true
			add_xp(30, host, host.t("ค้นพบพื้นที่: " + str(d["th"]), "Discovered: " + str(d["en"])))
			if host != null and host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
				host.rpg_ui.show_toast(
					host.t("ค้นพบพื้นที่ใหม่ · %s" % d["th"], "NEW DISTRICT · %s" % d["en"]),
					"district"
				)


func discover_bestiary(gid: String, host = null) -> void:
	if gid == "" or discovered_bestiary.has(gid):
		return
	discovered_bestiary[gid] = true
	var bonus := 25 if has_skill_id("aom_occ_2") else 0
	if host != null:
		add_xp(25 + bonus, host, host.t("บันทึกสารานุกรมผี: " + gid.to_upper(), "Bestiary Logged: " + gid.to_upper()))


func read_lore(lore_id: String, host) -> bool:
	for n in LORE_NOTES:
		if n["id"] != lore_id:
			continue
		var first := not lore_found.has(lore_id)
		lore_found[lore_id] = true
		if host != null:
			host.ui.say("%s — %s" % [host.t(n["title_th"], n["title_en"]), host.t(n["body_th"], n["body_en"])])
			if first:
				add_xp(20, host, host.t("พบบันทึกพื้นที่", "Lore Found"))
				if str(n.get("bestiary", "")) != "":
					discover_bestiary(str(n["bestiary"]), host)
				if host.has_method("save_game"):
					host.save_game()
		return true
	return false


func set_order(order_id: String, host = null) -> void:
	active_order = order_id
	for k in member_order:
		member_order[k] = order_id
	if host != null and host.has_method("party_order"):
		host.party_order(order_id)


func can_fast_travel(district_id: String, host) -> Dictionary:
	if not discovered_districts.has(district_id):
		return {"ok": false, "reason_th": "ยังไม่เคยสำรวจพื้นที่นี้", "reason_en": "District not yet discovered."}
	if host == null:
		return {"ok": false, "reason_th": "ไม่พร้อมเดินทาง", "reason_en": "Unavailable."}
	if host.inv.stage in ["entry", "fight"]:
		return {"ok": false, "reason_th": "ไม่สามารถเดินทางเร็วขณะนี้ได้", "reason_en": "Cannot fast travel during this sequence."}
	if host.has_method("carrying_bundle") and (host.carrying_bundle() != "" or host.carrying_coffin() != ""):
		return {"ok": false, "reason_th": "ต้องวางของหนักที่แบกอยู่ก่อน", "reason_en": "Put down heavy cargo first."}
	if host.actors.has("ghost") and is_instance_valid(host.actors.ghost) and host.actors.ghost.visible:
		if host.actors.ghost.global_position.distance_to(host.p.global_position) < 9.0:
			return {"ok": false, "reason_th": "มีวิญญาณอยู่ใกล้เกินไป", "reason_en": "Spirit too close to travel."}
	return {"ok": true, "reason_th": "", "reason_en": ""}


func fast_travel(district_id: String, host) -> bool:
	var gate := can_fast_travel(district_id, host)
	if not gate["ok"]:
		return false
	for d in DISTRICTS:
		if d["id"] == district_id:
			var dst: Vector3 = d["travel"]
			host.p.global_position = dst
			host.p.velocity = Vector3.ZERO
			# Fan out party safely around destination
			var offsets := [Vector3(-1.3, 0, 1.4), Vector3(1.3, 0, 1.5), Vector3(0.0, 0, 2.2)]
			var i := 0
			for m in ["party_khim", "party_aom", "party_ek"]:
				if host.actors.has(m) and is_instance_valid(host.actors[m]):
					host.actors[m].global_position = dst + offsets[i]
				i += 1
			if host.get("rpg_ui") != null and host.rpg_ui.has_method("show_toast"):
				host.rpg_ui.show_toast(host.t("เดินทางถึง · %s" % d["th"], "Arrived · %s" % d["en"]), "district")
			return true
	return false


func get_quests(host) -> Array:
	var list: Array = []
	var st: String = host.inv.stage if host != null else "entry"
	# Main Story Quest
	list.append({
		"id": "main_story", "kind": "main", "target": host.ch2plus_guide_target() if host != null and host.ch2plus_guide_target() != "" else _main_target_for(st, host),
		"title_th": "คดีหลัก · %s" % (host.chapter_label() if host != null else "บทที่ ๑"),
		"title_en": "Main Story · %s" % (host.chapter_label_en() if host != null else "CHAPTER 01"),
		"desc_th": host.ui.quest.text if host != null else "",
		"desc_en": host.ui.quest.text if host != null else "",
		"status": "active", "district": "market",
	})
	# All 20 Canon Side Quests (mapped to physical nodes or story flags)
	var sqs := [
		["sq_kites", "q_kites", "sq_kites_done", "village", "ว่าวที่หายไปริมหมู่บ้าน", "Lost Kites by the Lane"],
		["sq_pots", "q_pots", "sq_pots_done", "market", "หม้อดินและไซดักปลาริมคลอง", "Clay Pots & Fish Trap"],
		["sq_antenna", "q_relay", "sq_antenna_done", "tower", "เสาอากาศและเทปลับ", "Relay Antenna & Hidden Tape"],
		["sq_battery", "sluice", "sq_battery_done", "market", "แบตเตอรี่ประตูน้ำ", "Sluice Gate Battery"],
		["sq_sluice", "sluice", "sluice_fixed", "market", "เฟืองกว้านประตูระบายน้ำ", "Sluice Winch Gear"],
		["sq_shrine", "shrine", "", "village", "ไหว้ศาลเพียงตาครบ ๓ อย่าง", "Tend the Crossroads Shrine (3 Offerings)"],
		["sq_icehouse", "q_icehouse", "canon_SQ_icehouse", "market", "ตู้แช่น้ำแข็งห้องเย็น", "Icehouse Cold Chest"],
		["sq_looms", "q_looms", "canon_SQ_looms", "village", "เครื่องทอผ้าใต้ถุนบ้าน", "Loom Under the Stilts"],
		["sq_kiln", "q_kiln", "canon_SQ_kiln", "village", "เตาเผาดินริมหมู่บ้าน", "Village Edge Clay Kiln"],
		["sq_shadow", "q_shadow", "canon_SQ_shadow", "temple", "ผนังร้านที่เงาตก", "The Wall of Falling Shadows"],
		["sq_rainlab", "q_rainlab", "canon_SQ_rainlab", "school", "แผงวัดฝนโรงเรียน", "School Rain Gauge Panel"],
		["sq_observatory", "q_observatory", "canon_SQ_observatory", "pump", "เสาวัดระดับน้ำ", "Water-Level Survey Post"],
		["sq_botany", "q_botany", "canon_SQ_botany", "temple", "สวนสมุนไพรหลังวัด", "Temple Herb Garden"],
		["sq_typeset", "q_typeset", "canon_SQ_typeset", "school", "ลูกพิมพ์ตกในโรงเรียน", "Scattered School Type Blocks"],
		["sq_masks", "q_masks", "canon_SQ_masks", "school", "หน้ากากแขวนในห้องเรียน", "Hanging Classroom Masks"],
		["sq_paddy", "q_paddy", "canon_SQ_paddy", "village", "หุ่นไล่กากลางนา", "Mid-Paddy Scarecrow"],
		["sq_mill", "q_mill", "canon_SQ_mill", "village", "โรงสีข้าวเก่า", "The Old Rice Mill"],
		["sq_boatyard", "q_boatyard", "canon_SQ_boatyard", "market", "อู่เรือลุงขวัญ", "Uncle Kwan's Boatyard"],
		["sq_gong", "q_gong", "canon_SQ_gong", "temple", "ฆ้องวัดคลองตาล", "Wat Khlong Tan Gong"],
		["sq_weighhouse", "weighhouse", "canon_SQ_weighhouse", "market", "โรงชั่งข้าวริมท่า", "Riverside Weighhouse"],
	]
	for s in sqs:
		var done := false
		if host != null:
			if s[0] == "sq_shrine":
				done = int(host.get_meta("offerings_placed", 0)) >= 3
			elif s[2] != "":
				done = host.has_meta(s[2]) or host.has_meta("done_" + s[0])
		list.append({
			"id": s[0], "kind": "side", "target": s[1], "district": s[3],
			"title_th": s[4], "title_en": s[5],
			"desc_th": "ย่าน: " + s[3].capitalize(), "desc_en": "District: " + s[3].capitalize(),
			"status": "done" if done else "active",
		})
	return list


func _main_target_for(st: String, host) -> String:
	match st:
		"entry": return "barrier"
		"meet": return "mali"
		"investigate":
			if host != null:
				for k in ["ledger", "notice", "crate"]:
					if not host.inv.facts.has(k):
						return k
			return "mali"
		"compare", "decide": return "mali"
		"listen": return "ghost"
		"act3": return "chamber_hatch"
		"rally": return "dock"
	return "mali"


func get_evidence_board(host) -> Dictionary:
	var cards: Array = []
	if host != null:
		if host.inv.facts.has("notice"):
			cards.append({"time": "17:30", "tag": "UPPER PIER", "th": "ประกาศนายท่า: งดเดินเรือโดยสารเฉพาะ 'ท่าบน'", "en": "Harbour notice: passenger boats halted at UPPER pier only.", "conflict": true})
		if host.inv.facts.has("ledger"):
			cards.append({"time": "18:10", "tag": "MALI LEDGER", "th": "รถเที่ยวสุดท้ายออกแล้ว · ไม่มีตัวเลขคนขึ้นรถ (เย็บกระดาษทับว่าครบ)", "en": "Last truck departed · headcount blank (slip stapled: 'complete').", "conflict": true})
		if host.inv.facts.has("crate"):
			cards.append({"time": "19:25", "tag": "LOWER PIER", "th": "ใบรับข้าวสาร ๓ กระสอบ · ท่าล่าง · ตรารับเปียกฝน", "en": "Carbon receipt: 3 rice sacks delivered at LOWER pier, wet stamp.", "conflict": true})
		if host.inv.choice != "":
			cards.append({"time": "CHOICE", "tag": host.inv.choice.to_upper(), "th": "เก็บสำเนาปิดชื่อไว้กับป้ามะลิ" if host.inv.choice == "copy" else "ประกาศรายการเวลาโดยไม่อ่านชื่อ", "en": "Redacted copy held with Mali" if host.inv.choice == "copy" else "Timeline broadcast without names", "conflict": false})
		if host.inv.rope_choice != "":
			cards.append({"time": "PIER", "tag": "ROPE", "th": "ถอดเชือกดำจากเสาชื่อ" if host.inv.rope_choice == "take_rope" else "คัดลอกเครื่องหมายและผูกเชือกไว้ที่เดิม", "en": "Took the blackened rope" if host.inv.rope_choice == "take_rope" else "Copied markings; rope left tied", "conflict": false})
	for lid in lore_found:
		for n in LORE_NOTES:
			if n["id"] == lid:
				cards.append({"time": n["district"].to_upper(), "tag": "FIELD NOTE", "th": n["title_th"], "en": n["title_en"], "conflict": false})
	return {"cards": cards, "lore_count": lore_found.size(), "lore_total": LORE_NOTES.size()}


func serialize() -> Dictionary:
	return {
		"level": level,
		"insight_xp": insight_xp,
		"skill_points": skill_points,
		"active_tool": active_tool,
		"flood_phase": flood_phase,
		"weather_id": weather_id,
		"pinned_quest_id": pinned_quest_id,
		"active_order": active_order,
		"batteries": batteries,
		"lamp_oil": lamp_oil,
		"lamp_oil_unit": lamp_oil_unit,
		"sacred_thread": sacred_thread,
		"copper_wire": copper_wire,
		"herbs_stock": herbs_stock,
		"unlocked_skills": unlocked_skills.keys(),
		"member_trust": member_trust.duplicate(),
		"discovered_districts": discovered_districts.keys(),
		"discovered_bestiary": discovered_bestiary.keys(),
		"lore_found": lore_found.keys(),
		"looted_stashes": looted_stashes.keys(),
		"lit_beacons": lit_beacons.keys(),
		"purged_totems": purged_totems.keys(),
		"relic_count": relic_count,
		"unlocked_upgrades": unlocked_upgrades.keys(),
		"seen_hints": seen_hints.keys(),
		"crafted_count": crafted_count,
		"audio_mix": audio_mix.duplicate(),
	}


func deserialize(d: Dictionary) -> void:
	if d.is_empty():
		return
	level = int(d.get("level", 1))
	insight_xp = int(d.get("insight_xp", 0))
	skill_points = int(d.get("skill_points", 1))
	active_tool = str(d.get("active_tool", "tape"))
	if active_tool not in TOOLS:
		active_tool = "tape"
	flood_phase = int(d.get("flood_phase", 0))
	weather_id = str(d.get("weather_id", "monsoon_dusk"))
	pinned_quest_id = str(d.get("pinned_quest_id", "main_story"))
	active_order = str(d.get("active_order", "follow"))
	for k in member_order:
		member_order[k] = active_order
	batteries = int(d.get("batteries", 4))
	lamp_oil = float(d.get("lamp_oil", 100.0))
	lamp_oil_unit = int(d.get("lamp_oil_unit", 2))
	sacred_thread = int(d.get("sacred_thread", 3))
	copper_wire = int(d.get("copper_wire", 2))
	herbs_stock = int(d.get("herbs_stock", 2))
	crafted_count = int(d.get("crafted_count", 0))
	relic_count = int(d.get("relic_count", 0))
	unlocked_upgrades.clear()
	for uid in d.get("unlocked_upgrades", []):
		unlocked_upgrades[str(uid)] = true
	seen_hints.clear()
	for hid in d.get("seen_hints", []):
		seen_hints[str(hid)] = true
	unlocked_skills.clear()
	for sid in d.get("unlocked_skills", []):
		unlocked_skills[str(sid)] = true
	var mt = d.get("member_trust", {})
	if typeof(mt) == TYPE_DICTIONARY:
		for k in mt:
			member_trust[str(k)] = int(mt[k])
	discovered_districts = {"market": true}
	for did in d.get("discovered_districts", ["market"]):
		discovered_districts[str(did)] = true
	discovered_bestiary = {"g07": true}
	for gid in d.get("discovered_bestiary", ["g07"]):
		discovered_bestiary[str(gid)] = true
	lore_found.clear()
	for lid in d.get("lore_found", []):
		lore_found[str(lid)] = true
	looted_stashes.clear()
	for sid2 in d.get("looted_stashes", []):
		looted_stashes[str(sid2)] = true
	lit_beacons.clear()
	for bid2 in d.get("lit_beacons", []):
		lit_beacons[str(bid2)] = true
	purged_totems.clear()
	for tid2 in d.get("purged_totems", []):
		purged_totems[str(tid2)] = true
	var am = d.get("audio_mix", {})
	if typeof(am) == TYPE_DICTIONARY:
		for k in ["vo", "music", "ambience"]:
			if am.has(k):
				audio_mix[k] = float(am[k])
