# MONSOON — 20 SIDE QUESTS: ALL SCENES, DIALOGUE, MECHANICS, OUTCOMES
## TH PRODUCTION SCRIPT — preserve original internal `SITES` IDs; replace names, objectives and content

**หมายเหตุสำคัญ:** งานทั้ง 20 **ไม่บังคับเพื่อรู้ความจริงคดี/หากล้า/จบเกม** แต่ช่วยให้ความเชื่อหมู่บ้าน บุคคล ของใช้ และระบบฟาร์มมีชีวิตจริง. Original site IDs (`icehouse`, `looms`, ..., `antenna`) are *technical migration IDs*, NOT in-world placenames. ภารกิจแต่ละอันต้องมีอย่างน้อย 1 เหตุการณ์เฉพาะ ไม่ใช้เก็บของ 3 ชิ้น/ยืนป้องกัน 15 วินาทีซ้ำกัน. ความสัมพันธ์/การเยียวยาวิญญาณมีผลต่อ ambience และ epilogue ไม่ block ending core.

**ทุกเควสต์:** ผู้เล่นเลือกวิธีการช่วยหรือเก็บหลักฐานโดยไม่ยึดของสำคัญของ NPC ไปเอง. การหาของพื้นฐาน renewable อยู่แยกจาก quest completion. NPC พูดตามน้ำเสียงพื้นที่ภาคกลางปี 2547. ผู้เล่นบางคนอยู่คนละที่: NPC/Bot lines still fire at story rendezvous; use group/radio cue appropriately.

---
# ZONE M: บ้านต้น / ตลาดคลองตาล

## [SQ-icehouse] โรงเก็บข้าว — รหัสเดิม `icehouse`
**Location:** ห้องเย็นหลังร้านป้ามะลิ. **Purpose:** ซ่อมเครื่องเพื่อรักษายา/อาหารชาวบ้าน, เปิดเรื่องคนขนของที่ถูกลืม.
**Start trigger:** first enter icehouse, optional after SCN-M01.

[เสียงน้ำหยดใส่ถาดเหล็ก เครื่องเดินไม่ติด]
ป้ามะลิ: ของในห้องเย็นเสียหมด คนป่วยอีกฝั่งจะเอายาไปแช่ไหน
เอก: ผมดูให้ได้ แต่ต้องหาฟิวส์ที่ยังใช้ได้ก่อน
ต้น: เดี๋ยวก่อน... ทำไมคันโยกข้างประตูเหมือนโรงสูบ
เอก: ของมือสองไง ใครมันจะซื้อใหม่กัน
[ขิมสำรวจลังยา พบชื่อคนที่โรงพยาบาลยืนยันว่า 'อพยพแล้ว']
ขิม: แปลกว่ะ ลังนี้จ่าหน้าถึงบ้านท้ายคุ้ง แต่ของไม่เคยออกจากร้าน
ป้ามะลิ: คืนนั้นคนขับเรือไม่กล้าไป ป้าเลยเก็บไว้... ให้คนที่ยังอยู่ได้กิน
**PLAY:** ซ่อมอย่างปลอดภัย, จัดของเสีย/ยา, หยุดผีเงาเย็นโดยอ่านชื่อบนลัง ไม่ใช่ยิงคอมเพรสเซอร์.
[ไฟในตู้กลับมาติด คนสะท้อนในฝาตู้เย็นหายไป]
เอก: เย็นแล้ว ยาน่าจะเก็บได้อีกพัก
ป้ามะลิ: เอ็งเก่งเรื่องซ่อมก็จริง อย่าลืมซ่อมเรื่องที่เคยทำผิดด้วยล่ะ
เอก: ...ครับป้า
**Resolution:** ได้จุด restock ของการรักษา (ช้า, จำกัดต่อรอบเวลา), trust Mali +1; side ghost name added. No infinite free rare meds.

## [SQ-looms] เรือนทอผ้าป้าสาย — รหัสเดิม `looms`
**Location:** บ้านทอผ้าริมซอย (ชาวบ้านทำผ้าใช้เอง/ขายตลาด). **Mechanic:** ใช้แสง/ลายทอค้นหาว่าผ้าผืนใดเป็นของผู้ตาย; ไม่ใช่เก็บกระสวยสามสี.

