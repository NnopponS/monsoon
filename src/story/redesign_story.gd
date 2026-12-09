extends RefCounted
## Compressed redesign campaign canon for MONSOON.
##
## This module is data-first and integration-neutral. It does not replace the
## active old-canon loop by itself; parents can consume these pure records to
## drive scenes, evidence, checkpoints, migration, and ending selection.

const SCHEMA_VERSION := 1
const LOCALE_MASTER := "th_TH"
const VILLAGE_TH := "บ้านคลองตาล"
const PRESENT_YEAR_BE := 2547
const TRAGEDY_YEAR_BE := 2546

const PARTY_CHARACTERS := ["ton", "khim", "aom", "ek"]
const CORE_DISTRICT_GROUP := "core_districts"
const CORE_DISTRICTS := ["market", "school_temple", "pump", "river_tower"]

const MANDATORY_FACTS := [
	"M_EVAC_NOT_COMPLETE",
	"S_HOUSES_EXIST",
	"P_ALTERNATE_CONTROL",
	"FATHER_ORDER_OPEN",
	"R_EDITED_KLA_TAPE",
	"FON_PROTECT_WITNESS",
	"RIT_PARTIAL_TESTIMONY",
	"SEK_MANIPULATED",
	"PHENG_BOUND_DEAD",
	"NOP_MISTAKE",
	"KLA_ALIVE",
	"FATHER_MURDER",
	"DET_COVERUP",
	"CHUAP_DIVERSION",
	"FLOOD_REDIVERSION_STOPPED",
]

const CARE_MARKS := [
	"CARE_M_PREECHA",
	"CARE_M_BOATMAN",
	"CARE_S_SHRINE",
	"CARE_S_CHILD_VOICE",
	"CARE_P_SHIFT_WORKER",
	"CARE_R_KHAMKAEW",
	"CARE_R_TOWER_ECHO",
]

const FACT_DEFINITIONS := {
	"M_EVAC_NOT_COMPLETE": {
		"id": "M_EVAC_NOT_COMPLETE",
		"title_th": "การอพยพไม่ครบ",
		"truth_th": "คืนวันที่ 16 ต.ค. 2546 ยังมีผู้สูงอายุ เด็ก และคนติดน้ำอยู่ฝั่งท้ายคุ้ง แม้รายงานจะเขียนว่าอพยพครบแล้ว",
		"proof_evidence": ["EV_MALI_RELIEF_RICE_RECEIPT"],
	},
	"S_HOUSES_EXIST": {
		"id": "S_HOUSES_EXIST",
		"title_th": "บ้านที่ถูกตัดออกมีอยู่จริง",
		"truth_th": "ฟิล์มเต็มกรอบและรายชื่อโรงเรียนยืนยันว่ามีบ้านท้ายคุ้งอย่างน้อยสามหลังที่ถูกตัดออกจากภาพและรายงาน",
		"proof_evidence": ["EV_SCHOOL_UNCROPPED_FILM"],
	},
	"P_ALTERNATE_CONTROL": {
		"id": "P_ALTERNATE_CONTROL",
		"title_th": "มีจุดควบคุมสำรอง",
		"truth_th": "วงจรสำรองที่เอกติดตั้งสามารถสั่งบาน A/B และทำให้บันทึกดูเหมือนมาจากแผงของสมพร",
		"proof_evidence": ["EV_PUMP_BYPASS_WORK_ORDER", "EV_PUMP_PANEL_LOG_MISMATCH", "EV_VAULT_ALTERNATE_LOG"],
	},
	"FATHER_ORDER_OPEN": {
		"id": "FATHER_ORDER_OPEN",
		"title_th": "สมพรสั่งให้เปิดทางหลัก",
		"truth_th": "เทปเต็มยืนยันว่าสมพรตะโกนให้เปิดทางระบายออกแม่น้ำและพยายามหยุดการเบี่ยงน้ำ ไม่ได้สั่งปิด",
		"proof_evidence": ["EV_FATHER_FIELD_TAPE"],
	},
	"R_EDITED_KLA_TAPE": {
		"id": "R_EDITED_KLA_TAPE",
		"title_th": "เทปเสียงกล้าถูกตัดต่อ",
		"truth_th": "เสียงกล้าที่ล่อต้นมาจากประโยคเก่าที่ถูกตัดต่อและเล่นผ่านวิทยุ ไม่ใช่การพูดสดจากน้องชาย",
		"proof_evidence": ["EV_SPLICED_KLA_CASSETTE", "EV_KLA_TAPE_SPLICE_PROOF"],
	},
	"FON_PROTECT_WITNESS": {
		"id": "FON_PROTECT_WITNESS",
		"title_th": "ฝนตัดเทปเพื่อปกป้องพยาน",
		"truth_th": "ฝนตัดชื่อทวีและแป้งออกจากสำเนาประกาศเพื่อไม่ให้ผู้มีอิทธิพลตามตัวพยาน แต่ยังเก็บต้นฉบับไว้",
		"proof_evidence": ["EV_FON_MASTER_TAPE"],
	},
	"RIT_PARTIAL_TESTIMONY": {
		"id": "RIT_PARTIAL_TESTIMONY",
		"title_th": "ลุงฤทธิ์ให้การไม่ครบ",
		"truth_th": "ลุงฤทธิ์เห็นสมพรอยู่หน้าแผงแต่ไม่เห็นสมพรกดปิด เขาถูกขู่และปกปิดชื่อพยานตามคำขอของสมพร",
		"proof_evidence": ["EV_RIT_PARTIAL_ACCOUNT", "EV_RIT_FULL_TESTIMONY"],
	},
	"SEK_MANIPULATED": {
		"id": "SEK_MANIPULATED",
		"title_th": "เสกช่วยจริงแต่ชี้ทางหลอก",
		"truth_th": "เสกเคยช่วยทีมรอดจริง แต่ใช้วิทยุและเทปกล้าปลอมให้ทีมรวบรวมเครื่องผูกพิธีเพื่อแผนของพ่อครูเพ็ง",
		"proof_evidence": ["EV_GUIDE_RADIO_TAPES"],
	},
	"PHENG_BOUND_DEAD": {
		"id": "PHENG_BOUND_DEAD",
		"title_th": "พ่อครูเพ็งผูกวิญญาณผู้ตาย",
		"truth_th": "พ่อครูเพ็งรับเงินทำพิธีผูกของและชื่อคนตายไว้กับสถานที่ ก่อนถูกผู้ว่าจ้างหักหลังและหันไปแก้แค้น",
		"proof_evidence": ["EV_PHENG_BINDING_LEDGER"],
	},
	"NOP_MISTAKE": {
		"id": "NOP_MISTAKE",
		"title_th": "นพแก้พิธีผิดจุด",
		"truth_th": "นพตั้งใจปลดวิญญาณแต่แก้เส้นผูกเก่าผิดตำแหน่ง จึงไปเปิดทางสิ่งที่เคยถูกกันไว้ใต้ประตูน้ำ",
		"proof_evidence": ["EV_NOP_RITUAL_NOTES"],
	},
	"KLA_ALIVE": {
		"id": "KLA_ALIVE",
		"title_th": "กล้ายังมีชีวิต",
		"truth_th": "กล้ารอดจากคืนน้ำท่วม พาทวีและแป้งหลบซ่อน และยืนยันตัวตนในปี 2547 ด้วยความทรงจำและข้อมูลปัจจุบันที่ปลอมล่วงหน้าไม่ได้",
		"proof_evidence": ["EV_KLA_VERIFIED_TESTIMONY"],
	},
	"FATHER_MURDER": {
		"id": "FATHER_MURDER",
		"title_th": "สมพรถูกฆ่าปิดปาก",
		"truth_th": "สมพรไม่ได้ฆ่าตัวตาย พนมเข้าห้องตามบันทึกและเสียงเผชิญหน้าเพื่อเอาต้นฉบับหลักฐานตามคำสั่งฝ่ายเสี่ยเดช",
		"proof_evidence": ["EV_SOMPHON_ENTRY_LOG", "EV_PHANOM_PAYMENT_RECORD"],
	},
	"DET_COVERUP": {
		"id": "DET_COVERUP",
		"title_th": "เสี่ยเดชปลอมและปกปิดคดี",
		"truth_th": "เสี่ยเดชส่งรายงานอพยพเท็จ ใช้วงจรสำรอง ปกปิดการตายของสมพร และพยายามลบหลักฐานผลประโยชน์จากงานรับเหมา",
		"proof_evidence": ["EV_DET_PROJECT_LEDGER", "EV_PHANOM_PAYMENT_RECORD"],
	},
	"CHUAP_DIVERSION": {
		"id": "CHUAP_DIVERSION",
		"title_th": "ผู้ใหญ่จวบอนุมัติเบี่ยงน้ำ",
		"truth_th": "ผู้ใหญ่จวบเซ็นคำสั่งป้องกันตลาดโดยเปลี่ยนทางน้ำไปท้ายคุ้ง เขารับความเสี่ยงแต่เชื่อรายงานเท็จว่าไม่มีคนเหลืออยู่",
		"proof_evidence": ["EV_CHUAP_ORDER_RECORD"],
	},
	"FLOOD_REDIVERSION_STOPPED": {
		"id": "FLOOD_REDIVERSION_STOPPED",
		"title_th": "หยุดการเบี่ยงน้ำซ้ำได้",
		"truth_th": "ทีมเปิดทางระบายหลักก่อนกันทางเบี่ยงในพายุปี 2547 ทำให้น้ำไม่พุ่งเข้าบ้านท้ายคุ้งซ้ำแบบปี 2546",
		"proof_evidence": ["EV_DIVERSION_STATE_FINAL"],
	},
}

const EVIDENCE_DEFINITIONS := {
	"EV_OPENING_UNMARKED_KLA_TAPE": {
		"id": "EV_OPENING_UNMARKED_KLA_TAPE", "fact_id": "", "kind": "tape", "source_scene": "SCN-P00",
		"title_th": "ม้วนไม่มีชื่อที่เลียนเสียงกล้า",
		"summary_th": "ม้วนในซองมีเสียงกล้าบอกให้ต้นมาท่าน้ำล่างและอย่าบอกใคร แต่เสียงพื้นห้องไม่ต่อเนื่อง",
		"player_facing_th": "ม้วนไม่มีชื่อ: เสียงกล้าขอให้ต้นกลับมาโดยไม่บอกใคร",
		"legacy_ids": [],
	},
	"EV_MALI_RELIEF_RICE_RECEIPT": {
		"id": "EV_MALI_RELIEF_RICE_RECEIPT", "fact_id": "M_EVAC_NOT_COMPLETE", "kind": "document", "source_scene": "SCN-M02",
		"title_th": "ใบรับข้าวสารสามกระสอบที่ท่าล่าง",
		"summary_th": "ใบรับของมีตราท่าล่างหลังรถเที่ยวสุดท้ายออก ยืนยันว่ามีคนรับข้าวสารสามกระสอบอยู่ฝั่งที่รายงานว่าอพยพครบ",
		"player_facing_th": "ข้าวสารสามกระสอบถึงท่าล่างหลังรถเที่ยวสุดท้ายออก จึงไม่มีทางที่ฝั่งนั้นว่างคน",
		"legacy_ids": ["ice_receipt", "market-note-0"],
	},
	"EV_MALI_FORGED_EVAC_REPORT": {
		"id": "EV_MALI_FORGED_EVAC_REPORT", "fact_id": "", "kind": "document", "source_scene": "SCN-M04",
		"title_th": "รายงานอพยพสองลายมือ",
		"summary_th": "ลายมือและเวลาแก้รายงานไม่ตรงกับใบรับของ ชี้ว่ามีคนเขียนว่าไม่มีคนหลังน้ำขึ้นแล้ว",
		"player_facing_th": "รายงานอพยพถูกแก้หลังเกิดเหตุ ลายมือหน้ารายงานไม่ตรงกับผู้รับของ",
		"legacy_ids": [],
	},
	"EV_BOUND_BOATMAN_NAME": {
		"id": "EV_BOUND_BOATMAN_NAME", "fact_id": "", "kind": "spirit_name", "source_scene": "SCN-M05",
		"title_th": "เชือกและชื่อคนลากเรือ",
		"summary_th": "เชือกผูกกับเสาชื่อคนตายที่ยังรอลูก ทำให้ทีมเลือกคืนชื่อแทนการทำลายเครื่องผูก",
		"player_facing_th": "คนลากเรือไม่ได้เป็นเพียงศัตรู เขายังรอเรือลูกอยู่",
		"legacy_ids": [],
	},
	"EV_SCHOOL_UNCROPPED_FILM": {
		"id": "EV_SCHOOL_UNCROPPED_FILM", "fact_id": "S_HOUSES_EXIST", "kind": "photo", "source_scene": "SCN-S02",
		"title_th": "ฟิล์มเต็มกรอบของครูแย้ม",
		"summary_th": "ฟิล์มเต็มกรอบเห็นบ้านใต้ถุนสูงเพิ่มสามหลังและเด็กถือผ้าขาวขอให้เรือมารับ",
		"player_facing_th": "ฟิล์มเต็มกรอบมีบ้านท้ายคุ้งที่ภาพติดโรงเรียนตัดออก",
		"legacy_ids": [],
	},
	"EV_SCHOOL_HIDDEN_ROSTER": {
		"id": "EV_SCHOOL_HIDDEN_ROSTER", "fact_id": "", "kind": "roster", "source_scene": "SCN-S05",
		"title_th": "สมุดชื่อหลังการบ้าน",
		"summary_th": "รายชื่อคนหลบฝนและคนตรวจงานทวีถูกซ่อนไว้ เพราะครูแย้มไม่กล้าส่งให้ตำรวจท้องถิ่น",
		"player_facing_th": "สมุดหลังการบ้านมีชื่อคนที่รายงานทางการไม่เคยถามหา",
		"legacy_ids": [],
	},
	"EV_PUMP_BYPASS_WORK_ORDER": {
		"id": "EV_PUMP_BYPASS_WORK_ORDER", "fact_id": "P_ALTERNATE_CONTROL", "kind": "work_order", "source_scene": "SCN-PM02",
		"title_th": "ใบสั่งงานวงจรสำรองของเอก",
		"summary_th": "ใบสั่งงานจากฝ่ายผู้รับเหมาทำให้เอกเดินสายสำรองข้ามการยืนยันความปลอดภัยบางส่วน",
		"player_facing_th": "เอกเคยติดตั้งวงจรสำรองโดยถูกบอกว่าเป็นงานทดสอบ",
		"legacy_ids": [],
	},
	"EV_PUMP_PANEL_LOG_MISMATCH": {
		"id": "EV_PUMP_PANEL_LOG_MISMATCH", "fact_id": "P_ALTERNATE_CONTROL", "kind": "machine_log", "source_scene": "SCN-PM02",
		"title_th": "บันทึกแผงที่ขัดกัน",
		"summary_th": "เวลาในแผงหลักและบันทึกสำรองขัดกัน ทำให้คำสั่งดูเหมือนมาจากแผงของสมพรทั้งที่ไม่ใช่",
		"player_facing_th": "บันทึกเวลาแผง A/B ไม่ตรงกัน มีคำสั่งจากจุดสำรอง",
		"legacy_ids": [],
	},
	"EV_RIT_PARTIAL_ACCOUNT": {
		"id": "EV_RIT_PARTIAL_ACCOUNT", "fact_id": "RIT_PARTIAL_TESTIMONY", "kind": "testimony", "source_scene": "SCN-PM03",
		"title_th": "คำให้การไม่ครบของลุงฤทธิ์",
		"summary_th": "ลุงฤทธิ์ยอมรับว่าเห็นสมพรหน้าแผงแต่ไม่เห็นเขากดปิด และเคยถูกขู่เรื่องลูกสาว",
		"player_facing_th": "ลุงฤทธิ์ไม่ได้เห็นสมพรกดปิด แต่เคยเซ็นคำให้การที่ไม่ครบ",
		"legacy_ids": [],
	},
	"EV_FATHER_FIELD_TAPE": {
		"id": "EV_FATHER_FIELD_TAPE", "fact_id": "FATHER_ORDER_OPEN", "kind": "tape", "source_scene": "SCN-PM04",
		"title_th": "เทปภาคสนามของสมพร",
		"summary_th": "เสียงสมพรสั่งให้เปิดทางออกแม่น้ำและถามว่าใครสั่งจากข้างนอก ไม่มีคำสั่งปิดอย่างที่สำเนาเคยใส่ร้าย",
		"player_facing_th": "เทปจริง: สมพรตะโกนให้เปิดทางหลักเพื่อช่วยคน",
		"legacy_ids": [],
	},
	"EV_AOM_MOTHER_BOUND_ITEM": {
		"id": "EV_AOM_MOTHER_BOUND_ITEM", "fact_id": "", "kind": "personal_item", "source_scene": "SCN-R02",
		"title_th": "ผ้าของแม่คำแก้ว",
		"summary_th": "ของของแม่คำแก้วถูกใช้เป็นจุดผูกเสียง ทำให้เสียงที่คุ้นเคยถูกเล่นซ้ำโดยไม่เข้าใจคำถามใหม่",
		"player_facing_th": "ผ้าของแม่คำแก้วถูกผูกไว้กับเครื่องเล่นเสียงในบ้าน",
		"legacy_ids": [],
	},
	"EV_BOAT_2118_TICKET": {
		"id": "EV_BOAT_2118_TICKET", "fact_id": "", "kind": "pier_record", "source_scene": "SCN-R03",
		"title_th": "บันทึกเรือเที่ยว 21:18",
		"summary_th": "เรือช่วยเหลือกลับฝั่งหลังเวลาที่ทางการว่าไม่มีใครออกไปอีก ชื่อบางคนถูกขูดออกเพื่อปกป้องผู้รอด",
		"player_facing_th": "เรือเที่ยว 21:18 มีผู้รอดขึ้นฝั่ง แต่ชื่อถูกขูดออก",
		"legacy_ids": [],
	},
	"EV_SPLICED_KLA_CASSETTE": {
		"id": "EV_SPLICED_KLA_CASSETTE", "fact_id": "R_EDITED_KLA_TAPE", "kind": "tape", "source_scene": "SCN-R05",
		"title_th": "รอยต่อเทปเสียงกล้า",
		"summary_th": "รอยต่อ เสียงฝน และเสียงห้องของม้วนไม่มีชื่อไม่ตรงกับต้นฉบับ พิสูจน์ว่าเสียงกล้าถูกตัดจากประโยคเก่า",
		"player_facing_th": "เสียงกล้าที่ล่อต้นมาจากเทปตัดต่อ ไม่ใช่เสียงสด",
		"legacy_ids": [],
	},
	"EV_FON_MASTER_TAPE": {
		"id": "EV_FON_MASTER_TAPE", "fact_id": "FON_PROTECT_WITNESS", "kind": "master_tape", "source_scene": "SCN-R05",
		"title_th": "ม้วนต้นฉบับของฝน",
		"summary_th": "ต้นฉบับยังมีชื่อทวีและแป้ง ฝนตัดเฉพาะสำเนาประกาศเพื่อไม่ให้ผู้รอดถูกตามตัว",
		"player_facing_th": "ฝนเก็บม้วนต้นฉบับไว้และตัดชื่อพยานเฉพาะในสำเนาประกาศ",
		"legacy_ids": [],
	},
	"EV_TOWER_BOUND_MIMIC": {
		"id": "EV_TOWER_BOUND_MIMIC", "fact_id": "", "kind": "ritual_object", "source_scene": "SCN-R06",
		"title_th": "ม้วนผูกเสียงที่หอเก่า",
		"summary_th": "ม้วนที่ผูกอยู่เล่นชื่อบ้านและเสียงคนซ้ำ แสดงความต่างของเสียงสด เทปตัดต่อ และเสียงผูกวิญญาณ",
		"player_facing_th": "เสียงผูกวิญญาณเลียนได้เฉพาะสิ่งที่เคยซึมซับ ไม่ได้รู้เหตุการณ์ใหม่",
		"legacy_ids": [],
	},
	"EV_RADIO_SPLICE_ARTIFACT": {
		"id": "EV_RADIO_SPLICE_ARTIFACT", "fact_id": "", "kind": "radio_trace", "source_scene": "SCN-MID03",
		"title_th": "จังหวะเทปในช่องวิทยุ",
		"summary_th": "เสียงกล้าในวิทยุตรงกับม้วนปลอมแบบไม่มีเสียงหายใจแทรก เป็นคำเตือนก่อนเผชิญหน้าเสก",
		"player_facing_th": "มีคนเปิดเทปเสียงกล้าอยู่ในช่องวิทยุเดียวกับเสก",
		"legacy_ids": [],
	},
	"EV_VAULT_SERVICE_MAP": {
		"id": "EV_VAULT_SERVICE_MAP", "fact_id": "", "kind": "map", "source_scene": "SCN-A304",
		"title_th": "แบบบันไดบริการที่หายไป",
		"summary_th": "แบบช่างมีทางลงใต้ประตูน้ำที่ไม่มีในแบบส่งตรวจ พิสูจน์ว่าห้องบริการถูกซ่อนด้วยงานก่อสร้าง",
		"player_facing_th": "แบบจริงมีบันไดบริการใต้ประตูน้ำที่ไม่มีในแบบทางการ",
		"legacy_ids": [],
	},
	"EV_VAULT_RITUAL_CACHE": {
		"id": "EV_VAULT_RITUAL_CACHE", "fact_id": "", "kind": "ritual_cache", "source_scene": "SCN-A305",
		"title_th": "ของผู้ตายในห้องบริการ",
		"summary_th": "เสื้อ เทป และของส่วนตัวของผู้ตายถูกรวมไว้ในห้องใต้ดิน แยกจากแบบวงจรและเอกสารบริษัท",
		"player_facing_th": "ห้องใต้ดินมีของผู้ตาย เทป และเอกสารงานก่อสร้างรวมกัน",
		"legacy_ids": [],
	},
	"EV_VAULT_ALTERNATE_LOG": {
		"id": "EV_VAULT_ALTERNATE_LOG", "fact_id": "P_ALTERNATE_CONTROL", "kind": "machine_log", "source_scene": "SCN-A305",
		"title_th": "สำเนาบันทึกแผงสำรองในห้องลับ",
		"summary_th": "สำเนาบันทึกและห่วงกุญแจบริการยืนยันว่าจุดสั่งงานสำรองมีอยู่จริงและถูกใช้คืนวิกฤต",
		"player_facing_th": "ห้องลับมีบันทึกจุดควบคุมสำรองที่แบบทางการไม่ยอมรับ",
		"legacy_ids": [],
	},
	"EV_GUIDE_RADIO_TAPES": {
		"id": "EV_GUIDE_RADIO_TAPES", "fact_id": "SEK_MANIPULATED", "kind": "radio_tapes", "source_scene": "SCN-A306",
		"title_th": "วิทยุและเทปของเสก",
		"summary_th": "เสกมีวิทยุตัวจริงและเครื่องเล่นเทปเสียงกล้า เขายอมรับว่าช่วยทีมจริงแต่หลอกเรื่องจุดหมายพิธี",
		"player_facing_th": "เสกไม่ใช่ผี เขาใช้วิทยุและเทปจริงเพื่อชี้ทางทีมเข้าห้องลับ",
		"legacy_ids": [],
	},
	"EV_KLA_TAPE_SPLICE_PROOF": {
		"id": "EV_KLA_TAPE_SPLICE_PROOF", "fact_id": "R_EDITED_KLA_TAPE", "kind": "tape", "source_scene": "SCN-A307",
		"title_th": "เทปเสกที่แยกประโยคกล้า",
		"summary_th": "ประโยค 'เปิดให้ผม' และ 'อย่าบอกใคร' ถูกแยกมาจากม้วนเดิมคนละช่วง ทำให้ฟังเหมือนบทสนทนาสด",
		"player_facing_th": "เครื่องของเสกเปิดประโยคกล้าจากเทปเก่าเป็นชุดเดียวกับที่ล่อต้น",
		"legacy_ids": [],
	},
	"EV_SOMPHON_ENTRY_LOG": {
		"id": "EV_SOMPHON_ENTRY_LOG", "fact_id": "FATHER_MURDER", "kind": "entry_log", "source_scene": "SCN-A308",
		"title_th": "บันทึกผู้เข้าห้องช่าง",
		"summary_th": "เวลาที่พนมเข้าห้องไม่ตรงกับสำนวนฆ่าตัวตาย และอยู่หลังเวลาที่ตำรวจอ้างว่าห้องล็อก",
		"player_facing_th": "บันทึกเข้าห้องชี้ว่าพนมเข้าไปหลังเวลาที่ไม่ควรมีใครอยู่",
		"legacy_ids": [],
	},
	"EV_PHANOM_PAYMENT_RECORD": {
		"id": "EV_PHANOM_PAYMENT_RECORD", "fact_id": "FATHER_MURDER", "kind": "payment_record", "source_scene": "SCN-A308",
		"title_th": "ใบจ่ายเงินของพนม",
		"summary_th": "ใบจ่ายเงินเชื่อมพนมกับคำสั่งเอาต้นฉบับจากสมพรและการจัดฉากฆ่าตัวตาย",
		"player_facing_th": "ใบจ่ายเงินของพนมเชื่อมฝ่ายเสี่ยเดชกับการปิดปากสมพร",
		"legacy_ids": [],
	},
	"EV_NOP_RITUAL_NOTES": {
		"id": "EV_NOP_RITUAL_NOTES", "fact_id": "NOP_MISTAKE", "kind": "ritual_notes", "source_scene": "SCN-A309",
		"title_th": "บันทึกแก้เส้นผูกของนพ",
		"summary_th": "นพจำแต่จุดผูกและยอมรับว่าไม่เคยจำชื่อเจ้าของ เขาแก้ของเก่าที่ไม่ใช่ฝีมืออาจารย์โดยไม่เข้าใจผล",
		"player_facing_th": "นพยอมรับว่าแก้พิธีผิดจุดเพราะหวังปลดวิญญาณ",
		"legacy_ids": [],
	},
	"EV_KLA_VERIFIED_TESTIMONY": {
		"id": "EV_KLA_VERIFIED_TESTIMONY", "fact_id": "KLA_ALIVE", "kind": "witness_testimony", "source_scene": "SCN-A310",
		"title_th": "คำให้การของกล้าตัวจริง",
		"summary_th": "กล้ายืนยันตัวด้วยความทรงจำส่วนตัวและเหตุการณ์ปัจจุบัน พร้อมคำให้การของทวีและแป้งที่เขาพาหลบหนี",
		"player_facing_th": "กล้าตัวจริงยังมีชีวิตและพิสูจน์ตัวเองโดยไม่ใช้เทป",
		"legacy_ids": [],
	},
	"EV_PHENG_BINDING_LEDGER": {
		"id": "EV_PHENG_BINDING_LEDGER", "fact_id": "PHENG_BOUND_DEAD", "kind": "ritual_ledger", "source_scene": "SCN-A311",
		"title_th": "สมุดผูกของของพ่อครูเพ็ง",
		"summary_th": "สมุดและคำยอมรับของพ่อครูเพ็งยืนยันว่าเขารับเงินผูกชื่อและของคนตายไว้ ก่อนถูกผู้ว่าจ้างหักหลัง",
		"player_facing_th": "พ่อครูเพ็งยอมรับว่าเคยผูกวิญญาณคนตายเพื่อเงินและความแค้น",
		"legacy_ids": [],
	},
	"EV_RIT_FULL_TESTIMONY": {
		"id": "EV_RIT_FULL_TESTIMONY", "fact_id": "RIT_PARTIAL_TESTIMONY", "kind": "testimony", "source_scene": "SCN-A303",
		"title_th": "คำให้การเต็มของลุงฤทธิ์",
		"summary_th": "ลุงฤทธิ์เล่าว่าเสียงสั่งปิดไม่ใช่สมพร และสมพรขอให้เก็บชื่อผู้รอดไว้เพราะพวกเขาถูกตามตัว",
		"player_facing_th": "ลุงฤทธิ์ยอมเล่าให้ครบว่าคำสั่งปิดไม่ใช่เสียงพ่อของต้น",
		"legacy_ids": [],
	},
	"EV_DIVERSION_STATE_FINAL": {
		"id": "EV_DIVERSION_STATE_FINAL", "fact_id": "FLOOD_REDIVERSION_STOPPED", "kind": "system_state", "source_scene": "SCN-A401",
		"title_th": "สถานะบานหลักหลังหยุดวิกฤต",
		"summary_th": "บานหลักเปิดรับทางออกก่อนทางเบี่ยงถูกกัน ระดับน้ำยังสูงแต่หยุดพุ่งเข้าบ้านท้ายคุ้ง",
		"player_facing_th": "ทีมหยุดการเบี่ยงน้ำซ้ำโดยไม่ทำให้น้ำย้อนเข้าตลาด",
		"legacy_ids": [],
	},
	"EV_DET_PROJECT_LEDGER": {
		"id": "EV_DET_PROJECT_LEDGER", "fact_id": "DET_COVERUP", "kind": "project_ledger", "source_scene": "SCN-A404",
		"title_th": "บัญชีโครงการของเสี่ยเดช",
		"summary_th": "เอกสารโครงการและที่ดินต่ำแสดงผลประโยชน์ของเสี่ยเดช พร้อมเส้นทางปกปิดรายงานอพยพและการตายของสมพร",
		"player_facing_th": "เอกสารโครงการพิสูจน์ว่าเสี่ยเดชได้ประโยชน์และปกปิดคดี",
		"legacy_ids": [],
	},
	"EV_CHUAP_ORDER_RECORD": {
		"id": "EV_CHUAP_ORDER_RECORD", "fact_id": "CHUAP_DIVERSION", "kind": "order_record", "source_scene": "SCN-A404",
		"title_th": "บันทึกคำสั่งของผู้ใหญ่จวบ",
		"summary_th": "ผู้ใหญ่จวบยอมรับว่าเซ็นเปลี่ยนทางน้ำเพื่อกันตลาดโดยเชื่อว่าท้ายคุ้งว่างแล้ว และต่อมาปกปิดความเสี่ยงที่ตนรับ",
		"player_facing_th": "ผู้ใหญ่จวบยอมรับต่อหน้าชาวบ้านว่าเป็นคนเซ็นคำสั่งเปลี่ยนทางน้ำ",
		"legacy_ids": [],
	},
}

const DISTRICT_METADATA := {
	"market": {
		"id": "market", "title_th": "ตลาดและท่าน้ำป้ามะลิ", "unordered": true, "unordered_group": CORE_DISTRICT_GROUP,
		"entry_scene": "SCN-M01", "completion_scene": "SCN-M06", "completion_flag": "MARKET_DONE",
		"ordered_scene_ids": ["SCN-M01", "SCN-M02", "SCN-M04", "SCN-M05", "SCN-M06"],
		"location_hint_th": "ตลาดริมคลอง โรงเก็บข้าว และท่าล่าง", "legacy_side_site_ids": ["icehouse", "weighhouse"],
	},
	"school_temple": {
		"id": "school_temple", "title_th": "โรงเรียนวัดและศาลเพียงตา", "unordered": true, "unordered_group": CORE_DISTRICT_GROUP,
		"entry_scene": "SCN-S01", "completion_scene": "SCN-S06", "completion_flag": "SCHOOL_DONE",
		"ordered_scene_ids": ["SCN-S01", "SCN-S02", "SCN-S05", "SCN-S06"],
		"location_hint_th": "โรงเรียนวัดคลองตาล ห้องสมุด และศาลท้ายโรงเรียน", "legacy_side_site_ids": ["rainlab", "observatory", "botany"],
	},
	"pump": {
		"id": "pump", "title_th": "สถานีสูบน้ำ 2", "unordered": true, "unordered_group": CORE_DISTRICT_GROUP,
		"entry_scene": "SCN-PM01", "completion_scene": "SCN-PM06", "completion_flag": "PUMP_DONE",
		"ordered_scene_ids": ["SCN-PM01", "SCN-PM02", "SCN-PM03", "SCN-PM04", "SCN-PM06"],
		"location_hint_th": "โรงสูบน้ำ ห้องแผงควบคุม และทางบริการหลังโรงสูบ", "legacy_side_site_ids": ["sluice", "mill"],
	},
	"river_tower": {
		"id": "river_tower", "title_th": "บ้านท้ายคุ้งและหอกระจายข่าว", "unordered": true, "unordered_group": CORE_DISTRICT_GROUP,
		"entry_scene": "SCN-R01", "completion_scene": "SCN-R06", "completion_flag": "RIVER_DONE",
		"ordered_scene_ids": ["SCN-R01", "SCN-R02", "SCN-R03", "SCN-R04", "SCN-R05", "SCN-R06"],
		"location_hint_th": "ท่าน้ำล่าง บ้านแม่คำแก้ว และหอกระจายข่าวเก่า", "legacy_side_site_ids": ["battery", "relay", "antenna"],
	},
}