[กี่ทอผ้าดังเองหนึ่งครั้ง ทั้งที่ไม่มีใครนั่ง]
ป้าสาย: หยุดก่อนลูก อย่าไปแก้ด้ายผืนนั้น
อ้อม: ทำไมคะป้า
ป้าสาย: มันเป็นผ้าห่มเด็กที่เขาไม่ได้มารับ... ป้าทอค้างไว้ตั้งแต่ปีที่แล้ว
ต้น: แล้วเส้นดำที่พันอยู่ตรงมุมล่ะ
ป้าสาย: อันนั้นไม่ใช่ด้ายของป้า คนอื่นเอามาผูก
**PLAY:** examine weave before/after, remove false ritual thread without ripping actual cloth, choose donate to family or safely return to weaver.
[เมื่อคลายปม เสียงกี่ทอหยุด. กล่องเสื้อเด็กที่เจ้าของทิ้งไว้ปรากฏ]
ขิม: เราพบชื่อเด็กแล้ว ป้าไม่ได้รอแบบไม่มีใครรู้หรอก
ป้าสาย: ป้าไม่ได้รอให้เขากลับ... ป้ารอให้มีคนบอกว่าเขาไปไหน
อ้อม: หนูจะไปถามให้ค่ะ ไม่สัญญาว่าจะได้คำตอบดี ๆ แต่จะถามให้จริง
**Resolution:** สายผ้าสำหรับ crafting พื้นฐานเปิด restock แบบแลกงาน, ghost record, no forced public identity.

## [SQ-kiln] ลานเผาโอ่ง — รหัสเดิม `kiln`
**Location:** เตาเผาดิน/ลานโอ่งหลังตลาด. **Mechanic:** read dried mud strata and rescue trapped worker; heat management, not hold-defense timer.

[โอ่งใหญ่ในลานมีน้ำเค็มเล็กน้อย ทั้งที่นี่เป็นคลองน้ำจืด]
ช่างเฉลิม: อย่าแตะโอ่งใบนั้น มันเสียงดังตอนฝนตกทุกที
เอก: มันร้าว หรือมีอะไรข้างใน
ช่างเฉลิม: กูเปิดแล้วเจอแต่ดิน... แต่ยังได้ยินคนเคาะ
ต้น: ลองอัดเสียงข้างในก่อนก็ได้
[เสียงสามครั้ง สลับกับการเคาะจริงด้านนอก]
อ้อม: เคาะที่เป็นจังหวะตอบกับที่มึงเคาะจริง มีอยู่แค่ครั้งเดียว นอกนั้นเป็นเสียงเก่า
**PLAY:** acoustic triangulation + safe kiln vent; discover sealed note of displaced family.
ช่างเฉลิม: นี่มันจดหมายขอเรือช่วย... ใครเอามาซ่อนไว้ในโอ่งกู
ขิม: คนที่ไม่อยากให้มีใครรู้ว่ามันถูกส่งเมื่อไร
ต้น: กูจะเก็บสำเนาให้ ไม่ทำลายของจริง
**Resolution:** proof optional time-stamp, clay repair crafting, trust craftsperson; no repeatable rare proof.

## [SQ-weighhouse] โรงชั่งข้าว — รหัสเดิม `weighhouse`
**Location:** ลานรับซื้อข้าว. **Mechanic:** solve tampered scale and rescue grain for flood relief, social dilemma.

ลุงแป้น: ข้าวหายไปห้ากระสอบ คนทั้งตลาดโทษลูกจ้างกู
เอก: ตาชั่งนี่สปริงฝืด มันชั่งขาดตั้งแต่เมื่อไร
ลุงแป้น: ตั้งแต่น้ำปีที่แล้ว
อ้อม: แล้วทำไมไม่ซ่อม
ลุงแป้น: ข้าไม่มีเงิน แต่เด็กมันต้องมีข้าวกิน...
**PLAY:** calibrate scale using documented weights, look at receiving ledger, choose expose or quietly negotiate fair restitution.
ต้น: ของไม่ได้หาย ลุงชั่งผิดแล้วจดทับตัวเลข
ลุงแป้น: ...ข้าเกือบไล่เด็กมันออก
ขิม: ไปขอโทษเขาก่อนค่ะลุง แล้วค่อยขอให้ช่วยแบ่งข้าวให้บ้านท้ายคุ้ง
ลุงแป้น: เออ... ข้าจะทำ
**Resolution:** rice ration trading unlocked; trust shifts with fair treatment, supplies renewable in exchange for tasks.

## [SQ-shadow] ศาลาคณะลิเก — รหัสเดิม `shadow`
**Location:** ศาลาเก็บฉากลิเกหลังตลาด (replaces out-of-region generic shadow-puppet theater). **Mechanic:** stage lights reveal silhouette of unseen witness, ghost interference with performance.

[ม่านลิเกพองออกเองทั้งที่ไม่มีลม. เสียงคนขานชื่อผิด]
พี่เพชร (หัวหน้าคณะ): ปีที่แล้วคณะกูมารับงาน แต่ยกเลิกเพราะน้ำ วันนี้ดันมีคนจะให้เล่นให้ผีดู
อ้อม: ใครจ้าง
พี่เพชร: ไม่มีชื่อ จ่ายเงินไว้ใต้ฉาก
ต้น: เหรียญนี่ของบริษัทเสี่ยเดช
ขิม: แล้วใครเอารูปคนตายมาติดหลังม่าน
**PLAY:** adjust light angle, compare portrait cutout with ledger; ghost audience appears only when false names are read. Correct by returning names respectfully.
เสียงผีจากหลังม่าน: ...อย่าเรียกชื่อคนอื่นแทนกู
พี่เพชร: เหี้ย... กูนึกว่ามีเด็กมาแกล้ง
อ้อม: ชื่อคนตายไม่ใช่ของเอามาล้อเล่น
พี่เพชร: เออ กูผิด กูจะเก็บรูปไว้ให้ญาติมารับ
**Resolution:** stage backdrop cloth + optional witness to bribe path; noncombat spirit resolution; ambient market music in later phase.

---
# ZONE S: วัดคลองตาล / โรงเรียน

## [SQ-rainlab] กระท่อมวัดฝนของครูแย้ม — รหัสเดิม `rainlab`
**Mechanic:** reconstruct actual flood water rise from manual rain gauge and annotated dates; not reading three prewritten numbers.

ครูแย้ม: ครูเก็บบันทึกฝนไว้ทุกวัน เด็ก ๆ ชอบมาดูว่าตกกี่มิล
ต้น: มันช่วยเรื่องประตูน้ำได้เหรอครับ
ครูแย้ม: ถ้าฝนไม่ได้มากเกินที่เครื่องรับไหว ทำไมเขาถึงบอกว่าเป็นภัยธรรมชาติล้วน ๆ
เอก: ฝนเยอะจริง แต่ทิศทางน้ำมันเลือกเองไม่ได้
**PLAY:** line up rainfall chart, waterline mark and gate opening hours; find erased entry.
อ้อม: นี่ขีดระดับน้ำของแม่กู มันขึ้นหลังเขาเปลี่ยนทางน้ำ
ครูแย้ม: ครูเคยสอนให้เด็กจดสิ่งที่เห็น... แต่ตอนนั้นครูเองไม่กล้าเขียน
ต้น: ตอนนี้ครูยังเขียนได้ครับ
**Resolution:** weather forecast cues unlocked (no predictive GPS), extra proof of timing.

## [SQ-observatory] ห้องเก็บอุปกรณ์วิทยาศาสตร์ — รหัสเดิม `observatory`
**Replaces:** unrealistic observatory in small village. **Mechanic:** physics equipment flashlight and cheap mirrors, map side-signal.

[กล่องอุปกรณ์วิทยาศาสตร์ชั้น ม.ต้น มีหลอดไฟ แบตเตอรี่ และกระจก]
เด็กนักเรียน: พี่ครับ กล่องนี้มันเปิดเองทุกคืนเลย
เอก: มึงเรียกพี่ก่อน เดี๋ยวพี่ซ่อมให้
ขิม: อย่าเปิดคนเดียวนะ มีสายไฟหลุด
ต้น: โอเค กูอัดเสียงไว้แล้ว คืนนี้มีคนเปิดจริงหรือเสียงกล่อง
**PLAY:** guided mirror reflect to reveal ink on paper; distinguish real shadow from ghost light.
เด็กนักเรียน: นั่นลายมือพี่กล้า! เขาเคยสอนผมทำไฟฉาย
ต้น: ...มันยังมาช่วยเด็ก ๆ แม้ตอนที่มันกำลังหนี
อ้อม: คนดีไม่จำเป็นต้องหายไปเป็นผีถึงจะช่วยใครได้
**Resolution:** craft reflector upgrade, child witness and genuine Kla childhood reference.