# Compressed scene spine. The IDs are canonical where a matching authored scene
# exists; `compressed_from` records folds in adjacent authored scenes without
# copying all 851 lines into code.
const SCENE_DEFINITIONS := [
	{
		"id": "SCN-P00", "title_th": "ซองพัสดุเปียกฝน", "act": "ACT_0", "district": "prologue", "location_id": "ton_rented_room", "location_hint_th": "ห้องเช่าของต้นนอกหมู่บ้าน", "order_group": "prologue", "order_index": 0,
		"actor_presence": ["ton", "fon", "kla", "somphon"],
		"lines": [
			{"speaker": "fon", "channel": "tape", "text_th": "ต้น กูฝนเองนะ ถ้ามึงได้ฟังแล้วโทรกลับด้วย อย่าเพิ่งลงมาคลองตาลคนเดียว"},
			{"speaker": "kla", "channel": "edited_tape", "text_th": "พี่... ถ้าพี่ยังอยากเจอผม มาที่ท่าน้ำล่างก่อนฟ้าสางนะ"},
			{"speaker": "ton", "text_th": "ถ้ายังอยู่จริง... พี่จะไป"},
		],
		"objective_th": "เปิดซองพัสดุ ฟังเทปสองม้วน และหยิบเครื่องอัดเทปของพ่อ", "evidence_granted": ["EV_OPENING_UNMARKED_KLA_TAPE"], "facts_granted": [], "flags_set": ["FALSE_KLA_TAPE_RECEIVED"], "requires": {},
	},
	{
		"id": "SCN-P01", "title_th": "ป้ายรถข้างทุ่ง", "act": "ACT_0", "district": "prologue", "location_id": "village_road", "location_hint_th": "ถนนเข้าบ้านคลองตาลยามฝนค่ำ", "order_group": "prologue", "order_index": 1,
		"actor_presence": ["ton", "khim", "driver", "ghost"],
		"lines": [
			{"speaker": "driver", "text_th": "ไปได้แค่นี้นะน้อง น้ำมันขึ้นเร็ว เดี๋ยวรถลอย"},
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "ช่วยหน่อย..."},
			{"speaker": "khim", "text_th": "ต้น! มึงอย่าเอาไฟฉายส่องลงน้ำตรง ๆ!"},
		],
		"objective_th": "เดินตามทางเข้าหมู่บ้าน ทดลองเคลื่อนที่และหลบเสียงในคูน้ำ", "evidence_granted": [], "facts_granted": [], "flags_set": ["ARRIVED_KHLONG_TAN"], "requires": {"scenes": ["SCN-P00"]},
	},
	{
		"id": "SCN-P02", "title_th": "ร้านป้ามะลิ — รวมทีม", "act": "ACT_0", "district": "prologue", "location_id": "mali_shop", "location_hint_th": "ร้านป้ามะลิในตลาด", "order_group": "prologue", "order_index": 2, "shared_party": true,
		"actor_presence": ["mali"],
		"lines": [
			{"speaker": "mali", "text_th": "ไอ้ต้น... เอ็งกลับมาจริง ๆ ด้วย"},
			{"speaker": "aom", "text_th": "คนบ้านนี้ชอบบอกให้รอกันเนอะ ตอนน้ำมาคราวก่อนก็รอจนตาย"},
			{"speaker": "ek", "text_th": "เอก ช่างไฟ... เคยทำงานกับพ่อมึง"},
			{"speaker": "khim", "text_th": "อย่าเพิ่งต่อยกันเลย พวกเราต้องช่วยกันก่อน"},
		],
		"objective_th": "รวมทีมต้น ขิม อ้อม เอก ให้ครบสี่คนและรับวิทยุ", "evidence_granted": [], "facts_granted": [], "flags_set": ["PARTY_ASSEMBLED"], "requires": {"scenes": ["SCN-P01"]},
	},
	{
		"id": "SCN-P03", "title_th": "บ้านสมพร — เครื่องอัดเทป", "act": "ACT_0", "district": "prologue", "location_id": "somphon_house", "location_hint_th": "บ้านไม้ใต้ถุนสูงของครอบครัวต้น", "order_group": "prologue", "order_index": 3, "shared_party": true,
		"actor_presence": [],
		"lines": [
			{"speaker": "ton", "text_th": "กูไม่ได้กลับบ้านตั้งปี... กลิ่นมันยังเหมือนเดิมเลย"},
			{"speaker": "ek", "text_th": "เครื่องอัดเทปนั่นยังดีอยู่เหรอ"},
			{"speaker": "aom", "text_th": "หรือมันกำลังให้เราฟังอะไรที่เราไม่ได้อยากฟัง"},
		],
		"objective_th": "ปลดล็อกบ้านพัก ทดลองอัดและกรอฟังเสียงห้อง", "evidence_granted": [], "facts_granted": [], "flags_set": ["SAFEHOUSE_OPEN", "RECORDER_UNLOCKED"], "requires": {"scenes": ["SCN-P02"]},
	},
	{
		"id": "SCN-P04", "title_th": "คนหลังมุ้ง", "act": "ACT_0", "district": "prologue", "location_id": "abandoned_neighbor_house", "location_hint_th": "บ้านร้างข้างบ้านสมพร", "order_group": "prologue", "order_index": 4, "shared_party": true,
		"actor_presence": ["ghost"],
		"lines": [
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "ช่วยเปิดมุ้งให้หน่อยลูก"},
			{"speaker": "khim", "text_th": "คุณยายสาย... หนูไม่มาเอาของค่ะ แค่อยากรู้ว่าท่านรอใครอยู่"},
			{"speaker": "ton", "text_th": "...มันไม่ได้จะฆ่าเราแต่แรก"},
		],
		"objective_th": "ฟังเสียงผู้ตาย ระบุชื่อ และเลือกวิธีไม่ทำลายวิญญาณ", "evidence_granted": [], "facts_granted": [], "flags_set": ["NONLETHAL_SPIRIT_RULE_LEARNED"], "requires": {"scenes": ["SCN-P03"]},
	},
	{
		"id": "SCN-P05", "title_th": "เสียงแรกจากวิทยุ", "act": "ACT_0", "district": "prologue", "location_id": "market_outskirts", "location_hint_th": "ทางออกจากตลาดไปย่านแรก", "order_group": "prologue", "order_index": 5, "shared_party": true,
		"actor_presence": ["sek"],
		"lines": [
			{"speaker": "sek", "channel": "radio_live", "text_th": "เสก ทีมสื่อสารเก่า มึงอยู่กับไอ้ต้นใช่ไหม"},
			{"speaker": "khim", "text_th": "รู้ได้ไงว่าเราจะไปสะพาน"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "กูเห็นไฟฉายพวกมึงจากหอเก่า รีบหลบ!"},
		],
		"objective_th": "ทำตามคำเตือนวิทยุครั้งแรกและสังเกตว่าเสกช่วยจริง", "evidence_granted": [], "facts_granted": [], "flags_set": ["SEK_GUIDE_CONTACT"], "requires": {"scenes": ["SCN-P04"]},
	},
	{
		"id": "SCN-P06", "title_th": "ตั้งทีมก่อนออก", "act": "ACT_0", "district": "prologue", "location_id": "first_story_gate", "location_hint_th": "จุดรวมทีมก่อนเข้าย่านหลัก", "order_group": "prologue", "order_index": 6, "shared_party": true,
		"actor_presence": [],
		"lines": [
			{"speaker": "khim", "text_th": "ถ้าจะเข้าป่ากล้วย ไปด้วยกันให้ครบ อย่าเล่นเป็นพระเอกคนเดียว"},
			{"speaker": "aom", "text_th": "ถ้าใครหายไปอีกคน กูไม่เดินต่อ"},
			{"speaker": "ton", "text_th": "เออ ตกลง แยกกันหาได้ แต่เรื่องสำคัญรอครบก่อน"},
		],
		"objective_th": "ตั้งกฎรวมทีม ผู้เล่นจริงต้องพร้อมและบอทเดินมารวมก่อนเหตุการณ์สำคัญ", "evidence_granted": [], "facts_granted": [], "flags_set": ["PARTY_RALLY_RULES"], "requires": {"scenes": ["SCN-P05"]},
	},

	{
		"id": "SCN-M01", "title_th": "ร้านเก่ากับคนที่ยังรอ", "act": "ACT_I", "district": "market", "location_id": "mali_shop", "location_hint_th": "ร้านป้ามะลิและท่าน้ำหน้าโรงเก็บข้าว", "order_group": "district", "order_index": 10, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["mali"],
		"lines": [
			{"speaker": "mali", "text_th": "ต้น ป้าไม่อยากให้เอ็งอ่านบัญชีเล่มนี้ต่อหน้าคนทั้งตลาด"},
			{"speaker": "ek", "text_th": "เรือข้ามฟากไม่ได้หยุดหมดเหรอป้า"},
			{"speaker": "mali", "text_th": "ป้าจะเอาคนกลับ ไม่ใช่เอาเข่งกลับ... แต่ตอนนั้นต้องมีข้ออ้างให้เรือออก"},
		],
		"objective_th": "คุยกับป้ามะลิและเปิดพื้นที่ตรวจเอกสารตลาด", "evidence_granted": [], "facts_granted": [], "flags_set": ["MARKET_ENTERED"], "requires": {"scenes": ["SCN-P06"]},
	},
	{
		"id": "SCN-M02", "title_th": "บัญชีสามใบ — ข้าวสารสามกระสอบ", "act": "ACT_I", "district": "market", "location_id": "mali_ledger_table", "location_hint_th": "โต๊ะเอกสารในร้านป้ามะลิ", "order_group": "district", "order_index": 11, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["mali"],
		"lines": [
			{"speaker": "ek", "text_th": "ท่าบนงดเรือ ก็ไม่ได้แปลว่าท่าล่างไม่มีใครรับของนี่หว่า"},
			{"speaker": "aom", "text_th": "คนบ้านกูยังอยู่กันตอนนั้น... พวกมึงเขียนว่าอพยพหมดได้ไง"},
			{"speaker": "mali", "text_th": "เอ็งจะรู้ความจริงโดยไม่เอาชีวิตคนที่รอดไปเสี่ยงอีกก็ได้"},
		],
		"objective_th": "ตรวจใบรับข้าวสารสามกระสอบ ใบงดเรือ และแถบรถเที่ยวสุดท้าย แล้วยืนยันข้อสรุปด้วยตัวเอง", "evidence_granted": ["EV_MALI_RELIEF_RICE_RECEIPT"], "facts_granted": ["M_EVAC_NOT_COMPLETE"], "flags_set": ["MARKET_RICE_VERIFIED", "WITNESS_CONSENT_RESPECTED"], "requires": {"scenes": ["SCN-M01"]}, "compressed_from": ["SCN-M02"],
	},
	{
		"id": "SCN-M04", "title_th": "เอกสารสองลายมือ", "act": "ACT_I", "district": "market", "location_id": "rice_storehouse", "location_hint_th": "โรงเก็บข้าวและห้องเย็นเก่า", "order_group": "district", "order_index": 12, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["mali", "preecha"],
		"lines": [
			{"speaker": "preecha", "channel": "bound_voice", "text_th": "รับของ... เซ็นให้ก่อน... เดี๋ยวเขาว่าไม่มีใคร"},
			{"speaker": "ton", "text_th": "ลายมือหน้ารายงานนี่คนละคนกับที่เซ็นรับ"},
			{"speaker": "mali", "text_th": "คนของเสี่ยเดชมาขอสมุดไปคืนแรก"},
		],
		"objective_th": "เปรียบเทียบลายมือ เวลา และเสียงผู้รับของในโรงเก็บข้าว", "evidence_granted": ["EV_MALI_FORGED_EVAC_REPORT"], "facts_granted": [], "flags_set": ["MARKET_FORGERY_FOUND"], "requires": {"scenes": ["SCN-M02"], "evidence": ["EV_MALI_RELIEF_RICE_RECEIPT"]}, "care_opportunities": ["CARE_M_PREECHA"], "compressed_from": ["SCN-M03", "SCN-M04"],
	},
	{
		"id": "SCN-M05", "title_th": "คนลากเรือ", "act": "ACT_I", "district": "market", "location_id": "market_pier", "location_hint_th": "ท่าน้ำหน้าโรงเก็บข้าว", "order_group": "district", "order_index": 13, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["sek", "ghost"],
		"lines": [
			{"speaker": "khim", "text_th": "มันไม่ได้มองเรา มันมองสมุด!"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "ตีระฆังตรงเสา! เอาเชือกดำออกมาด้วย มันถึงจะหยุด"},
			{"speaker": "aom", "text_th": "เราเบนมันออกจากสมุดก่อน แล้วค่อยดูว่าควรถอดหรือไม่"},
		],
		"objective_th": "รอดจากคนลากเรือโดยใช้ระฆัง เสียง และการตัดสินใจเรื่องเครื่องผูก", "evidence_granted": ["EV_BOUND_BOATMAN_NAME"], "facts_granted": [], "flags_set": ["MARKET_BOATMAN_RESOLVED"], "requires": {"scenes": ["SCN-M04"]}, "care_opportunities": ["CARE_M_BOATMAN"],
	},
	{
		"id": "SCN-M06", "title_th": "ความจริงของตลาด", "act": "ACT_I", "district": "market", "location_id": "mali_shop", "location_hint_th": "ร้านป้ามะลิหลังเอาหลักฐานออกจากท่าน้ำ", "order_group": "district", "order_index": 14, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["mali", "sek"],
		"lines": [
			{"speaker": "aom", "text_th": "ใบรับของแผ่นเดียว ทำให้รายงานทั้งเล่มโกหก"},
			{"speaker": "mali", "text_th": "แผ่นเดียวมันยังพิสูจน์ไม่ได้ว่าใครสั่ง เอ็งต้องไปหาอีก"},
			{"speaker": "khim", "text_th": "ทำไมเขาถึงอยากได้ของมากกว่าชื่อคนวะ"},
		],
		"objective_th": "สรุปหลักฐานตลาดและเก็บคำเตือนเรื่องเสกไว้ในบันทึก", "evidence_granted": [], "facts_granted": [], "flags_set": ["MARKET_DONE"], "requires": {"scenes": ["SCN-M05"], "facts": ["M_EVAC_NOT_COMPLETE"]},
	},

	{
		"id": "SCN-S01", "title_th": "โรงเรียนวัดคลองตาล", "act": "ACT_I", "district": "school_temple", "location_id": "khlontan_school", "location_hint_th": "โรงเรียนเปียกชื้นและผนังรูปหมู่", "order_group": "district", "order_index": 20, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["yaem"],
		"lines": [
			{"speaker": "yaem", "text_th": "ครูทำตามรายชื่อที่เขาส่งมา ครูไม่ได้ไปนับทุกบ้าน"},
			{"speaker": "aom", "text_th": "มาหาชื่อคนที่ครูบอกว่าไม่อยู่แล้วค่ะ"},
			{"speaker": "khim", "text_th": "ครู กล้าฝากอะไรไว้ไหม"},
		],
		"objective_th": "สำรวจโรงเรียน รูปหมู่ และสมุดที่ครูแย้มซ่อนไว้", "evidence_granted": [], "facts_granted": [], "flags_set": ["SCHOOL_ENTERED"], "requires": {"scenes": ["SCN-P06"]},
	},
	{
		"id": "SCN-S02", "title_th": "ฟิล์มเต็มกรอบ", "act": "ACT_I", "district": "school_temple", "location_id": "school_darkroom", "location_hint_th": "ห้องอัดรูปหลังตู้ของโรงเรียน", "order_group": "district", "order_index": 21, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["yaem"],
		"lines": [
			{"speaker": "ek", "text_th": "นี่ไม่ใช่ขอบรูปธรรมดา มันตัดบ้านออกพอดีเลย"},
			{"speaker": "aom", "text_th": "พอไม่มีบ้านในรูป เขาก็พูดกันว่าไม่มีคนอยู่ได้ง่ายขึ้นค่ะ"},
			{"speaker": "khim", "text_th": "ธงผ้าขาว... สัญญาณขอให้เรือมารับ"},
		],
		"objective_th": "ใช้แสงตะเกียงเทียบฟิล์มเต็มกรอบกับรูปที่ถูกตัด", "evidence_granted": ["EV_SCHOOL_UNCROPPED_FILM"], "facts_granted": ["S_HOUSES_EXIST"], "flags_set": ["SCHOOL_FILM_VERIFIED"], "requires": {"scenes": ["SCN-S01"]},
	},
	{
		"id": "SCN-S05", "title_th": "ห้องสมุดกับชื่อที่เหลืออยู่", "act": "ACT_I", "district": "school_temple", "location_id": "school_library", "location_hint_th": "ห้องสมุดและศาลเพียงตาท้ายโรงเรียน", "order_group": "district", "order_index": 22, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["yaem", "chuen", "child_voice"],
		"lines": [
			{"speaker": "child_voice", "channel": "bound_voice", "text_th": "พี่ขิม... มาช่วยด้วย"},
			{"speaker": "yaem", "text_th": "คนตรวจงานคลอง เขามากับเด็กผู้หญิง... กล้าพาทั้งคู่ขึ้นเรือไป"},
			{"speaker": "chuen", "text_th": "อย่าเรียกเขาว่าของชั่ว เพราะคนเอาของชั่วมาทำต่างหาก"},
		],
		"objective_th": "แยกเสียงเลียนจากเด็กที่ยังมีชีวิต เทียบสมุดรายชื่อและเส้นทางพยาน", "evidence_granted": ["EV_SCHOOL_HIDDEN_ROSTER"], "facts_granted": [], "flags_set": ["SCHOOL_ROSTER_FOUND", "GHOST_VOICE_RULE_LEARNED"], "requires": {"scenes": ["SCN-S02"], "facts": ["S_HOUSES_EXIST"]}, "care_opportunities": ["CARE_S_CHILD_VOICE"], "compressed_from": ["SCN-S03", "SCN-S04", "SCN-S05"],
	},
	{
		"id": "SCN-S06", "title_th": "ระฆังวัดไม่ดังเอง", "act": "ACT_I", "district": "school_temple", "location_id": "temple_shrine", "location_hint_th": "ศาลเพียงตาท้ายโรงเรียน", "order_group": "district", "order_index": 23, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["chuen", "sek"],
		"lines": [
			{"speaker": "chuen", "text_th": "ถ้าจะเอาของคนตาย อย่าหยิบเหมือนหยิบของในร้าน ต้องรู้ก่อนว่าเอาไปทำอะไร"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "เอาของใต้ฐานศาลออกมาเถอะครับยาย มันผูกผีไว้"},
			{"speaker": "aom", "text_th": "ถ้าจะคืนชื่อให้แม่กู ต้องไม่ทำให้คนอื่นหายไปด้วย"},
		],
		"objective_th": "เลือกวิธีจัดการเครื่องผูกที่ศาลอย่างเคารพเจ้าของสถานที่", "evidence_granted": [], "facts_granted": [], "flags_set": ["SCHOOL_DONE"], "requires": {"scenes": ["SCN-S05"]}, "care_opportunities": ["CARE_S_SHRINE"],
	},

	{
		"id": "SCN-PM01", "title_th": "หน้าสถานีสูบน้ำ 2", "act": "ACT_I", "district": "pump", "location_id": "pump_station_2", "location_hint_th": "หน้าสถานีสูบน้ำและคันดิน", "order_group": "district", "order_index": 30, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["rit"],
		"lines": [
			{"speaker": "ek", "text_th": "ปั๊มมันทำงาน แต่วาล์วกลับไปอีกทาง ไม่ใช่ระบบธรรมดาแล้ว"},
			{"speaker": "rit", "text_th": "ต้น... เอ็งกลับทำไมตอนนี้"},
			{"speaker": "khim", "text_th": "งั้นช่วยเรื่องน้ำก่อนก็ได้ลุง เดี๋ยวชาวบ้านตายอีก"},
		],
		"objective_th": "เข้าถึงห้องแผงควบคุมโดยไม่เสี่ยงไฟฟ้าและฟังลุงฤทธิ์", "evidence_granted": [], "facts_granted": [], "flags_set": ["PUMP_ENTERED"], "requires": {"scenes": ["SCN-P06"]},
	},
	{
		"id": "SCN-PM02", "title_th": "ห้องแผงควบคุม", "act": "ACT_I", "district": "pump", "location_id": "pump_control_room", "location_hint_th": "แผง A/B และสมุดบันทึกในโรงสูบ", "order_group": "district", "order_index": 31, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": [],
		"lines": [
			{"speaker": "ek", "text_th": "ใครมาต่อกล่องนี่เพิ่ม... นี่มันงานกู"},
			{"speaker": "aom", "text_th": "ทำไมงานทดสอบถึงสั่งน้ำไปบ้านแม่กูได้"},
			{"speaker": "ton", "text_th": "แล้วมึงปิดปากอยู่ตั้งปี"},
		],
		"objective_th": "เทียบแผนผังปลอดภัย ใบสั่งงาน และบันทึกแผงสำรอง", "evidence_granted": ["EV_PUMP_BYPASS_WORK_ORDER", "EV_PUMP_PANEL_LOG_MISMATCH"], "facts_granted": ["P_ALTERNATE_CONTROL"], "flags_set": ["PUMP_BYPASS_PROVEN"], "requires": {"scenes": ["SCN-PM01"]},
	},
	{
		"id": "SCN-PM03", "title_th": "ลุงฤทธิ์ให้การ", "act": "ACT_I", "district": "pump", "location_id": "pump_control_room", "location_hint_th": "หน้าแผงควบคุมโรงสูบ", "order_group": "district", "order_index": 32, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["rit"],
		"lines": [
			{"speaker": "ton", "text_th": "ลุงเห็นพ่อกดปิดไหม"},
			{"speaker": "rit", "text_th": "...ไม่"},
			{"speaker": "rit", "text_th": "พ่อเอ็งขอให้ข้าเก็บชื่อคนที่รอดไว้ เพราะคนพวกนั้นถูกตาม"},
		],
		"objective_th": "เผชิญหน้าลุงฤทธิ์และแยกสิ่งที่เขาเห็นจากสิ่งที่เขาเซ็น", "evidence_granted": ["EV_RIT_PARTIAL_ACCOUNT"], "facts_granted": ["RIT_PARTIAL_TESTIMONY"], "flags_set": ["RIT_PARTIAL_ACCOUNT_HEARD"], "requires": {"scenes": ["SCN-PM02"], "facts": ["P_ALTERNATE_CONTROL"]},
	},
	{
		"id": "SCN-PM04", "title_th": "เทปเสียงแผงจริง", "act": "ACT_I", "district": "pump", "location_id": "pump_archive", "location_hint_th": "ตู้เทปภาคสนามของสมพร", "order_group": "district", "order_index": 33, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["rit", "somphon"],
		"lines": [
			{"speaker": "somphon", "channel": "tape", "text_th": "ฤทธิ์! บานหลักมันปิด! เปิดทางออกแม่น้ำ! เร็วเข้า!"},
			{"speaker": "rit", "channel": "tape", "text_th": "แผงเราไม่รับคำสั่งแล้วพี่!"},
			{"speaker": "ton", "text_th": "เขาตะโกนให้เปิด... พ่อกูพยายามช่วย"},
		],
		"objective_th": "ฟังเทปต้นฉบับของสมพรเทียบกับเวลาแผงและเสียงสัญญาณสำรอง", "evidence_granted": ["EV_FATHER_FIELD_TAPE"], "facts_granted": ["FATHER_ORDER_OPEN"], "flags_set": ["FATHER_OPEN_ORDER_PROVEN"], "requires": {"scenes": ["SCN-PM03"]},
	},
	{
		"id": "SCN-PM06", "title_th": "ประตูหลังโรงสูบ", "act": "ACT_I", "district": "pump", "location_id": "pump_service_door", "location_hint_th": "ช่องบริการหลังห้องแผง", "order_group": "district", "order_index": 34, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["rit", "ghost"],
		"lines": [
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "ประตู... ไม่ได้อยู่ตรงนี้"},
			{"speaker": "ek", "text_th": "นี่กุญแจห้องบริการใต้ดิน... แผนที่บริษัทฉีกห้องนี้ออก"},
			{"speaker": "ton", "text_th": "กูไม่ได้ต้องการให้พ่อปกป้องจนต้องตาย"},
		],
		"objective_th": "หยุดวงจรหลอกของผู้เฝ้าใต้แผงและเก็บแผนที่ทางบริการ", "evidence_granted": [], "facts_granted": [], "flags_set": ["VAULT_ROUTE_KNOWN", "PUMP_DONE"], "requires": {"scenes": ["SCN-PM04"], "facts": ["FATHER_ORDER_OPEN"]}, "care_opportunities": ["CARE_P_SHIFT_WORKER"], "compressed_from": ["SCN-PM05", "SCN-PM06"],
	},

	{
		"id": "SCN-R01", "title_th": "ท่าน้ำล่าง — อ้อมกลับบ้าน", "act": "ACT_I", "district": "river_tower", "location_id": "lower_landing", "location_hint_th": "บ้านท้ายคุ้งครึ่งจมน้ำ", "order_group": "district", "order_index": 40, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["ghost"],
		"lines": [
			{"speaker": "aom", "text_th": "บ้านกูอยู่ตรงนั้น... ห้องแม่อยู่ด้านบน"},
			{"speaker": "khim", "text_th": "อ้อม กูลงเรือมาแล้ว แต่เข้าไปไม่ถึง"},
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "อ้อม กินข้าวหรือยังลูก"},
		],
		"objective_th": "ข้ามไปท่าน้ำล่างและตรวจรอยระดับน้ำบ้านของอ้อม", "evidence_granted": [], "facts_granted": [], "flags_set": ["RIVER_ENTERED"], "requires": {"scenes": ["SCN-P06"]},
	},
	{
		"id": "SCN-R02", "title_th": "บ้านแม่คำแก้ว", "act": "ACT_I", "district": "river_tower", "location_id": "mae_khamkaew_house", "location_hint_th": "ชั้นบนของบ้านแม่คำแก้ว", "order_group": "district", "order_index": 41, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": [],
		"lines": [
			{"speaker": "aom", "text_th": "แม่ไม่เคยยอมกินก่อนลูก... แล้วคืนนั้นยังไปช่วยลูกคนอื่นอีก"},
			{"speaker": "khim", "text_th": "แม่มึงพาเด็กขึ้นบันไดจริง ๆ กูเห็นตอนเรือเทียบท่า"},
			{"speaker": "aom", "text_th": "ถ้าเป็นแม่จริง ๆ แม่ไม่ใช้เสียงตัวเองมาหลอกกู"},
		],
		"objective_th": "ตรวจของในบ้าน แยกเสียงแม่จากเครื่องเล่นเทปที่ถูกผูกไว้", "evidence_granted": ["EV_AOM_MOTHER_BOUND_ITEM"], "facts_granted": [], "flags_set": ["AOM_MOTHER_ITEM_FOUND"], "requires": {"scenes": ["SCN-R01"]}, "care_opportunities": ["CARE_R_KHAMKAEW"],
	},
	{
		"id": "SCN-R03", "title_th": "เรือเที่ยว 21:18", "act": "ACT_I", "district": "river_tower", "location_id": "ferry_pier", "location_hint_th": "ท่าเรือและสมุดเดินเรือของลุงขวัญ", "order_group": "district", "order_index": 42, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["kwan"],
		"lines": [
			{"speaker": "kwan", "text_th": "คนขับเรือเที่ยวดึกไม่ได้รับจ้างขนคน มันออกไปช่วยกันเอง"},
			{"speaker": "khim", "text_th": "กล้าอยู่กับกูตอนออก"},
			{"speaker": "kwan", "text_th": "แล้วตอนกลับ มันไม่ได้มากับเอ็ง"},
		],
		"objective_th": "เทียบสมุดท่า เวลาเรือ และรอยขูดชื่อผู้รอด", "evidence_granted": ["EV_BOAT_2118_TICKET"], "facts_granted": [], "flags_set": ["WITNESS_BOAT_PATH_FOUND"], "requires": {"scenes": ["SCN-R02"]},
	},
	{
		"id": "SCN-R04", "title_th": "หอกระจายข่าว — ฝนเจอต้น", "act": "ACT_I", "district": "river_tower", "location_id": "old_broadcast_tower", "location_hint_th": "หอกระจายข่าวเก่าที่เต็มไปด้วยม้วนเทป", "order_group": "district", "order_index": 43, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["fon"],
		"lines": [
			{"speaker": "fon", "text_th": "มึงมาแล้วจริง ๆ"},
			{"speaker": "ton", "text_th": "มึงส่งเทปกล้ามาให้กูใช่ไหม"},
			{"speaker": "fon", "text_th": "ต้น... อันนี้กูไม่ได้ใส่ไป"},
		],
		"objective_th": "พบฝนที่หอเก่าและแสดงม้วนไม่มีชื่อให้เธอตรวจ", "evidence_granted": [], "facts_granted": [], "flags_set": ["FON_MET"], "requires": {"scenes": ["SCN-R03"]},
	},
	{
		"id": "SCN-R05", "title_th": "รอยต่อเทปสองชั้น", "act": "ACT_I", "district": "river_tower", "location_id": "tower_tape_desk", "location_hint_th": "โต๊ะตรวจเทปในหอกระจายข่าว", "order_group": "district", "order_index": 44, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["fon"],
		"lines": [
			{"speaker": "fon", "text_th": "กูตัดเทปจริง... แต่กูไม่ได้ตัดเพื่อใส่ร้ายพ่อมึง"},
			{"speaker": "fon", "text_th": "ในนั้นมีชื่อเด็กกับคนที่กำลังถูกตาม ถ้าออกอากาศตอนนั้น เขาไม่รอด"},
			{"speaker": "ek", "text_th": "เสียงกล้าตัดจากประโยคเมื่อปีที่แล้วจริง แต่เสียงฝนพื้นหลังคนละที่"},
		],
		"objective_th": "ฟังต้นฉบับของฝนแบบส่วนตัว ตรวจรอยต่อและเสียงห้องของม้วนปลอม", "evidence_granted": ["EV_SPLICED_KLA_CASSETTE", "EV_FON_MASTER_TAPE"], "facts_granted": ["R_EDITED_KLA_TAPE", "FON_PROTECT_WITNESS"], "flags_set": ["FON_MASTER_SECURED", "WITNESS_CONSENT_RESPECTED"], "requires": {"scenes": ["SCN-R04"]}, "care_opportunities": ["CARE_R_TOWER_ECHO"],
	},
	{
		"id": "SCN-R06", "title_th": "เสียงเหนือคุ้ง", "act": "ACT_I", "district": "river_tower", "location_id": "tower_transmitter", "location_hint_th": "เครื่องส่งเก่าและจุดผูกเสียงบนหอ", "order_group": "district", "order_index": 45, "unordered_group": CORE_DISTRICT_GROUP, "shared_party": true,
		"actor_presence": ["fon", "sek", "ghost"],
		"lines": [
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "บ้านคำแก้ว... มีคน... มีคน..."},
			{"speaker": "sek", "channel": "radio_live", "text_th": "รีบย้ายม้วนเทปที่ผูกอยู่ข้างเครื่องเถอะ"},
			{"speaker": "khim", "text_th": "กล้าจริงไม่พูดวนแบบนี้หรอก"},
		],
		"objective_th": "จัดการม้วนผูกเสียงที่หอและบันทึกข้อสงสัยเกี่ยวกับเสก", "evidence_granted": ["EV_TOWER_BOUND_MIMIC"], "facts_granted": [], "flags_set": ["RIVER_DONE", "SEK_SUSPICION_RAISED"], "requires": {"scenes": ["SCN-R05"], "facts": ["R_EDITED_KLA_TAPE", "FON_PROTECT_WITNESS"]},
	},

	{
		"id": "SCN-MID01", "title_th": "หลังคืนหลักฐานสองย่าน", "act": "ACT_II", "district": "shared", "location_id": "nearest_safe_point", "location_hint_th": "จุดพักที่ใกล้ที่สุดหลังย่านใดก็ได้สองย่าน", "order_group": "midpoint", "order_index": 50, "shared_party": true,
		"actor_presence": ["sek"],
		"lines": [
			{"speaker": "ek", "text_th": "ทุกครั้งที่เราขยับของผูก มันยิ่งมีเสียงมา"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "นั่นล่ะอาการก่อนมันสงบ ต้องทำต่อให้ครบ"},
			{"speaker": "ton", "text_th": "แล้วทำไมคนที่นี่ดูเหมือนกลัวเรามากกว่ากลัวผี"},
		],
		"objective_th": "รับรู้ผลของการย้ายเครื่องผูก เมื่อน้ำขึ้นสู่ระดับแรก", "evidence_granted": [], "facts_granted": [], "flags_set": ["FLOOD_PHASE_1"], "requires": {"core_districts_complete": 2},
	},
	{
		"id": "SCN-MID02", "title_th": "อ้อมกับแม่ชื่น", "act": "ACT_II", "district": "shared", "location_id": "temple_shrine", "location_hint_th": "ศาลเพียงตา", "order_group": "midpoint", "order_index": 51, "shared_party": true,
		"actor_presence": ["chuen"],
		"lines": [
			{"speaker": "chuen", "text_th": "ผีคนตาย กับผีที่อยู่กับคลองมานาน มันไม่ใช่พวกเดียวกัน"},
			{"speaker": "chuen", "text_th": "ถ้าเอาของพวกนั้นไปรวมกันที่ประตูน้ำ มันอาจเรียกสิ่งที่ถูกกันไว้"},
			{"speaker": "chuen", "text_th": "ถ้าคนพูดให้เอาของไปที่ไหน ให้ถามก่อนว่าเขาจะเอาไปทำอะไร"},
		],
		"objective_th": "ฟังกฎผีเก่า ผีใหม่ และเครื่องผูกจากแม่ชื่น", "evidence_granted": [], "facts_granted": [], "flags_set": ["RITUAL_WARNING_HEARD"], "requires": {"scenes": ["SCN-MID01"]},
	},
	{
		"id": "SCN-MID03", "title_th": "จังหวะที่ไม่ควรมีในเทป", "act": "ACT_II", "district": "shared", "location_id": "radio_channel", "location_hint_th": "ช่องวิทยุของทีม", "order_group": "midpoint", "order_index": 52, "shared_party": true,
		"actor_presence": ["sek", "kla"],
		"lines": [
			{"speaker": "sek", "channel": "radio_live", "text_th": "ถ้ากลัวกูหลอก ถามอะไรมาสักข้อ"},
			{"speaker": "kla", "channel": "edited_radio", "text_th": "พี่ต้น ... อย่าบอกใคร"},
			{"speaker": "ek", "text_th": "กูว่ามีคนเปิดเล่นอยู่ในช่องเดียวกัน"},
		],
		"objective_th": "ทดสอบเสียงวิทยุและจับจังหวะเทปที่ไม่ควรมี", "evidence_granted": ["EV_RADIO_SPLICE_ARTIFACT"], "facts_granted": [], "flags_set": ["SEK_RADIO_DOUBTED"], "requires": {"scenes": ["SCN-MID02"]},
	},

	{
		"id": "SCN-FB01", "title_th": "สมพรสอนต้นฟังเสียง", "act": "TRANSITION", "district": "flashback", "location_id": "somphon_house_memory", "location_hint_th": "ความทรงจำในบ้านสมพร", "order_group": "transition", "order_index": 53, "shared_party": false,
		"actor_presence": ["somphon", "ton"],
		"lines": [
			{"speaker": "somphon", "channel": "memory", "text_th": "ไม่ต้องรีบกดอัด ฟังก่อนว่าในห้องมีเสียงอะไร"},
			{"speaker": "ton", "text_th": "พ่อคงอยากให้กูฟังให้ดีกว่านี้"},
		],
		"objective_th": "เล่นความทรงจำสั้นเพื่อเข้าใจการเทียบเสียงห้อง", "evidence_granted": [], "facts_granted": [], "flags_set": ["ROOM_TONE_TUTORIAL"], "requires": {"scenes": ["SCN-P03"]},
	},
	{
		"id": "SCN-FB02", "title_th": "คืนเรือปี 2546", "act": "TRANSITION", "district": "flashback", "location_id": "flood_rescue_memory", "location_hint_th": "เส้นทางเรือช่วยเหลือคืนวิกฤต", "order_group": "transition", "order_index": 54, "shared_party": true,
		"actor_presence": ["kla", "paeng", "tawi"],
		"lines": [
			{"speaker": "khim", "channel": "memory", "text_th": "กล้า! พาเด็กขึ้นมาก่อน!"},
			{"speaker": "kla", "channel": "memory", "text_th": "ยังมีลุงทวีอยู่ข้างหลัง! ผมกลับมารับ!"},
			{"speaker": "aom", "text_th": "กูยังโกรธอยู่... แต่กูรู้ว่ามึงไม่ได้ยืนดูเฉย ๆ"},
		],
		"objective_th": "เล่นช่วงเรือช่วยเหลือปี 2546 และเห็นว่ากล้าพาพยานหนี", "evidence_granted": [], "facts_granted": [], "flags_set": ["RESCUE_MEMORY_PLAYED"], "requires": {"all_core_districts": true},
	},
	{
		"id": "SCN-A301", "title_th": "พายุใหญ่เปลี่ยนทาง", "act": "ACT_III", "district": "shared", "location_id": "village_wide", "location_hint_th": "ถนนและคันดินเมื่อน้ำเริ่มล้นอีกครั้ง", "order_group": "act3", "order_index": 60, "shared_party": true,
		"actor_presence": ["sek"],
		"lines": [
			{"speaker": "ek", "text_th": "บาน A มันยังไม่เปิด! ถ้าปล่อยไว้บ้านท้ายคุ้งโดนอีกรอบ"},
			{"speaker": "aom", "text_th": "ไม่ได้อีกแล้ว... กูไม่ยอม"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "ยังไม่ต้องไปช่วยคน เอาของที่ได้มาห้องใต้ดินก่อน"},
		],
		"objective_th": "รับมือพายุระดับสองและเลือกเส้นทางช่วยคนก่อนลงห้องลับ", "evidence_granted": [], "facts_granted": [], "flags_set": ["FLOOD_PHASE_2"], "requires": {"scenes": ["SCN-MID03", "SCN-FB02"], "all_core_districts": true},
	},
	{
		"id": "SCN-A302", "title_th": "เรืออพยพครั้งใหม่", "act": "ACT_III", "district": "shared", "location_id": "rescue_boat_route", "location_hint_th": "เส้นทางเรืออพยพชาวบ้าน", "order_group": "act3", "order_index": 61, "shared_party": true,
		"actor_presence": ["child"],
		"lines": [
			{"speaker": "child", "text_th": "พี่! แม่ผมยังอยู่ข้างใน!"},
			{"speaker": "khim", "text_th": "ต้น หัวเรือไว้ เอกดูน้ำมัน อ้อมเรียกคนบนหลังคา"},
			{"speaker": "ton", "text_th": "พากลับก่อน เดี๋ยววนมา!"},
		],
		"objective_th": "ขับเรืออพยพชาวบ้านโดยไม่เอาคนเกินความจุและกลับมารับครบ", "evidence_granted": [], "facts_granted": [], "flags_set": ["CIVILIAN_RESCUE_DONE"], "requires": {"scenes": ["SCN-A301"]},
	},
	{
		"id": "SCN-A303", "title_th": "ลุงฤทธิ์ยอมพูดจนหมด", "act": "ACT_III", "district": "shared", "location_id": "pump_station_2", "location_hint_th": "จุดพักใกล้โรงสูบหลังอพยพ", "order_group": "act3", "order_index": 62, "shared_party": true,
		"actor_presence": ["rit"],
		"lines": [
			{"speaker": "rit", "text_th": "ปีที่แล้วข้าได้ยินคนสั่งปิดจากวิทยุช่าง แต่เสียงไม่ใช่พ่อเอ็ง"},
			{"speaker": "rit", "text_th": "ข้าไม่ได้ขอให้เอ็งให้อภัย ข้าขอให้เอ็งเล่าให้ถูก"},
		],
		"objective_th": "บันทึกคำให้การเต็มของลุงฤทธิ์ก่อนเข้าห้องลับ", "evidence_granted": ["EV_RIT_FULL_TESTIMONY"], "facts_granted": ["RIT_PARTIAL_TESTIMONY"], "flags_set": ["RIT_FULL_TESTIMONY_RECORDED"], "requires": {"scenes": ["SCN-A302"], "facts": ["RIT_PARTIAL_TESTIMONY", "FATHER_ORDER_OPEN"]},
	},
	{
		"id": "SCN-A304", "title_th": "กุญแจห้องที่ไม่มีในแบบ", "act": "ACT_III", "district": "shared", "location_id": "vault_approach", "location_hint_th": "ทางเข้าประตูน้ำก่อนรวมทีมลงใต้ดิน", "order_group": "act3", "order_index": 63, "shared_party": true,
		"actor_presence": ["fon"],
		"lines": [
			{"speaker": "ek", "text_th": "แบบช่างแผ่นนี้มีบันไดลงไป แต่แบบที่ส่งให้ตรวจไม่มี"},
			{"speaker": "fon", "channel": "radio_live", "text_th": "กูเจอชื่อคนรับส่งเทปมึงแล้ว... เสก"},
			{"speaker": "ton", "text_th": "เราไม่เข้าไม่ได้แล้ว แต่เข้าแบบไม่เชื่อมัน"},
		],
		"objective_th": "ตรวจแบบทางบริการ ยืนยันรวมทีมสี่คน และเตรียมเข้าห้องลับ", "evidence_granted": ["EV_VAULT_SERVICE_MAP"], "facts_granted": [], "flags_set": ["VAULT_GATE_READY"], "requires": {"scenes": ["SCN-A303", "SCN-FB01"], "flags": ["VAULT_ROUTE_KNOWN"]},
	},
	{
		"id": "SCN-CAMP04", "title_th": "ก่อนลงห้องลับ", "act": "ACT_III", "district": "camp", "location_id": "safehouse", "location_hint_th": "บ้านพักก่อนประตูห้องบริการ", "order_group": "act3", "order_index": 64, "shared_party": true,
		"actor_presence": [],
		"lines": [
			{"speaker": "aom", "text_th": "ถ้าเจอของแม่กู ใครก็อย่าเพิ่งหยิบ บอกกูก่อน"},
			{"speaker": "ek", "text_th": "ถ้าเจอแบบวงจร กูจะไม่ซ่อนอีก"},
			{"speaker": "ton", "text_th": "ถ้ากูได้ยินเสียงกล้า... กูจะไม่วิ่งไปคนเดียว"},
		],
		"objective_th": "ให้ทั้งสี่คนสัญญาก่อนลงห้องลับและตรวจเช็กพอยต์", "evidence_granted": [], "facts_granted": [], "flags_set": ["FULL_TEAM_COMMITMENT"], "requires": {"scenes": ["SCN-A304"]},
	},
	{
		"id": "SCN-A305", "title_th": "ห้องลับใต้ประตูน้ำ", "act": "ACT_III", "district": "vault", "location_id": "hidden_service_room", "location_hint_th": "ห้องบริการใต้ประตูน้ำ", "order_group": "act3", "order_index": 65, "shared_party": true,
		"actor_presence": ["sek", "ghost"],
		"lines": [
			{"speaker": "ek", "text_th": "นี่มันห้องบริการจริง ๆ... แต่ใครเอาเทปกับเสื้อคนตายมาเก็บเต็มห้องวะ"},
			{"speaker": "aom", "text_th": "นั่นผ้าของแม่กู"},
			{"speaker": "sek", "channel": "radio_live", "text_th": "เอาของทุกจุดวางลงบนโต๊ะกลาง แล้วล็อกประตูจากข้างใน"},
		],
		"objective_th": "สำรวจห้องบริการ แยกเอกสารงานก่อสร้างจากของผูกวิญญาณ และอย่าแตะโดยไม่ตรวจ", "evidence_granted": ["EV_VAULT_RITUAL_CACHE", "EV_VAULT_ALTERNATE_LOG"], "facts_granted": ["P_ALTERNATE_CONTROL"], "flags_set": ["VAULT_ENTERED"], "requires": {"scenes": ["SCN-CAMP04"]},
	},
	{
		"id": "SCN-A306", "title_th": "คนช่วยชีวิตที่หลอกเรา", "act": "ACT_III", "district": "vault", "location_id": "hidden_service_room", "location_hint_th": "ศูนย์กลางห้องลับและตะแกรงบริการ", "order_group": "act3", "order_index": 66, "shared_party": true,
		"actor_presence": ["sek"],
		"lines": [
			{"speaker": "sek", "text_th": "จำสะพานที่กูช่วยมึงได้ไหม กูช่วยจริง"},
			{"speaker": "aom", "text_th": "คนที่ต้องแลกคือคนตาย ไม่ใช่มึง"},
			{"speaker": "sek", "text_th": "เออ กูโกหก แต่เรื่องที่กูบอกว่าเสี่ยเดชทำคนตาย... กูไม่ได้โกหก"},
		],
		"objective_th": "เผชิญหน้าเสกและพิสูจน์ว่าคนชี้ทางช่วยจริงแต่จงใจหลอก", "evidence_granted": ["EV_GUIDE_RADIO_TAPES"], "facts_granted": ["SEK_MANIPULATED"], "flags_set": ["SEK_BETRAYAL_REVEALED"], "requires": {"scenes": ["SCN-A305"]},
	},
	{
		"id": "SCN-A307", "title_th": "กล้าจากม้วนเทปไม่ได้อยู่ตรงนี้", "act": "ACT_III", "district": "vault", "location_id": "hidden_service_room", "location_hint_th": "เครื่องเล่นเทปของเสก", "order_group": "act3", "order_index": 67, "shared_party": true,
		"actor_presence": ["fon", "chuen", "kla"],
		"lines": [
			{"speaker": "fon", "channel": "radio_live", "text_th": "ม้วนของกล้าที่กูเคยเก็บ มีอยู่แค่สองประโยคนี้"},
			{"speaker": "khim", "text_th": "มันเอามาต่อให้เหมือนคนพูดกับเรา"},
			{"speaker": "chuen", "channel": "radio_live", "text_th": "ของผูกมันจำเสียงเก่าได้... ไม่ได้แปลว่ามันรู้ใจคน"},
		],
		"objective_th": "แยกเสียงกล้าจากเทป เสียงผูกวิญญาณ และเสียงคนจริง", "evidence_granted": ["EV_KLA_TAPE_SPLICE_PROOF"], "facts_granted": ["R_EDITED_KLA_TAPE"], "flags_set": ["FALSE_KLA_VOICE_DISMANTLED"], "requires": {"scenes": ["SCN-A306"], "facts": ["SEK_MANIPULATED", "R_EDITED_KLA_TAPE"]},
	},
	{
		"id": "SCN-A308", "title_th": "ความตายของช่างสมพร", "act": "ACT_III", "district": "vault", "location_id": "vault_document_cabinet", "location_hint_th": "ตู้เอกสารและเครื่องอัดสำรองในห้องลับ", "order_group": "act3", "order_index": 68, "shared_party": true,
		"actor_presence": ["somphon", "phanom"],
		"lines": [
			{"speaker": "somphon", "channel": "tape", "text_th": "เรื่องน้ำพวกมึงทำ กูไม่รับแทน!"},
			{"speaker": "phanom", "channel": "tape", "text_th": "เสี่ยบอกให้เอาต้นฉบับ ไม่งั้นมึงไม่ได้ไปไหน"},
			{"speaker": "ton", "text_th": "...เขาไม่ได้ฆ่าตัวตาย"},
		],
		"objective_th": "เทียบบันทึกเข้าห้อง ใบจ่ายเงินพนม และเสียงเผชิญหน้าของสมพร", "evidence_granted": ["EV_SOMPHON_ENTRY_LOG", "EV_PHANOM_PAYMENT_RECORD"], "facts_granted": ["FATHER_MURDER"], "flags_set": ["FATHER_MURDER_PROVEN"], "requires": {"scenes": ["SCN-A307"]},
	},
	{
		"id": "SCN-A309", "title_th": "คนที่พ่อครูเรียกว่าลูกศิษย์", "act": "ACT_III", "district": "vault", "location_id": "vault_occult_chamber", "location_hint_th": "ทางออกห้องพิธีในห้องลับ", "order_group": "act3", "order_index": 69, "shared_party": true,
		"actor_presence": ["nop"],
		"lines": [
			{"speaker": "nop", "text_th": "อย่าเพิ่งเอาของทุกชิ้นมาวางรวมกัน! ผมเป็นคนแอบแก้เส้นผูกที่ศาล"},
			{"speaker": "nop", "text_th": "ผมคิดว่าถ้าปลดของทีละชิ้น คนตายจะได้ไป แต่ผมไปแก้ของเก่าที่ไม่ใช่ฝีมืออาจารย์ด้วย"},
			{"speaker": "ton", "text_th": "กูจะช่วย ถ้ามึงยอมให้เราตรวจทุกอย่างเอง"},
		],
		"objective_th": "ตรวจบันทึกของนพและเลือกให้เขาพาไปดูจุดที่ยังไม่ขยับ", "evidence_granted": ["EV_NOP_RITUAL_NOTES"], "facts_granted": ["NOP_MISTAKE"], "flags_set": ["NOP_ALTERNATE_RITUAL_PATH"], "requires": {"scenes": ["SCN-A308"]},
	},
	{
		"id": "SCN-A310", "title_th": "กล้าตัวจริง", "act": "ACT_III", "district": "vault", "location_id": "service_levee_exit", "location_hint_th": "ทางขึ้นคันดินบริการจากห้องลับ", "order_group": "act3", "order_index": 70, "shared_party": true,
		"actor_presence": ["kla", "tawi", "paeng"],
		"lines": [
			{"speaker": "kla", "text_th": "พี่ต้น... อย่าทำเสียงดัง ผมเจ็บขาอยู่"},
			{"speaker": "kla", "text_th": "ถ้าผมเป็นตัวปลอม ผมคงไม่รู้ว่าพี่เอาเงินในกระปุกผมไปซื้อเทปวงนั้น"},
			{"speaker": "khim", "text_th": "กล้า... กูขอโทษที่บอกใครไม่ได้"},
		],
		"objective_th": "ยืนยันกล้าตัวจริงด้วยคำถามปัจจุบันและหลักฐานพยาน ไม่ใช่เสียงเทป", "evidence_granted": ["EV_KLA_VERIFIED_TESTIMONY"], "facts_granted": ["KLA_ALIVE"], "flags_set": ["REAL_KLA_SECURED"], "requires": {"scenes": ["SCN-A309"], "facts": ["NOP_MISTAKE"]},
	},
	{
		"id": "SCN-A311", "title_th": "พ่อครูเพ็งออกจากเงา", "act": "ACT_III", "district": "vault", "location_id": "ritual_grate", "location_hint_th": "ตะแกรงพิธีในห้องลับ", "order_group": "act3", "order_index": 71, "shared_party": true,
		"actor_presence": ["pheng", "nop"],
		"lines": [
			{"speaker": "pheng", "text_th": "ข้าเอาเงินมัน ข้ายอมทำเรื่องต่ำช้า... พอมันหักหลังข้า ข้าเลยเอาคืน"},
			{"speaker": "aom", "text_th": "เอาคืนด้วยเสียงแม่กูเนี่ยนะ!"},
			{"speaker": "nop", "text_th": "อาจารย์ไม่ได้คุมอะไรแล้ว สิ่งใต้ประตูน้ำมันไม่ใช่คนที่ตายปีที่แล้ว!"},
		],
		"objective_th": "เผชิญหน้าพ่อครูเพ็งและบังคับให้ยอมรับผลของพิธีผูกคนตาย", "evidence_granted": ["EV_PHENG_BINDING_LEDGER"], "facts_granted": ["PHENG_BOUND_DEAD"], "flags_set": ["PHENG_ACCOUNTED", "FINAL_STORM_UNLOCKED"], "requires": {"scenes": ["SCN-A310"], "facts": ["KLA_ALIVE", "FATHER_MURDER"]},
	},

	{
		"id": "SCN-A401", "title_th": "บานหลัก / บานเบี่ยง", "act": "ACT_IV", "district": "final", "location_id": "floodgate_control", "location_hint_th": "ห้องควบคุมประตูน้ำระหว่างพายุระดับสาม", "order_group": "act4", "order_index": 80, "shared_party": true,
		"actor_presence": ["sek"],
		"lines": [
			{"speaker": "ek", "text_th": "จะหยุดน้ำต้องให้บานหลักเปิดรับทางออกก่อน แล้วค่อยกันทางเบี่ยง"},
			{"speaker": "aom", "text_th": "เสียงข้างล่างมันร้องชื่อแม่กูอีกแล้ว... กูจะไม่หลงไปตามมัน"},
			{"speaker": "ton", "text_th": "เรามีหลักฐานแล้ว! กูไม่ปล่อยให้คนตายเพิ่มเพื่อจับมัน!"},
		],
		"objective_th": "ประสานทีมเปิดทางระบายหลักและกันเส้นทางเบี่ยงโดยไม่ใช้คำสั่งสุ่ม", "evidence_granted": ["EV_DIVERSION_STATE_FINAL"], "facts_granted": ["FLOOD_REDIVERSION_STOPPED"], "flags_set": ["WATER_DIVERSION_STOPPED", "FLOOD_PHASE_3"], "requires": {"scenes": ["SCN-A311"], "facts": ["SEK_MANIPULATED", "PHENG_BOUND_DEAD", "KLA_ALIVE", "FATHER_MURDER"]},
	},
	{
		"id": "SCN-A402", "title_th": "ผู้เฝ้าบานเบี่ยง", "act": "ACT_IV", "district": "final", "location_id": "diversion_gate", "location_hint_th": "รางน้ำและโซ่บานเบี่ยง", "order_group": "act4", "order_index": 81, "shared_party": true,
		"actor_presence": ["nop", "ghost"],
		"lines": [
			{"speaker": "ek", "text_th": "มันจะลากโซ่ข้ามห้อง! หลบหลังเสา!"},
			{"speaker": "aom", "text_th": "นั่นของแม่กู... ไม่ใช่ของมัน!"},
			{"speaker": "ton", "text_th": "ถ้าเราตีมันจนหาย แต่ไม่เอาของคนตายคืน มันก็กลับมาอีก!"},
		],
		"objective_th": "ผ่านบอสสามระยะโดยเชื่อมกลไกน้ำ หลักฐาน และการคืนชื่อผู้ตาย", "evidence_granted": [], "facts_granted": [], "flags_set": ["DIVERSION_BOSS_RESOLVED"], "requires": {"scenes": ["SCN-A401"], "facts": ["FLOOD_REDIVERSION_STOPPED"]},
	},
	{
		"id": "SCN-A403", "title_th": "วิทยุที่ไม่มีใครพูดแล้ว", "act": "ACT_IV", "district": "final", "location_id": "old_water_shrine_path", "location_hint_th": "ทางเดินไปศาลน้ำเก่า", "order_group": "act4", "order_index": 82, "shared_party": true,
		"actor_presence": ["kla", "ghost"],
		"lines": [
			{"speaker": "kla", "channel": "radio_live", "text_th": "พี่ อย่าลงไป ผมอยู่ข้างบน!"},
			{"speaker": "ton", "text_th": "กูไม่ได้ทิ้งน้อง... แต่กูก็ไม่ต้องเชื่อทุกเสียงที่เรียกชื่อน้องอีกแล้ว"},
			{"speaker": "ghost", "channel": "bound_voice", "text_th": "ชื่อฉัน..."},
		],
		"objective_th": "ใช้การยืนยันสดของกล้าแยกเสียงจริงออกจากเสียงผูกของครั้งสุดท้าย", "evidence_granted": [], "facts_granted": [], "flags_set": ["FINAL_FALSE_VOICE_REJECTED"], "requires": {"scenes": ["SCN-A402"], "facts": ["KLA_ALIVE", "R_EDITED_KLA_TAPE"]},
	},
	{
		"id": "SCN-A404", "title_th": "พยานสุดท้าย", "act": "ACT_IV", "district": "final", "location_id": "escape_boat_landing", "location_hint_th": "ท่าน้ำที่เสี่ยเดชพยายามขนเอกสารหนี", "order_group": "act4", "order_index": 83, "shared_party": true,
		"actor_presence": ["det", "chuap", "fon", "kla"],
		"lines": [
			{"speaker": "det", "text_th": "พวกเอ็งเอาหลักฐานมาจากไหนก็ไม่รู้! เครื่องเก่ามันรวน!"},
			{"speaker": "chuap", "text_th": "ข้าเป็นคนเซ็นเปลี่ยนทางน้ำ... แต่คนท้ายคุ้งยังอยู่ ข้าไม่รู้จริง ๆ"},
			{"speaker": "fon", "channel": "radio_live", "text_th": "ไม่ใช่แค่เทป มีรายงานจริง ชื่อผู้สั่งงาน แล้วก็พยานที่ยังมีชีวิต"},
		],
		"objective_th": "เปิดโปงเสี่ยเดชและผู้ใหญ่จวบโดยไม่เปิดชื่อพยานที่ไม่ยินยอม", "evidence_granted": ["EV_DET_PROJECT_LEDGER", "EV_CHUAP_ORDER_RECORD"], "facts_granted": ["DET_COVERUP", "CHUAP_DIVERSION"], "flags_set": ["HUMAN_CONSPIRACY_EXPOSED"], "requires": {"scenes": ["SCN-A403"], "facts": ["KLA_ALIVE", "FATHER_MURDER", "P_ALTERNATE_CONTROL"]},
	},
	{
		"id": "SCN-A405", "title_th": "สิ่งที่อยู่กับคลองมาก่อน", "act": "ACT_IV", "district": "final", "location_id": "old_water_shrine", "location_hint_th": "ศาลน้ำเก่าและต้นตะเคียน", "order_group": "act4", "order_index": 84, "shared_party": true,
		"actor_presence": ["chuen", "pheng", "nop", "ancient_guardian"],
		"lines": [
			{"speaker": "chuen", "channel": "radio_live", "text_th": "มันไม่ใช่ผีที่จมน้ำคืนนั้น อย่าเรียกชื่อคนอื่นไปยัดใส่มัน"},
			{"speaker": "pheng", "text_th": "ข้าเอาคนตายไปผูกขวางทางมัน... ตอนนี้ไม่มีอะไรขวางแล้ว"},
			{"speaker": "aom", "text_th": "งั้นเราคืนของให้เจ้าของ แล้วให้คนที่รอดเป็นคนเล่าความจริง"},
		],
		"objective_th": "หยุดภัยเก่าโดยคืนของและชื่อให้เจ้าของ ไม่ใช่ฆ่าวิญญาณเป็นค่าความเสียหาย", "evidence_granted": [], "facts_granted": [], "flags_set": ["FINAL_THREAT_RESOLVED"], "requires": {"scenes": ["SCN-A404"], "facts": ["DET_COVERUP", "CHUAP_DIVERSION"]},
	},
	{
		"id": "SCN-A406", "title_th": "คืนที่ไม่มีเสียงตอบแทน", "act": "ACT_IV", "district": "final", "location_id": "pre_ending_checkpoint", "location_hint_th": "ท่าน้ำหลังภัยสงบและก่อนเลือกตอนจบ", "order_group": "act4", "order_index": 85, "shared_party": true,
		"actor_presence": ["fon", "kla"],
		"lines": [
			{"speaker": "fon", "channel": "radio_live", "text_th": "ต้น ทางหอพร้อมส่งประกาศ คนท้ายคุ้งยังรออยู่ว่าจะให้ทำอะไร"},
			{"speaker": "kla", "text_th": "พี่... อย่ากดอะไรก่อนคิด คราวก่อนมีคนกดทีเดียว คนตายไปตั้งเท่าไหร่"},
			{"speaker": "ton", "text_th": "เราเลือกได้ว่าจะทำยังไงต่อ... แต่คืนนี้เราไม่โกหกกันอีก"},
		],
		"objective_th": "บันทึกก่อนเลือกตอนจบ ตรวจหลักฐานและกลับไปเก็บการดูแลที่ขาดได้ในรันเดียวกัน", "evidence_granted": [], "facts_granted": [], "flags_set": ["ENDING_CHECKPOINT_READY"], "requires": {"scenes": ["SCN-A405"], "facts": MANDATORY_FACTS},
	},
]