## [SQ-botany] สวนกล้วยหลังโรงเรียน — รหัสเดิม `botany`
**Mechanic:** appease/discern folklore about banana grove; avoid treating every banana tree spirit as hostile.

[กาบกล้วยเสียดสีทั้งที่ไม่มีลม. ผ้าสีซีดผูกใต้ต้นหนึ่ง]
แม่ชื่น: กอที่ข้าให้เด็กมันปลูก อยู่ดี ๆ มีคนเอาเส้นดำมาผูก
อ้อม: เขาบอกว่าเป็นผีตานีใช่ไหมยาย
แม่ชื่น: เขาจะเรียกอะไรก็เรียก ข้าแค่ไม่อยากให้ใครตัดต้นทิ้งเพราะกลัว
ต้น: แล้วใครมาผูกเส้นดำ
แม่ชื่น: คนของพ่อครู... แต่คนผูกไม่ใช่อาจารย์เอง
**PLAY:** identify real plant care vs occult binding, protect leaves/soil, remove fake ward if safe.
[ใบตองคลายเสียง กบกลับมาร้อง]
ขิม: เงียบแล้ว
แม่ชื่น: เออ มันเงียบเพราะเอ็งหยุดทำร้ายมัน ไม่ใช่เพราะเอ็งเก่งกว่าผี
**Resolution:** herbs as low-tier renewable, lore ghost protector, trust elder.

## [SQ-typeset] ห้องโรเนียวใบประกาศ — รหัสเดิม `typeset`
**Mechanic:** physically compare mimeograph stencil with posted evacuation notices, literacy mystery.

[เครื่องโรเนียวเก่า ม้วนกระดาษไขห่อในถุงฝุ่น]
ครูแย้ม: ตอนน้ำท่วมเขาให้โรงเรียนพิมพ์ประกาศอพยพ ครูพิมพ์ตามที่มีคนเอามา
ต้น: แต่ในใบนี้ไม่มีบ้านท้ายคุ้งเลย
ครูแย้ม: แบบแรกมีนะ... แบบหลังถูกตัดชื่อออก
เอก: ใครเอาต้นแบบหลังมา
ครูแย้ม: คนขับรถของผู้รับเหมา
**PLAY:** overlay stencil holes and two sheets, track ink roller residue and time; ghost breath sound at removed names.
เสียงกระซิบ: บ้านฉัน... บ้านฉัน...
อ้อม: ครูเก็บไว้ทำไมทั้งที่รู้ว่ามันผิด
ครูแย้ม: เพราะครูกลัว แต่ก็กลัวว่าจะไม่มีวันพิสูจน์ได้มากกว่า
**Resolution:** documentary proof, village poster/notice UI corrected.

## [SQ-masks] ห้องเก็บหัวโขนงานวัด — รหัสเดิม `masks`
**Mechanic:** distinguish props vs spirit disguises; group must recognize one consistent mask mark; spooky without gratuitous violence.

[หัวโขนไม้และหน้ากากกระดาษถูกเก็บในหีบงานวัด เสียงหัวเราะเด็กดังจากหีบที่ปิด]
เอก: กูว่ามีคนแกล้งอีกแล้ว
อ้อม: อย่าเปิดพร่ำเพรื่อ เราไม่รู้ว่าใครเอามาใส่
ผู้ดูแลศาลา: ของชุดนี้ยืมมาจากคณะละคร งานยกเลิกแล้ว แต่มีหัวหนึ่งเพิ่มมา
ต้น: เพิ่มมาจากไหน
ผู้ดูแลศาลา: ไม่รู้... มันไม่มีชื่อคณะสลักไว้เลย
**PLAY:** compare authentic stage masks to occult replica by craftsmanship and recorded voices, return borrowed ones to owner, isolate replica.
เสียงเด็กจากหีบ: เล่นอีกทีสิ
ขิม: ถ้าอยากเล่น เดี๋ยวพี่ช่วยหาคนเล่นจริง ๆ... ไม่ต้องหลอกกันแบบนี้
[เสียงหัวเราะเปลี่ยนเป็นเสียงสะอื้น; hidden child record about ritual victims]
**Resolution:** protective costume/ward cosmetic, optional scene at fair, not combat arena.

---
# ZONE P: ทุ่งนา / โรงสูบน้ำ

## [SQ-sluice] ประตูระบายน้ำเก่า — รหัสเดิม `sluice`
**Mechanic:** controlled mechanical test with physical water consequences, not just open 3 buttons; note: real-world dangerous work is abstracted in gameplay.

ลุงฤทธิ์: ทางระบายรองมันติดมาตั้งแต่ปีที่แล้ว
เอก: มีเครื่องมือไหมลุง กูจะดูตำแหน่งที่ปลอดภัยก่อน
ต้น: พ่อเคยบอกว่าอย่ากดอะไรถ้ายังไม่รู้ว่าน้ำจะไปไหน
ลุงฤทธิ์: พ่อเอ็งพูดถูก... ข้าไม่ยอมฟังเอง
**PLAY:** read downstream map, choose safe gate order with warnings/escape; Bot roles clear; failure returns to safe test state without trapping player.
ขิม: บ้านท้ายคุ้งอยู่ต่ำกว่าเรา อย่าทำเขาโดนอีก
อ้อม: ครั้งนี้ต้องไปดูให้เห็นกับตาว่ามีคนหรือเปล่า
เอก: รับทราบ ค่อย ๆ ทำ ไม่รีบ
**Resolution:** reliable shortcut opens after verified route; renewable pump repair materials via community jobs, not repeat gate puzzle.

## [SQ-pots] ลานสานลอบ — รหัสเดิม `pots`
**Mechanic:** repair fisherman's traps; water spirit warns not to fish at cursed bend, puzzle from fish patterns.

[ลอบไม้ไผ่ถูกทิ้งแห้งริมทาง]
ลุงขวัญ: ลอบกูขาดหมด ผีมันมาลากหรือคนลักก็ไม่รู้
ต้น: มีรอยมีดนะลุง ไม่ใช่ผีอย่างเดียว
อ้อม: แล้วทำไมลอบใบนี้มีเส้นด้ายดำ
ลุงขวัญ: คนนอกเอามาผูก บอกให้ปลาเข้าเยอะขึ้น... ได้แต่ของแปลกเข้ามา
**PLAY:** observe lure locations versus current and broken reeds, repair net safely; optional spectral river light becomes benign when lost locket returned.
ขิม: เอาของที่ไม่ใช่ของเราคืนให้เจ้าของก่อนเถอะ
ลุงขวัญ: เออ ข้าอยากได้ปลา ไม่อยากได้ผี
**Resolution:** renewable fish trade/food (requires time), lure materials, local folklore piece.

## [SQ-paddy] ยุ้งพันธุ์ข้าว — รหัสเดิม `paddy`
**Mechanic:** prevent mould and restore community seed bank; farmer's ethical dilemma, ghost sighting in rice.

[เมล็ดพันธุ์เปียกน้ำ เมล็ดบางกองงอกก่อนเวลา]
ยายประนอม: ปีหน้าถ้าพันธุ์ข้าวเสียหมด พวกข้าจะกินอะไรกัน
เอก: ต้องย้ายกองที่แห้งก่อน ยุ้งนี้ขาดไม้ค้ำ
อ้อม: บ้านแม่กูเคยเอาพันธุ์ข้าวมาเก็บที่นี่
ยายประนอม: มีชื่อแม่เอ็งอยู่ข้างกระสอบนี่ไง... ข้าไม่เคยลบ
**PLAY:** prioritize dry sacks based on moisture, avoid ghost walking through rice that is pointing to buried owner's note.
ต้น: แม่คำแก้วฝากพันธุ์ข้าวไว้ให้ฤดูหน้า... เขายังคิดถึงคนที่อยู่ต่อ
อ้อม: แม่กูไม่ได้มีชีวิตอยู่เพื่อเป็นศพในคดีใคร
ขิม: กูรู้
**Resolution:** food farming loop unlocks over time, survivor relationship, no immediate infinite raw food.

## [SQ-mill] โรงสีสมหวัง — รหัสเดิม `mill`
**Mechanic:** investigate motor noise ghost/human, stop machinery safely, uncover payment ledger.