# One valid compressed order. District metadata separately marks the four core
# arcs as unordered; this sample order is used only for validation.
const COMPRESSED_SCENE_ORDER := [
	"SCN-P00", "SCN-P01", "SCN-P02", "SCN-P03", "SCN-P04", "SCN-P05", "SCN-P06",
	"SCN-M01", "SCN-M02", "SCN-M04", "SCN-M05", "SCN-M06",
	"SCN-S01", "SCN-S02", "SCN-S05", "SCN-S06",
	"SCN-MID01", "SCN-MID02", "SCN-MID03",
	"SCN-PM01", "SCN-PM02", "SCN-PM03", "SCN-PM04", "SCN-PM06",
	"SCN-R01", "SCN-R02", "SCN-R03", "SCN-R04", "SCN-R05", "SCN-R06",
	"SCN-FB01", "SCN-FB02",
	"SCN-A301", "SCN-A302", "SCN-A303", "SCN-A304", "SCN-CAMP04", "SCN-A305", "SCN-A306", "SCN-A307", "SCN-A308", "SCN-A309", "SCN-A310", "SCN-A311",
	"SCN-A401", "SCN-A402", "SCN-A403", "SCN-A404", "SCN-A405", "SCN-A406",
]

const STORY_GATES := {
	"GATE_PARTY_RALLY": {
		"id": "GATE_PARTY_RALLY", "after_scene": "SCN-P06", "checkpoint_id": "CP_PROLOGUE_PARTY",
		"requires_party_characters": PARTY_CHARACTERS, "requires_connected_humans_ready": true, "bots_fill_vacant_seats": true, "bots_count_as_human_confirmation": false,
		"objective_th": "รวมทีมสี่ตัวละครและให้ผู้เล่นจริงทุกคนยืนยันก่อนเหตุการณ์สำคัญ",
	},
	"GATE_MIDPOINT": {
		"id": "GATE_MIDPOINT", "scene_id": "SCN-MID01", "checkpoint_id": "CP_MIDPOINT",
		"required_completed_districts": 2, "districts_unordered": true, "requires_party_characters": PARTY_CHARACTERS,
		"objective_th": "หลังเสร็จย่านใดก็ได้สองย่าน ให้ผลของเครื่องผูกและน้ำระดับแรกเกิดขึ้น",
	},
	"GATE_VAULT_ENTRY": {
		"id": "GATE_VAULT_ENTRY", "scene_id": "SCN-A305", "checkpoint_id": "CP_VAULT_ENTRY",
		"required_scenes": ["SCN-A304", "SCN-CAMP04"], "required_flags": ["VAULT_ROUTE_KNOWN", "FULL_TEAM_COMMITMENT"], "required_facts": ["M_EVAC_NOT_COMPLETE", "S_HOUSES_EXIST", "P_ALTERNATE_CONTROL", "FATHER_ORDER_OPEN", "R_EDITED_KLA_TAPE", "FON_PROTECT_WITNESS", "RIT_PARTIAL_TESTIMONY"],
		"requires_party_characters": PARTY_CHARACTERS, "requires_connected_humans_ready": true, "bots_count_as_human_confirmation": false,
		"objective_th": "เข้าห้องบริการใต้ประตูน้ำได้ก็ต่อเมื่อทีมครบและรู้เส้นทางจริง",
	},
	"GATE_FINAL_CRISIS": {
		"id": "GATE_FINAL_CRISIS", "scene_id": "SCN-A401", "checkpoint_id": "CP_FINAL_CRISIS",
		"required_facts": ["SEK_MANIPULATED", "PHENG_BOUND_DEAD", "NOP_MISTAKE", "KLA_ALIVE", "FATHER_MURDER"],
		"requires_party_characters": PARTY_CHARACTERS,
		"objective_th": "เริ่มวิกฤตบานหลักหลังรู้การหลอกของเสก ความจริงเรื่องกล้า และพิธีผูกคนตาย",
	},
	"GATE_ENDING_CHOICE": {
		"id": "GATE_ENDING_CHOICE", "scene_id": "SCN-A406", "checkpoint_id": "CP_PRE_ENDING_CHOICE",
		"required_fact_group": "all_mandatory", "requires_party_characters": PARTY_CHARACTERS, "requires_connected_humans_ready": true, "shared_vote": true, "host_tiebreak_after_repoll": true,
		"objective_th": "บันทึกและรวมทีมก่อนเลือก E1-E5 โดยสามารถย้อนกลับไปเก็บการดูแลในรันเดียวกัน",
	},
}