[มอเตอร์โรงสีสั่นหลังไฟดับ, สายพานหยุดแต่เสียงยังวิ่ง]
เจ้าของโรงสี: เครื่องกูเสียมาสองอาทิตย์ พวกมึงซ่อมให้ได้ไหม
เอก: ซ่อมได้ แต่ผมต้องรู้ก่อนว่าเสียงไหนมาจากเครื่องจริง
ต้น: เครื่องอัดเทปจับเสียงอีกชุดหนึ่ง... มันเป็นเสียงคนไออยู่ในที่แคบ
ขิม: มีใครติดอยู่ใต้โรงสีไหม
**PLAY:** inspect shafts without hazardous walkthrough, locate hiding worker who heard bribe, protect him from pursuers (human stealth not murdering).
คนงาน: ผมไม่ใช่ผี ผมหนีคนของเสี่ยเดชอยู่! ข้างใต้มีใบจ่ายเงิน
อ้อม: หยุดพูดก่อน เอาน้ำให้เขากิน
เอก: กูเคยเซ็นงานกับบริษัทมัน... กูจะเป็นพยานเอง
**Resolution:** optional finance evidence, grain-food restock, human pursuer introduced.

## [SQ-boatyard] อู่เรือลุงขวัญ — รหัสเดิม `boatyard`
**Mechanic:** repair boat hull, launch, ghost/real navigation; practical vehicle tutorial.

ลุงขวัญ: เรือกูรั่วไม่ใช่เพราะผี ใครเอาเรือไปชนไม้คันดินเมื่อคืน
ขิม: ขอโทษลุง เดี๋ยวหนูช่วยอุด
เอก: เอ็งรับผิดแล้วอันนี้... เอ้า กูช่วยด้วย
ต้น: ถ้าเรือลำนี้ใช้ได้ เราจะรับคนฝั่งโน้นได้อีก
[Ghost woman standing across canal vanishes when lantern turned off]
อ้อม: คนตรงนั้นมองเรามาตลอด... แต่เหมือนเขาอยากให้เราไปท่าน้ำเก่า
**PLAY:** inspect hull damage, patch, start engine, dock, verify passenger 4/4, find lost nameplate tied to spirit.
ลุงขวัญ: เอาไปใช้ได้ แต่ดูคนให้ครบก่อนออกนะ อย่าทิ้งใครไว้ฝั่งโน้นอีก
ขิม: ค่ะลุง หนูสัญญา
**Resolution:** boat upgrade + safe dock unlock, renewable engine fuel via trade/work, not infinite free gas.

---
# ZONE R: หอเก่า / บ้านท้ายคุ้ง

## [SQ-kites] ลานว่าวหลังวัด — รหัสเดิม `kites`
**Mechanic:** use traditional kite ribbon as wind tell to triangulate radio repeater, not fetch 3 flags.

[ว่าวกระดาษปักคาอยู่บนต้นมะม่วง, ผูกริบบิ้นชี้ลมผิดกับกระแสจริง]
เด็กชายโอ๊ต: พี่ มันว่าวผม แต่คืนนี้มันหมุนหาลำโพงเอง
ต้น: ไม่มีลมทางนั้นนี่
เอก: ถ้ามีสายอะไรดึงอยู่ มันต้องมีคนมาผูกเพิ่ม
อ้อม: หรือมีบางอย่างอยากให้เรามองไปที่หอ
**PLAY:** compare wind indicator to tension line, discover hidden cable/low-power repeater installed by human.
ต้น: นี่สายทวนวิทยุ... ไม่ใช่ผีที่ทำให้เสียงดังผิดที่อย่างเดียว
เอก: คนเป็นก็ช่วยให้ผีดูเก่งขึ้นได้เหมือนกัน
เด็กชายโอ๊ต: แล้วว่าวผมล่ะพี่
ขิม: เดี๋ยวพี่เอาลงให้ ไม่ให้มันติดอยู่บนนั้นตลอดไป
**Resolution:** location source of guide repeaters, wind cues for boat, restore child kite.

## [SQ-battery] ห้องเก็บแบตเตอรี่หอ — รหัสเดิม `battery`
**Mechanic:** emergency power & who intentionally rerouted transmitter, shared finite resources.

ฝน: แบตหอมันหมดไวผิดปกติ เหมือนมีใครเอาไฟไปเลี้ยงเครื่องอื่น
เอก: ผมดูวงจรให้ แต่ต้องแยกไฟปลอดภัยก่อน
ต้น: ทำไมสายมันทอดไปทางประตูน้ำ
ฝน: ฉันไม่เคยอนุญาตให้ใครต่อออกไป
**PLAY:** reason about loads and timeline with simplified fictional switchboard, no detailed hazardous steps; reveal stolen battery bank feeding guide's transmitter.
เอก: ต้น... คนที่ส่งเสียงมาได้ไม่จำเป็นต้องอยู่ในหอ
ต้น: ถ้าเราตัดเครื่องนี้ เสียงผีมันจะหยุดไหม
อ้อม: ไม่รู้ แต่เสียงคนโกหกอย่างน้อยคงเบาลง
**Resolution:** longer tower uptime, extra radio recording capacity, route proof.

## [SQ-gong] ศาลาระฆังวัดเก่า — รหัสเดิม `gong`
**Replaces:** invented rain gong arena. **Mechanic:** interpret ceremonial bell timing and differences from ghost bells, not hold timer.

[ระฆังดังเบา ๆ สองครั้งในช่วงฝนหยุด แต่เชือกไม่ขยับ]
แม่ชื่น: อย่าไปเคาะตอบทุกเสียง บางเสียงไม่ได้มาหาคนเป็น
ต้น: แล้วจะรู้ได้ยังไงว่าเสียงไหนควรตอบ
แม่ชื่น: ถ้ามีคนจริงอยู่ตรงนั้น เขาจะบอกได้ว่าเขาต้องการอะไร ไม่ใช่สั่งให้เอาของไปให้เขาอย่างเดียว
ขิม: ถ้าเป็นคนเจ็บ เราต้องรีบช่วยนะยาย
แม่ชื่น: ก็ไปดูให้เห็นก่อน จะได้ช่วยถูกคน
**PLAY:** use bell/cassette comparison, find villager trapped in side loft vs phantom repeating tone; save villager first, then listen ghost story.
ชาวบ้าน: ผมนึกว่าจะไม่มีใครมาแล้ว!
อ้อม: มาแล้ว หายใจช้า ๆ เดี๋ยวพาลง
**Resolution:** bell timing knowledge upgrade, safehouse blessing as dialogue not invulnerability.

## [SQ-relay] โรงเก็บสายช่างหอ — รหัสเดิม `relay`
**Mechanic:** trace torn radio route, listen cross-talk, find false call-sign evidence; not fetch 3 cable ends.

[ชั้นสายสื่อสารเก่า สายหนึ่งมีรอยปาดใหม่]
ฝน: กูจำสายเส้นนี้ได้ เมื่อปีที่แล้วมันต่อไปที่โรงสูบ แต่ตอนนี้มันไปอ้อมทางอื่น
เอก: มีคนเพิ่มจุดทวนสัญญาณหลังร้านมะลิด้วย
ต้น: งั้นไอ้เสกก็ไม่ต้องอยู่หอถึงจะรู้ว่าเราจะเดินไปไหน
ขิม: แล้วมันเห็นเราได้ยังไง
เอก: มันมีคนคอยดูตามทางต่างหาก
**PLAY:** follow cable/antenna sight line, confront human lookout without killing; discover SE​K call sign reused after event.
คนเฝ้าสาย: ผมแค่เฝ้าให้ไฟติด ผมไม่รู้ว่าเขาเอาเสียงใครมาส่ง!
อ้อม: งั้นบอกสิว่าใครจ่ายเงินมึง
**Resolution:** guide manipulation proof, repeater safely isolated, optional ammo/material supply.

## [SQ-antenna] เสารับวิทยุหลังหอ — รหัสเดิม `antenna`
**Mechanic:** real vs supernatural transmission test, high place, wind + ghost reveal.

[เสารับเดิมบนเนินตะไคร่ จานสังกะสีหมุนเองในอากาศนิ่ง]
ต้น: ในวิทยุมันบอกว่ากล้าติดอยู่ใต้หอ แต่เสียงมาจากเสานี่
ฝน: กูไม่ได้เปิดเครื่องส่งจากหอมาเป็นชั่วโมง
อ้อม: ถ้ามันเป็นคนส่ง เราต้องตามสาย แต่ถ้าเป็นผี... ดูว่ามีของใครผูกอยู่ตรงนั้น
**PLAY:** use portable radio to compare sources, physically inspect tag and find ritual cloth; wind hazard rather than battle arena.
เสียงกล้า (เทปปลอม): พี่ต้น ช่วยผมด้วย
ขิม: ถ้าเป็นกล้าจริง มันจะไม่พูดเหมือนตอนเทปม้วนแรกเป๊ะ ๆ
เอก: เจอต้นทางแล้ว ม้วนเทปเล็กในกล่องส่งสัญญาณ... คนทำต่างหาก
ต้น: ครั้งนี้กูจะไม่วิ่งตามเสียงอย่างเดียว
**Resolution:** marks guide as unreliable, provides extra independent evidence for betrayal, rare upgrade *blueprint* but materials earned separately.