const CHECKPOINT_REQUIREMENTS := {
	"CP_PROLOGUE_PARTY": {
		"id": "CP_PROLOGUE_PARTY", "after_scenes": ["SCN-P06"], "before_gate": "GATE_PARTY_RALLY", "host_authoritative": true, "atomic_snapshot": true, "allow_return_to_world": true,
		"snapshot_keys": ["completed_scenes", "evidence", "facts", "flags", "care_marks", "party", "inventory", "world.flood_phase"],
		"objective_th": "บันทึกหลังรวมทีมครั้งแรกก่อนเข้าย่านหลัก",
	},
	"CP_MIDPOINT": {
		"id": "CP_MIDPOINT", "after_scenes": ["SCN-MID01"], "before_gate": "GATE_MIDPOINT", "host_authoritative": true, "atomic_snapshot": true, "allow_return_to_world": true,
		"snapshot_keys": ["completed_scenes", "evidence", "facts", "flags", "care_marks", "party", "inventory", "world.flood_phase"],
		"objective_th": "บันทึกเมื่อเข้าสู่ผลกระทบหลังย่านที่สอง",
	},
	"CP_VAULT_ENTRY": {
		"id": "CP_VAULT_ENTRY", "after_scenes": ["SCN-CAMP04"], "before_gate": "GATE_VAULT_ENTRY", "host_authoritative": true, "atomic_snapshot": true, "allow_return_to_world": true,
		"snapshot_keys": ["completed_scenes", "evidence", "facts", "flags", "care_marks", "party", "inventory", "world.flood_phase", "vehicles"],
		"objective_th": "บันทึกก่อนลงห้องลับพร้อมทีมครบ",
	},
	"CP_FINAL_CRISIS": {
		"id": "CP_FINAL_CRISIS", "after_scenes": ["SCN-A311"], "before_gate": "GATE_FINAL_CRISIS", "host_authoritative": true, "atomic_snapshot": true, "allow_return_to_world": true,
		"snapshot_keys": ["completed_scenes", "evidence", "facts", "flags", "care_marks", "party", "inventory", "world.flood_phase", "released_spirits"],
		"objective_th": "บันทึกก่อนเปิดวิกฤตบานหลักและบอสบานเบี่ยง",
	},
	"CP_PRE_ENDING_CHOICE": {
		"id": "CP_PRE_ENDING_CHOICE", "after_scenes": ["SCN-A406"], "before_gate": "GATE_ENDING_CHOICE", "host_authoritative": true, "atomic_snapshot": true, "allow_return_to_world": true, "restore_after_credits": true,
		"required_fact_group": "all_mandatory",
		"snapshot_keys": ["completed_scenes", "evidence", "facts", "flags", "care_marks", "party", "inventory", "world.flood_phase", "released_spirits", "relationship_flags"],
		"objective_th": "บันทึกก่อนตัวเลือกตอนจบที่ย้อนกลับไปเก็บการดูแลภายในรันเดียวกันได้",
	},
}