---
## [SIDE-GLOBAL] Side quest repeat / completion VO (global, triggered as appropriate)

- **Entering unvisited occupied home:** เจ้าของบ้าน: “จะเข้ามาทำอะไรลูก ถ้าหาคนอยู่ก็ตะโกนเรียกก่อนนะ”
- **Entering unvisited abandoned home:** ขิม: “รอยน้ำใหม่กว่าปีที่แล้วนะ ระวังฝาไม้หลุด”
- **When item belongs to living NPC:** อ้อม: “เอ็งจะหยิบก็ถามเขาก่อน เขาเหลือของอยู่ไม่กี่ชิ้นแล้ว”
- **When player returns owner item:** NPC: “ขอบใจ... ข้านึกว่าจะไม่มีใครจำได้แล้วว่าเป็นของข้า”
- **If player knowingly steals:** เจ้าของ: “เฮ้ย! นั่นของบ้านกู เอามาคืน!” / ขิม: “ต้น/ทุกคน อย่าทำให้เรื่องมันแย่ไปกว่านี้”
- **Near ghost without proof:** อ้อม: “อย่าเพิ่งเข้าไปโจมตี ฟังมันก่อนสักนิด”
- **Ghost wrong ritual interaction:** แม่ชื่น: “นั่นไม่ใช่ของให้ลองมือเล่น เอ็งดูให้รู้ก่อนว่ามันเป็นของใคร”
- **Quest completed nonlethally:** ขิม: “อย่างน้อยวันนี้เราก็ช่วยใครได้สักคน”
- **Quest completed by repelling:** เอก: “มันถอยไปแล้ว แต่อย่าเพิ่งคิดว่าจบเรื่อง”
- **Repeatable community work:** NPC: “มีงานอีกพอดี ถ้าว่างช่วยหน่อย เดี๋ยวข้าแบ่งของให้”
- **Not enough renewable materials:** NPC: “ของพิเศษข้าไม่มี แต่ถ่าน ผ้า ยาทั่วไป ลองช่วยข้าทำงาน เดี๋ยวหามาแลกให้ได้”
- **Quest already complete:** NPC: “งานตรงนี้เรียบร้อยแล้วลูก ขอบใจมาก มีอะไรใหม่ค่อยเรียก”

# Mechanical coverage crosscheck

| Original ID | New natural Thai display name | Core differentiator |
|---|---|---|
| icehouse | โรงเก็บข้าว | repair + medicine relief + cold ghost |
| looms | เรือนทอผ้าป้าสาย | woven clue, victim ownership |
| kiln | ลานเผาโอ่ง | acoustic document inside vessel |
| weighhouse | โรงชั่งข้าว | false measurement, restitution |
| shadow | ศาลาคณะลิเก | false victim silhouettes and stage name |
| rainlab | กระท่อมวัดฝนของครูแย้ม | rainfall vs gate timing |
| observatory | ห้องเก็บอุปกรณ์วิทยาศาสตร์ | cheap optics + true Kla note |
| botany | สวนกล้วยหลังโรงเรียน | nonhostile guardian, plant preservation |
| typeset | ห้องโรเนียวใบประกาศ | stencil proof of name removal |
| masks | ห้องเก็บหัวโขนงานวัด | disguise vs haunted prop |
| sluice | ประตูระบายน้ำเก่า | safe hydrology puzzle, shortcut |
| pots | ลานสานลอบ | repair fishing net & illicit thread |
| paddy | ยุ้งพันธุ์ข้าว | disaster aid / recurring food |
| mill | โรงสีสมหวัง | human whistleblower & receipts |
| boatyard | อู่เรือลุงขวัญ | boat repair/vehicle onboarding |
| kites | ลานว่าวหลังวัด | tension line/wind transmitter tracing |
| battery | ห้องเก็บแบตเตอรี่หอ | stolen radio power |
| gong | ศาลาระฆังวัดเก่า | rescue real person vs ghost call |
| relay | โรงเก็บสายช่างหอ | wire route and human lookout |
| antenna | เสารับวิทยุหลังหอ | source triangulation/tape broadcast |

**Total: 20 authored side-quest scenes, each with original stable ID, new in-world Thai name, distinct activity, opening and outcome dialogue, meaningful reward and relation to main canon.**