const ENDING_DEFINITIONS := {
	"E1": {
		"id": "E1", "scene_id": "END-E1", "title_th": "เสียงที่ทุกบ้านได้ยิน", "short_name": "PUBLIC_BROADCAST",
		"requires_all_mandatory_facts": true, "required_flags": ["ENDING_CHECKPOINT_READY", "WITNESS_CONSENT_RESPECTED"], "required_evidence": ["EV_FON_MASTER_TAPE", "EV_KLA_VERIFIED_TESTIMONY"], "min_care_marks": 0, "always_available_after_base": true,
		"choice_text_th": "ประกาศความจริงผ่านหอกระจายข่าว โดยปกป้องชื่อพยานที่ยังไม่ยินยอม",
		"resolution_requirements": ["ใช้หอกระจายข่าวชุมชน", "ไม่เปิดชื่อพยานที่ยังไม่ยินยอม", "เปิดพื้นที่ให้ชาวบ้านเล่าด้วยตัวเอง"],
		"epilogue": {"card_th": "เสียงไปถึงแล้ว แต่คำตอบยังต้องตามมา", "summary_th": "หมู่บ้านได้ยินความจริงอย่างรวดเร็ว ความรับผิดชอบเริ่มต่อหน้าสาธารณะ แต่การเอาผิดและการปลดผูกวิญญาณยังไม่จบในคืนเดียว", "tags": ["EPI-TON", "EPI-AOM", "EPI-FON", "EPI-MARKET", "EPI-GHOST-BOUND"]},
	},
	"E2": {
		"id": "E2", "scene_id": "END-E2", "title_th": "หลักฐานที่ไม่หายไปอีก", "short_name": "PRESERVE_OUTSIDE_INQUIRY",
		"requires_all_mandatory_facts": true, "required_flags": ["ENDING_CHECKPOINT_READY"], "required_evidence": ["EV_SOMPHON_ENTRY_LOG", "EV_PHANOM_PAYMENT_RECORD", "EV_DET_PROJECT_LEDGER"], "min_care_marks": 0, "always_available_after_base": true,
		"choice_text_th": "ทำสำเนาหลักฐานหลายชุดและส่งให้ผู้ตรวจสอบนอกเครือข่ายอำนาจท้องถิ่น",
		"resolution_requirements": ["คัดสำเนาหลักฐานอย่างน้อยสองชุด", "ลงวันเวลาและผู้รับแต่ละม้วน", "แจกเก็บกับคนหลายจุดเพื่อไม่ให้ถูกลบทิ้ง"],
		"epilogue": {"card_th": "บางเรื่องต้องใช้เวลาพิสูจน์ แต่ไม่ควรปล่อยให้ถูกลบทิ้ง", "summary_th": "หลักฐานปลอดภัยขึ้นและการสอบสวนนอกพื้นที่มีน้ำหนัก แต่หมู่บ้านต้องรอความจริงสาธารณะและเสียงผูกวิญญาณยังไม่เงียบทั้งหมด", "tags": ["EPI-EK", "EPI-KHIM", "EPI-FON", "EPI-PUMP"]},
	},
	"E3": {
		"id": "E3", "scene_id": "END-E3", "title_th": "คนตายไม่ใช่เครื่องมือ", "short_name": "SPIRIT_FIRST_RELEASE",
		"requires_all_mandatory_facts": true, "required_flags": ["ENDING_CHECKPOINT_READY"], "required_evidence": ["EV_PHENG_BINDING_LEDGER", "EV_NOP_RITUAL_NOTES"], "min_care_marks": 0, "always_available_after_base": true,
		"choice_text_th": "คืนสิ่งของและชื่อให้วิญญาณก่อนประกาศคดี พร้อมเก็บสำเนาหลักฐานไว้",
		"resolution_requirements": ["แยกของผู้ตายออกจากเครื่องพิธี", "คืนของให้เจ้าของหรือครอบครัว", "ไม่ใช้คนตายเป็นเครื่องมือแก้แค้นอีก"],
		"epilogue": {"card_th": "การจากลาไม่ใช่การลืม", "summary_th": "วิญญาณจำนวนมากสงบลงและพ่อครูต้องอยู่รับผิด แต่คนทำผิดบางส่วนมีเวลาหนีและการสอบสวนมนุษย์ล่าช้าลง", "tags": ["EPI-AOM", "EPI-GHOST-RELEASED", "EPI-SCHOOL", "EPI-FAR_BANK"]},
	},
	"E4": {
		"id": "E4", "scene_id": "END-E4", "title_th": "ปิดห้องไว้ก่อนฟ้าสาง", "short_name": "CONTAINMENT_PROTECT_LIVING",
		"requires_all_mandatory_facts": true, "required_flags": ["ENDING_CHECKPOINT_READY", "CIVILIAN_RESCUE_DONE"], "required_evidence": ["EV_DIVERSION_STATE_FINAL"], "min_care_marks": 0, "always_available_after_base": true,
		"choice_text_th": "ปิดห้องพิธีอันตรายและจัดลำดับการอพยพคนเป็นก่อน โดยจดสิ่งที่ยังค้างไว้ให้ครบ",
		"resolution_requirements": ["ปิดผนึกห้องใต้ดินตามกลไกสมมติของเกม", "จดชื่อและของที่ยังอยู่ข้างใน ไม่เขียนว่าว่าง", "เก็บหลักฐานขั้นต่ำออกไปก่อนปิด"],
		"epilogue": {"card_th": "บางประตูปิดเพื่อรักษาชีวิต ไม่ได้ปิดเพื่อกลบความจริง", "summary_th": "คนเป็นรอดมากขึ้นและภัยทันทีถูกกันไว้ แต่วิญญาณบางส่วนยังถูกผูกและการสืบคดีในอนาคตยากขึ้น", "tags": ["EPI-KHIM", "EPI-PUMP", "EPI-GHOST-BOUND", "EPI-FAR_BANK"]},
	},
	"E5": {
		"id": "E5", "scene_id": "END-E5", "title_th": "คืนชื่อให้ทุกคน", "short_name": "TRUE_ENDING",
		"requires_all_mandatory_facts": true, "required_flags": ["ENDING_CHECKPOINT_READY", "WITNESS_CONSENT_RESPECTED", "REAL_KLA_SECURED", "FINAL_THREAT_RESOLVED"], "required_evidence": ["EV_FON_MASTER_TAPE", "EV_KLA_VERIFIED_TESTIMONY", "EV_FATHER_FIELD_TAPE", "EV_PHENG_BINDING_LEDGER"], "min_care_marks": 5, "always_available_after_base": false,
		"choice_text_th": "คืนชื่อและของให้ผู้ตาย พร้อมเก็บหลักฐานมนุษย์และปกป้องพยานจริงในเส้นทางเดียวกัน",
		"resolution_requirements": ["ทำการดูแลที่ย้อนกลับไปทำได้อย่างน้อย 5 จาก 7 อย่าง", "แยกเทปส่วนตัวออกจากประกาศสาธารณะ", "คืนของโดยไม่ลบหลักฐานคดี", "ให้พยานจริงเล่าด้วยความยินยอม"],
		"epilogue": {"card_th": "ชื่อที่เคยถูกลบ มีคนเรียกกลับมาแล้ว", "summary_th": "วิญญาณที่มีชื่อได้รับการคืนสิทธิ์ หลักฐานถูกเก็บ พยานปลอดภัย กล้ากลับบ้าน และความรับผิดชอบเริ่มโดยไม่มีปาฏิหาริย์ให้คนตายฟื้น", "tags": ["EPI-TON", "EPI-KHIM", "EPI-AOM", "EPI-EK", "EPI-FON", "EPI-GHOST-RELEASED"]},
	},
}

const LEGACY_LOADOUT_TO_CHARACTER := {
	"listener": "ton",
	"keeper": "aom",
	"warden": "khim",
	"runner": "ek",
}

const LEGACY_SIDE_SITE_COMPAT := {
	"icehouse": {"redesigned_id": "SQ-icehouse", "title_th": "โรงเก็บข้าว"},
	"looms": {"redesigned_id": "SQ-looms", "title_th": "เรือนทอผ้าป้าสาย"},
	"kiln": {"redesigned_id": "SQ-kiln", "title_th": "ลานเผาโอ่ง"},
	"weighhouse": {"redesigned_id": "SQ-weighhouse", "title_th": "โรงชั่งข้าว"},
	"shadow": {"redesigned_id": "SQ-shadow", "title_th": "ศาลาคณะลิเก"},
	"rainlab": {"redesigned_id": "SQ-rainlab", "title_th": "กระท่อมวัดฝนของครูแย้ม"},
	"observatory": {"redesigned_id": "SQ-observatory", "title_th": "ห้องเก็บอุปกรณ์วิทยาศาสตร์"},
	"botany": {"redesigned_id": "SQ-botany", "title_th": "สวนกล้วยหลังโรงเรียน"},
	"typeset": {"redesigned_id": "SQ-typeset", "title_th": "ห้องโรเนียวใบประกาศ"},
	"masks": {"redesigned_id": "SQ-masks", "title_th": "ห้องเก็บหัวโขนงานวัด"},
	"sluice": {"redesigned_id": "SQ-sluice", "title_th": "ประตูระบายน้ำเก่า"},
	"pots": {"redesigned_id": "SQ-pots", "title_th": "ลานสานลอบ"},
	"paddy": {"redesigned_id": "SQ-paddy", "title_th": "ยุ้งพันธุ์ข้าว"},
	"mill": {"redesigned_id": "SQ-mill", "title_th": "โรงสีสมหวัง"},
	"boatyard": {"redesigned_id": "SQ-boatyard", "title_th": "อู่เรือลุงขวัญ"},
	"kites": {"redesigned_id": "SQ-kites", "title_th": "ลานว่าวหลังวัด"},
	"battery": {"redesigned_id": "SQ-battery", "title_th": "ห้องเก็บแบตเตอรี่หอ"},
	"gong": {"redesigned_id": "SQ-gong", "title_th": "ศาลาระฆังวัดเก่า"},
	"relay": {"redesigned_id": "SQ-relay", "title_th": "โรงเก็บสายช่างหอ"},
	"antenna": {"redesigned_id": "SQ-antenna", "title_th": "เสารับวิทยุหลังหอ"},
}

static func schema_version() -> int:
	return SCHEMA_VERSION

static func canon_summary() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"locale_master": LOCALE_MASTER,
		"village_th": VILLAGE_TH,
		"present_year_be": PRESENT_YEAR_BE,
		"tragedy_year_be": TRAGEDY_YEAR_BE,
		"party": PARTY_CHARACTERS.duplicate(),
		"core_districts": CORE_DISTRICTS.duplicate(),
		"compressed_complete": true,
		"integration_claim": "data_module_only",
	}

static func party_characters() -> Array:
	return PARTY_CHARACTERS.duplicate()

static func mandatory_facts() -> Array:
	return MANDATORY_FACTS.duplicate()

static func care_mark_ids() -> Array:
	return CARE_MARKS.duplicate()

static func fact_definitions() -> Dictionary:
	return FACT_DEFINITIONS.duplicate(true)

static func fact_definition(fact_id: String) -> Dictionary:
	return FACT_DEFINITIONS.get(fact_id, {}).duplicate(true)

static func evidence_definitions() -> Dictionary:
	return EVIDENCE_DEFINITIONS.duplicate(true)

static func evidence_definition(evidence_id: String) -> Dictionary:
	return EVIDENCE_DEFINITIONS.get(evidence_id, {}).duplicate(true)

static func district_metadata() -> Dictionary:
	return DISTRICT_METADATA.duplicate(true)

static func legacy_side_site_compatibility() -> Dictionary:
	return LEGACY_SIDE_SITE_COMPAT.duplicate(true)

static func _unique_strings(value: Variant) -> Array:
	var out: Array = []
	if not (value is Array):
		return out
	for item: Variant in value:
		if typeof(item) in [TYPE_STRING, TYPE_STRING_NAME]:
			var text := String(item)
			if not text.is_empty() and not out.has(text):
				out.append(text)
	return out

static func _string_set_union(a: Array, b: Array) -> Array:
	var out: Array = []
	for item: Variant in a:
		var text := String(item)
		if not text.is_empty() and not out.has(text):
			out.append(text)
	for item: Variant in b:
		var text := String(item)
		if not text.is_empty() and not out.has(text):
			out.append(text)
	return out

static func _normalize_requirements(raw: Variant) -> Dictionary:
	var source: Dictionary = raw if raw is Dictionary else {}
	return {
		"scenes": _unique_strings(source.get("scenes", [])),
		"evidence": _unique_strings(source.get("evidence", [])),
		"facts": _unique_strings(source.get("facts", [])),
		"flags": _unique_strings(source.get("flags", [])),
		"districts": _unique_strings(source.get("districts", [])),
		"core_districts_complete": int(source.get("core_districts_complete", 0)),
		"all_core_districts": bool(source.get("all_core_districts", false)),
		"hero": String(source.get("hero", "")),
		"side_quests_required": _unique_strings(source.get("side_quests_required", [])),
	}

static func _normalize_scene(raw: Dictionary) -> Dictionary:
	var scene: Dictionary = raw.duplicate(true)
	for key: String in ["title_th", "act", "district", "location_id", "location_hint_th", "order_group", "objective_th"]:
		if not scene.has(key):
			scene[key] = ""
	if not scene.has("order_index"):
		scene["order_index"] = -1
	if not scene.has("unordered_group"):
		scene["unordered_group"] = ""
	if not scene.has("shared_party"):
		scene["shared_party"] = false
	for key: String in ["actor_presence", "lines", "evidence_granted", "facts_granted", "flags_set", "care_opportunities", "compressed_from"]:
		if not scene.has(key) or not (scene[key] is Array):
			scene[key] = []
	var actors: Array = []
	if bool(scene.get("shared_party", false)):
		actors = PARTY_CHARACTERS.duplicate()
	for actor: Variant in scene.get("actor_presence", []):
		var actor_id := String(actor)
		if not actor_id.is_empty() and not actors.has(actor_id):
			actors.append(actor_id)
	scene["actor_presence"] = actors
	scene["requires"] = _normalize_requirements(scene.get("requires", {}))
	scene["required_evidence"] = scene["requires"]["evidence"].duplicate()
	scene["evidence_granted"] = _unique_strings(scene.get("evidence_granted", []))
	scene["facts_granted"] = _unique_strings(scene.get("facts_granted", []))
	scene["flags_set"] = _unique_strings(scene.get("flags_set", []))
	scene["care_opportunities"] = _unique_strings(scene.get("care_opportunities", []))
	return scene

static func scene_records() -> Dictionary:
	var out := {}
	for raw: Dictionary in SCENE_DEFINITIONS:
		var scene := _normalize_scene(raw)
		out[String(scene.get("id", ""))] = scene
	return out

static func scene_record(scene_id: String) -> Dictionary:
	return scene_records().get(scene_id, {}).duplicate(true)

static func scene_ids() -> Array:
	var ids: Array = []
	for raw: Dictionary in SCENE_DEFINITIONS:
		ids.append(String(raw.get("id", "")))
	return ids

static func compressed_scene_order() -> Array:
	return COMPRESSED_SCENE_ORDER.duplicate()

static func scenes_in_compressed_order() -> Array:
	var records := scene_records()
	var out: Array = []
	for scene_id: String in COMPRESSED_SCENE_ORDER:
		if records.has(scene_id):
			out.append(records[scene_id].duplicate(true))
	return out

static func story_gates() -> Dictionary:
	return STORY_GATES.duplicate(true)

static func checkpoint_requirements() -> Dictionary:
	return CHECKPOINT_REQUIREMENTS.duplicate(true)

static func ending_definitions() -> Dictionary:
	return ENDING_DEFINITIONS.duplicate(true)

static func ending_definition(ending_id: String) -> Dictionary:
	return ENDING_DEFINITIONS.get(ending_id, {}).duplicate(true)

static func new_campaign_state() -> Dictionary:
	return {
		"schema_version": SCHEMA_VERSION,
		"hero": "ton",
		"completed_scenes": [],
		"evidence": [],
		"facts": [],
		"flags": [],
		"care_marks": [],
		"districts_completed": [],
		"finished_side_quests": [],
		"ending_choice": "",
		"legacy": {"loadout": "", "side_sites": {}, "evidence_aliases": []},
		"migration_report": {},
	}

static func restore_campaign_state(raw: Variant) -> Dictionary:
	var state := new_campaign_state()
	if not (raw is Dictionary):
		return state
	for key: String in ["completed_scenes", "evidence", "facts", "flags", "care_marks", "districts_completed", "finished_side_quests"]:
		state[key] = _unique_strings(raw.get(key, []))
	var hero := String(raw.get("hero", "ton"))
	state["hero"] = hero if PARTY_CHARACTERS.has(hero) else "ton"
	if raw.get("legacy", {}) is Dictionary:
		state["legacy"] = raw.get("legacy", {}).duplicate(true)
	if raw.get("migration_report", {}) is Dictionary:
		state["migration_report"] = raw.get("migration_report", {}).duplicate(true)
	var ending := String(raw.get("ending_choice", ""))
	state["ending_choice"] = ending if ENDING_DEFINITIONS.has(ending) else ""
	return state

static func _core_district_completion_count(state: Dictionary) -> int:
	var count := 0
	for district: String in CORE_DISTRICTS:
		if state.get("districts_completed", []).has(district):
			count += 1
	return count

static func missing_scene_requirements(raw_state: Variant, scene_id: String) -> Dictionary:
	var scene := scene_record(scene_id)
	var missing := {"scenes": [], "evidence": [], "facts": [], "flags": [], "districts": [], "core_districts_complete": 0, "hero": "", "side_quests_required": [], "unknown_scene": false}
	if scene.is_empty():
		missing["unknown_scene"] = true
		return missing
	var state := restore_campaign_state(raw_state)
	var reqs: Dictionary = scene.get("requires", {})
	for required_scene: String in reqs.get("scenes", []):
		if not state["completed_scenes"].has(required_scene):
			missing["scenes"].append(required_scene)
	for evidence_id: String in reqs.get("evidence", []):
		if not state["evidence"].has(evidence_id):
			missing["evidence"].append(evidence_id)
	for fact_id: String in reqs.get("facts", []):
		if not state["facts"].has(fact_id):
			missing["facts"].append(fact_id)
	for flag: String in reqs.get("flags", []):
		if not state["flags"].has(flag):
			missing["flags"].append(flag)
	for district: String in reqs.get("districts", []):
		if not state["districts_completed"].has(district):
			missing["districts"].append(district)
	var completed := _core_district_completion_count(state)
	var needed := int(reqs.get("core_districts_complete", 0))
	if completed < needed:
		missing["core_districts_complete"] = needed - completed
	if bool(reqs.get("all_core_districts", false)):
		for district: String in CORE_DISTRICTS:
			if not state["districts_completed"].has(district) and not missing["districts"].has(district):
				missing["districts"].append(district)
	var required_hero := String(reqs.get("hero", ""))
	if not required_hero.is_empty() and String(state.get("hero", "")) != required_hero:
		missing["hero"] = required_hero
	for side_id: String in reqs.get("side_quests_required", []):
		if not state["finished_side_quests"].has(side_id):
			missing["side_quests_required"].append(side_id)
	return missing

static func _missing_is_empty(missing: Dictionary) -> bool:
	if bool(missing.get("unknown_scene", false)):
		return false
	for key: String in ["scenes", "evidence", "facts", "flags", "districts", "side_quests_required"]:
		if not missing.get(key, []).is_empty():
			return false
	if int(missing.get("core_districts_complete", 0)) > 0:
		return false
	return String(missing.get("hero", "")).is_empty()

static func can_play_scene(state: Variant, scene_id: String) -> bool:
	return _missing_is_empty(missing_scene_requirements(state, scene_id))

static func _district_for_completion_scene(scene_id: String) -> String:
	for district: String in DISTRICT_METADATA:
		if String(DISTRICT_METADATA[district].get("completion_scene", "")) == scene_id:
			return district
	return ""

static func apply_scene_completion(raw_state: Variant, scene_id: String) -> Dictionary:
	var state := restore_campaign_state(raw_state)
	var scene := scene_record(scene_id)
	var result := {"accepted": false, "state": state, "missing": {}, "scene": scene, "granted_evidence": [], "granted_facts": [], "granted_flags": []}
	if scene.is_empty():
		result["missing"] = {"unknown_scene": true}
		return result
	var missing := missing_scene_requirements(state, scene_id)
	result["missing"] = missing
	if not _missing_is_empty(missing):
		return result
	if not state["completed_scenes"].has(scene_id):
		state["completed_scenes"].append(scene_id)
	for evidence_id: String in scene.get("evidence_granted", []):
		if EVIDENCE_DEFINITIONS.has(evidence_id) and not state["evidence"].has(evidence_id):
			state["evidence"].append(evidence_id)
			result["granted_evidence"].append(evidence_id)
	var facts_from_evidence: Array = []
	for evidence_id: String in scene.get("evidence_granted", []):
		var fact_id := String(EVIDENCE_DEFINITIONS.get(evidence_id, {}).get("fact_id", ""))
		if not fact_id.is_empty() and not facts_from_evidence.has(fact_id):
			facts_from_evidence.append(fact_id)
	for fact_id: String in _string_set_union(scene.get("facts_granted", []), facts_from_evidence):
		if MANDATORY_FACTS.has(fact_id) and not state["facts"].has(fact_id):
			state["facts"].append(fact_id)
			result["granted_facts"].append(fact_id)
	for flag: String in scene.get("flags_set", []):
		if not state["flags"].has(flag):
			state["flags"].append(flag)
			result["granted_flags"].append(flag)
	var district := _district_for_completion_scene(scene_id)
	if not district.is_empty() and not state["districts_completed"].has(district):
		state["districts_completed"].append(district)
	result["state"] = state
	result["accepted"] = true
	return result

static func grant_care_mark(raw_state: Variant, care_mark: String) -> Dictionary:
	var state := restore_campaign_state(raw_state)
	if CARE_MARKS.has(care_mark) and not state["care_marks"].has(care_mark):
		state["care_marks"].append(care_mark)
	return state

static func choose_ending(raw_state: Variant, ending_id: String) -> Dictionary:
	var state := restore_campaign_state(raw_state)
	if ENDING_DEFINITIONS.has(ending_id):
		state["ending_choice"] = ending_id
	return state

static func _expanded_required_facts(definition: Dictionary) -> Array:
	var required: Array = []
	if bool(definition.get("requires_all_mandatory_facts", false)):
		required = MANDATORY_FACTS.duplicate()
	return _string_set_union(required, definition.get("required_facts", []))

static func ending_requirement_status(raw_state: Variant, ending_id: String) -> Dictionary:
	var state := restore_campaign_state(raw_state)
	var definition := ending_definition(ending_id)
	var status := {"ending_id": ending_id, "available": false, "missing_facts": [], "missing_evidence": [], "missing_flags": [], "care_marks_needed": 0, "unknown_ending": definition.is_empty()}
	if definition.is_empty():
		return status
	for fact_id: String in _expanded_required_facts(definition):
		if not state["facts"].has(fact_id):
			status["missing_facts"].append(fact_id)
	for evidence_id: String in _unique_strings(definition.get("required_evidence", [])):
		if not state["evidence"].has(evidence_id):
			status["missing_evidence"].append(evidence_id)
	for flag: String in _unique_strings(definition.get("required_flags", [])):
		if not state["flags"].has(flag):
			status["missing_flags"].append(flag)
	var needed: int = maxi(0, int(definition.get("min_care_marks", 0)) - int(state["care_marks"].size()))
	status["care_marks_needed"] = needed
	status["available"] = status["missing_facts"].is_empty() and status["missing_evidence"].is_empty() and status["missing_flags"].is_empty() and needed == 0
	return status

static func available_endings(state: Variant) -> Array:
	var out: Array = []
	for ending_id: String in ENDING_DEFINITIONS:
		if bool(ending_requirement_status(state, ending_id).get("available", false)):
			out.append(ending_id)
	return out

static func migrate_legacy_identity(raw_id: Variant) -> String:
	var legacy := String(raw_id)
	return String(LEGACY_LOADOUT_TO_CHARACTER.get(legacy, "ton"))

static func migrate_legacy_evidence_id(raw_id: Variant) -> String:
	var id := String(raw_id)
	if EVIDENCE_DEFINITIONS.has(id):
		return id
	if id in ["ice_receipt", "market-note-0"]:
		return "EV_MALI_RELIEF_RICE_RECEIPT"
	return ""

static func migrate_legacy_evidence_ids(raw_ids: Variant) -> Array:
	var out: Array = []
	if not (raw_ids is Array):
		return out
	for raw_id: Variant in raw_ids:
		var canonical := migrate_legacy_evidence_id(raw_id)
		if not canonical.is_empty() and not out.has(canonical):
			out.append(canonical)
	return out

static func migrate_legacy_side_site_id(raw_id: Variant) -> String:
	var id := String(raw_id)
	return String(LEGACY_SIDE_SITE_COMPAT.get(id, {}).get("redesigned_id", ""))

static func migrate_legacy_progress(raw_progress: Variant) -> Dictionary:
	var state := new_campaign_state()
	var report := {"loadout": "", "mapped_character": "ton", "evidence_migrated": [], "facts_migrated": [], "side_sites_preserved": [], "old_endings_not_imported": [], "notes": []}
	if raw_progress is Dictionary:
		var legacy_loadout := String(raw_progress.get("class", raw_progress.get("selected_class", "")))
		report["loadout"] = legacy_loadout
		var mapped := migrate_legacy_identity(legacy_loadout)
		state["hero"] = mapped
		report["mapped_character"] = mapped
		state["legacy"]["loadout"] = legacy_loadout
		var aliases: Array = []
		var deduction: Variant = raw_progress.get("market_deduction", {})
		var old_market: Variant = raw_progress.get("market", {})
		var proof_was_filed := false
		if deduction is Dictionary and String(deduction.get("verdict", "")) == "lower_supply":
			proof_was_filed = true
			if deduction.get("seen", []) is Array:
				for seen_id: Variant in deduction.get("seen", []):
					if String(seen_id) == "ice_receipt" and not aliases.has("ice_receipt"):
						aliases.append("ice_receipt")
		if old_market is Dictionary and old_market.get("read", []) is Array and old_market.get("read", []).has("market-note-0"):
			proof_was_filed = true
			if not aliases.has("market-note-0"):
				aliases.append("market-note-0")
		if proof_was_filed:
			state["evidence"].append("EV_MALI_RELIEF_RICE_RECEIPT")
			state["facts"].append("M_EVAC_NOT_COMPLETE")
			report["evidence_migrated"].append("EV_MALI_RELIEF_RICE_RECEIPT")
			report["facts_migrated"].append("M_EVAC_NOT_COMPLETE")
		else:
			report["notes"].append("legacy rice receipt observation alone does not prove the evacuation deduction")
		state["legacy"]["evidence_aliases"] = aliases
		var districts: Variant = raw_progress.get("districts", {})
		if districts is Dictionary:
			for legacy_site: Variant in districts.keys():
				var redesigned := migrate_legacy_side_site_id(legacy_site)
				if not redesigned.is_empty():
					state["legacy"]["side_sites"][String(legacy_site)] = {"redesigned_id": redesigned, "legacy_done": districts[legacy_site]}
					report["side_sites_preserved"].append(String(legacy_site))
		for old_ending: String in ["broadcast", "archive", "witness", "silence", "last_reply"]:
			if raw_progress.get("ending", "") == old_ending or raw_progress.get(old_ending, false):
				report["old_endings_not_imported"].append(old_ending)
	state["migration_report"] = report
	return state

static func validate_schema() -> Array:
	var errors: Array = []
	var seen_ids := {}
	for fact_id: String in MANDATORY_FACTS:
		if not FACT_DEFINITIONS.has(fact_id):
			errors.append("missing fact definition: " + fact_id)
	for evidence_id: String in EVIDENCE_DEFINITIONS:
		var ev: Dictionary = EVIDENCE_DEFINITIONS[evidence_id]
		for key: String in ["id", "fact_id", "kind", "source_scene", "title_th", "summary_th", "player_facing_th", "legacy_ids"]:
			if not ev.has(key):
				errors.append("evidence " + evidence_id + " missing key " + key)
		var fact_id := String(ev.get("fact_id", ""))
		if not fact_id.is_empty() and not FACT_DEFINITIONS.has(fact_id):
			errors.append("evidence " + evidence_id + " has unknown fact " + fact_id)
	for raw: Dictionary in SCENE_DEFINITIONS:
		var scene := _normalize_scene(raw)
		var scene_id := String(scene.get("id", ""))
		if scene_id.is_empty():
			errors.append("scene with empty id")
			continue
		if seen_ids.has(scene_id):
			errors.append("duplicate scene id " + scene_id)
		seen_ids[scene_id] = true
		for key: String in ["title_th", "act", "district", "location_id", "location_hint_th", "order_group", "objective_th"]:
			if String(scene.get(key, "")).is_empty():
				errors.append(scene_id + " missing nonempty " + key)
		if int(scene.get("order_index", -1)) < 0:
			errors.append(scene_id + " missing order_index")
		if scene.get("lines", []).is_empty():
			errors.append(scene_id + " has no playable lines")
		for line: Variant in scene.get("lines", []):
			if not (line is Dictionary):
				errors.append(scene_id + " has non-dictionary line")
				continue
			var speaker := String(line.get("speaker", ""))
			if speaker.is_empty() or not scene.get("actor_presence", []).has(speaker):
				errors.append(scene_id + " speaker not in actor_presence: " + speaker)
			if String(line.get("text_th", "")).is_empty():
				errors.append(scene_id + " has empty Thai line")
		for evidence_id: String in scene.get("evidence_granted", []):
			if not EVIDENCE_DEFINITIONS.has(evidence_id):
				errors.append(scene_id + " grants unknown evidence " + evidence_id)
		for fact_id: String in scene.get("facts_granted", []):
			if not MANDATORY_FACTS.has(fact_id):
				errors.append(scene_id + " grants unknown fact " + fact_id)
		for care: String in scene.get("care_opportunities", []):
			if not CARE_MARKS.has(care):
				errors.append(scene_id + " offers unknown care mark " + care)
	var records := scene_records()
	for evidence_id: String in EVIDENCE_DEFINITIONS:
		var source_scene := String(EVIDENCE_DEFINITIONS[evidence_id].get("source_scene", ""))
		if not records.has(source_scene):
			errors.append("evidence " + evidence_id + " source scene missing: " + source_scene)
		elif not records[source_scene].get("evidence_granted", []).has(evidence_id):
			errors.append("evidence " + evidence_id + " is not granted by source scene " + source_scene)
	var order_set := {}
	for scene_id: String in COMPRESSED_SCENE_ORDER:
		if not records.has(scene_id):
			errors.append("compressed order references missing scene " + scene_id)
		order_set[scene_id] = true
	for scene_id: String in records:
		if not order_set.has(scene_id):
			errors.append("scene missing from compressed order: " + scene_id)
	return errors

static func validate_campaign_graph() -> Array:
	var errors: Array = validate_schema()
	var state := new_campaign_state()
	for scene_id: String in COMPRESSED_SCENE_ORDER:
		var missing := missing_scene_requirements(state, scene_id)
		if not _missing_is_empty(missing):
			errors.append("compressed order prerequisite failure at " + scene_id + ": " + str(missing))
			continue
		state = apply_scene_completion(state, scene_id).get("state", state)
	for fact_id: String in MANDATORY_FACTS:
		if not state["facts"].has(fact_id):
			errors.append("mandatory fact not granted in compressed campaign: " + fact_id)
	for district: String in CORE_DISTRICTS:
		if not state["districts_completed"].has(district):
			errors.append("core district not completed in compressed campaign: " + district)
	return errors
