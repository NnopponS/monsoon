# MONSOON — มรสุม: เสียงจากอีกฝั่ง
## GAME DESIGN BIBLE / FINAL CREATIVE DIRECTION — TH
**Project:** browser-based 3D Thai folklore / tactical survival-action-investigation RPG, Godot, solo & 2–4 player co-op, offline/solo bots.
**Version:** Narrative redesign 1.0, 9 December 2026. **Writing/design locked for this handoff; implementation not yet completed.**

---
## 1. ประโยคขายเกมและประสบการณ์ผู้เล่น

**Logline:** พ.ศ. 2547 ต้นกลับหมู่บ้านคลองตาลหลังได้รับเทปที่มีเสียงน้องชายซึ่งหายตัวในคืนน้ำท่วมเมื่อปีก่อน เขาต้องร่วมมือกับเพื่อนสามคนที่ต่างเคยปิดบังความผิดของตัวเอง ระหว่างพายุลูกใหม่และแผนรื้อประตูน้ำ คนเป็นกำลังลบหลักฐาน คนตายพยายามทวงชื่อ และเสียงที่บอกทางผ่านวิทยุกำลังหลอกให้ทั้งทีมทำพิธีที่ไม่มีใครเข้าใจครบถ้วน

**ผู้เล่นควรรู้สึก:**
1. นี่คือหมู่บ้านภาคกลางที่มีผู้คนเคยใช้ชีวิตจริง ไม่ใช่ด่านแฟนตาซีที่วางอุปกรณ์สุ่ม ๆ
2. ทุกครั้งที่มีเสียงวิทยุช่วยเรา ต้องเกิดคำถามว่าเขารู้ได้อย่างไร และเขาได้อะไรจากการให้เราทำตาม
3. ผีไม่ใช่ชุดโมเดลซ้ำ: บางตนโจมตีเพราะเจ็บปวด บางตนถูกบังคับ บางตนไม่เคยเป็นมนุษย์ และบางตนปกป้องหลักฐาน
4. การต่อสู้คือการมีชีวิตรอดและเข้าใจกฎของวิญญาณ ไม่ใช่ฟาร์มฆ่าผีเพื่อ XP อย่างเดียว
5. มีเพื่อนร่วมทางครบ 4 คนเสมอ แต่ละครั้งที่มีคนเจ็บหรือสารภาพจะเปลี่ยนความรู้สึกต่อทีม
6. ไม่ต้องเล่นใหม่เพื่อเข้าใจว่าใครสั่ง ใครลงมือ ใครโกหก พ่อถูกใส่ร้ายอย่างไร และกล้าอยู่ไหน; เล่นใหม่ได้เพื่อเส้นทาง/ตอนจบ/บรรยากาศ ไม่ใช่เพื่ออุดรูเรื่อง

**Genre benchmark (not imitation):** Thai village ghost tale + detective mystery + tactical party combat + analogue audio mystery + betrayal reveal reminiscent of the *feeling* of an unreliable radio guide, with all plots, characters and devices independently original.

## 2. สถานที่และเวลา

- **สถานที่สมมติ:** บ้านคลองตาล ตำบลสมมติในลุ่มเจ้าพระยา พื้นที่ต่อเนื่องอยุธยา–อ่างทอง สองฝั่งคลองแยกด้วยแนวคันกั้นน้ำและประตูระบายน้ำ
- **เหตุการณ์อดีต:** กลางเดือนตุลาคม พ.ศ. 2546 / ค.ศ. 2003, พายุฝน น้ำขึ้นฉับพลันและคำสั่งเบี่ยงน้ำ
- **เหตุการณ์ปัจจุบัน:** กลางเดือนตุลาคม พ.ศ. 2547 / ค.ศ. 2004, พายุลูกใหม่ งานรื้อถอนเปิดร่องรอยการฆาตกรรมและพิธีผูกวิญญาณ
- **บรรยากาศ:** กลางวันยังมีการทอดปลา เสียงวิทยุจากร้านขายของชำ รถมอเตอร์ไซค์ เครื่องเรือหางยาว เสียงลิเกตามงานวัด กลิ่นดินเปียก ใบตอง โคลน ทุ่งนา ทางเดินดิน อิฐแดง หลังคาสังกะสี กลางคืนจึงผิดธรรมชาติเพราะสถานที่ที่คุ้นเคยเริ่มทำสิ่งที่เป็นไปไม่ได้
- **ภาษา:** ภาษากลางของคนพื้นที่ ใช้คำว่า 'ข้า/เอ็ง' เฉพาะผู้สูงอายุที่คุ้นเคย; วัยเดียวกันสนิทใช้ 'กู/มึง' ตามอารมณ์; ต่อหน้าผู้ใหญ่ใช้ 'ผม/หนู/ครับ/ค่ะ' เป็นหลัก ไม่ฝืนใช้คำหยาบทุกประโยค
- **ป้ายธรรมชาติ:** ตลาดคลองตาล, ร้านป้ามะลิ, โรงสีสมหวัง, วัดคลองตาล, โรงเรียนวัดคลองตาล, บ้านท้ายคุ้ง, ท่าน้ำเหนือ, ท่าน้ำล่าง, โรงสูบน้ำ 2, ประตูระบายน้ำคลองตาล, ศาลเพียงตาท้ายคุ้ง, อู่เรือลุงขวัญ; **ไม่มี** ชื่อสถานที่แปลกประเภท 'ลานจานฟังพายุ' หรือ 'หอดูดาวหลังคาสังกะสี'

## 3. ตัวละครและแรงจูงใจที่ล็อกแล้ว

### 3.1 ทีมผู้เล่น 4 คน (ครบตลอดเรื่อง)

**ต้น (Ton), ชาย, 24 — Sound Investigator / Recorder Specialist**
- ลูกชายของ **ช่างสมพร** ช่างโรงสูบน้ำผู้ถูกใส่ร้าย หลังพ่อตายและกล้าหาย เขาออกไปทำงานต่างจังหวัดและกลับมาด้วยความรู้สึกผิดที่เคยหนีจากบ้าน
- บุคลิก: พูดน้อยเมื่อเจ็บใจ ขี้ประชด ดื้อและอยากได้คำตอบเร็ว จึงถูกเสียงวิทยุหลอกได้ง่าย
- ความลับ: ได้รับจดหมายจากพ่อก่อนพ่อตาย แต่ซ่อนส่วนที่ดูเหมือนพ่อยอมรับผิดเพราะกลัวทุกคนเกลียดพ่อ
- **Tape Affinity:** แยกเสียงพื้นหลัง, จัดการหัวอ่าน/อัดซ้อนเสียง, ต้นทุนถ่านลดลง; ความชำนาญ **ไม่** แปลว่ารู้ว่าเสียงไหนเป็นผีทันที
- Signature Active: **Echo Trace** เล่นเสียงตัวอย่างย้อนให้วิญญาณที่ผูกกับเสียงเผลอเปิดรูปแบบโจมตีชั่วคราว

**ขิม (Khim), หญิง, 24 — Medic / Rescue**
- เพื่อนวัยเด็กของต้น ฝน กล้า เคยเป็นอาสากู้ภัย ลงเรือในคืนน้ำท่วม เป็นคนท้าย ๆ ที่พบกล้า
- บุคลิก: ใจแข็งเวลาเกิดเหตุ เจ็บแล้วก็ฝืนทำงาน มักพูดติดขัดเมื่อถูกถามเรื่องเด็กที่ช่วยไว้ไม่ทัน
- ความลับ: เธอเห็นกล้าพาผู้รอดชีวิตขึ้นทางคันดิน แต่ให้การเพียง 'ไม่เห็นเขาขึ้นฝั่ง' เพื่อปกป้องเด็กและพยาน
- **Bell Affinity:** เสียงกระดิ่งช่วยเปิดช่องปฐมพยาบาลและลดปฏิกิริยาผีรอบผู้เจ็บ
- **Field Heal** ใช้เวชภัณฑ์จริง, **Last Rescue** ดึงเพื่อนจากการถูกจับ/ผีลาก, **Emergency Revive** ชุบจาก downed แบบจำกัด charges และเสี่ยงถูกขัด; การถอนคุณไสยไม่ใช่การรักษา HP

**อ้อม (Aom), หญิง, 23 — Occult & Witness / Lantern**
- ลูกสาวแม่คำแก้วจากบ้านท้ายคุ้งที่ถูกปล่อยให้ท่วม มีญาติเสียชีวิตจริง เธอไม่ยอมรับคำว่า 'อุบัติเหตุ' ที่ใช้ปิดคดี
- บุคลิก: พูดตรง รักษาศักดิ์ศรี ช้าในการเชื่อใจ ไม่รับคำขอโทษที่ไร้การรับผิด
- ความลับ: เก็บรายชื่อผู้ที่รู้เรื่องการอพยพเท็จไว้ และปิดบังชื่อพยานคนหนึ่ง เพราะคนนั้นถูกขู่ฆ่า
- **Lantern Affinity:** ทำให้รอยผูกอาคม/คราบน้ำผิดธรรมชาติปรากฏนานขึ้น, รู้จักข้อห้ามของศาลและสิ่งคุ้มครองสถานที่
- Signature: **Remember Their Names** หากพบชื่อ/เรื่องจริงของวิญญาณ จะลดความอาฆาตหรือเปิดช่องการเจรจา ไม่ใช่เวทสั่งผี

**เอก (Ek), ชาย, 25 — Engineer / Trapper**
- ช่างไฟท้องถิ่นอดีตผู้รับเหมา เคยเดินวงจรสำรองละเมิดข้อกำหนดความปลอดภัยเพราะต้องใช้เงิน หลังเกิดเหตุพบ log ไม่ตรงแต่ปิดปาก
- บุคลิก: ปากไวเวลาประหม่า โยนมุกเลี่ยงความผิด เมื่อถูกไล่ต้อนมักยอมรับเพียงครึ่งเดียว
- ความลับ: เก็บใบสั่งงานและชิ้นส่วนยืนยันวงจรเดิมไว้ แต่ไม่กล้ามอบให้ตำรวจ
- **Thread/Copper Affinity:** ซ่อมเร็ว, วางวง/กำบังได้ทนและประหยัดวัสดุ, **Emergency Bypass** ใช้เปิดอุปกรณ์อย่างปลอดภัยชั่วคราว; ไม่สามารถเสกเครื่องมือหรือสั่งผีได้

**Character ≠ Class ≠ Weapon:** เลือกตัวละครตามเรื่องและหน้าตา; เปิด build จาก 3 skill branches และอาวุธ 4 แบบ ทุกคนใช้ทุก tool ได้และแก้ปริศนาจำเป็นได้ แต่ Affinity / passive / signature แตกต่างกัน ไม่มีฮีโร่คนใดเป็นเงื่อนไขกีดกัน Solo

### 3.2 คนสำคัญที่ไม่ใช่ผู้เล่น

- **ฝน (Fon), หญิง, 24:** เพื่อนวัยเด็ก ทำงานหอกระจายข่าว ส่งเทปเรียกต้นกลับมา ช่วยจริง แต่เคยตัดส่วนเสียงชื่อพยานออกจากสำเนาเพื่อรักษาชีวิตพยาน คำโกหกของเธอไม่ใช่เหตุผลให้กลายเป็นวายร้ายทันที
- **กล้า (Kla), ชาย, 19:** น้องชายต้น มีชีวิตอยู่และซ่อนตัวนอกหมู่บ้านหลังช่วยพยานและได้รับบาดเจ็บ ได้รับการดูแลจากคนที่ฝนเชื่อใจ; กลับเข้าพื้นที่ในปี 2547 เพื่อพยายามหยุดงานรื้อ; เสียง 'กล้า' ในวิทยุไม่ใช่ของเขาเสมอไป
- **ช่างสมพร (Somphon), ชาย, 52:** พ่อต้น ถูกใส่ร้ายว่าเป็นคนสั่งปิดประตูน้ำ; เขาพยายามสั่งเปิดช่องระบายจริง แต่เคยสั่งให้ฤทธิ์ปิดบังชื่อพยานบางคนเพื่อความปลอดภัย ต่อมาถูกฆ่าและจัดฉากเป็นการฆ่าตัวตาย
- **ลุงฤทธิ์ (Rit), ชาย, 57:** เพื่อนสมพร/ช่างโรงสูบน้ำ เห็นสมพรอยู่หน้าแผงแต่ไม่เห็นกดปิด เขาให้การไม่ครบเพราะเกรงครอบครัวถูกทำร้าย กลัวถูกเอาผิดเรื่องปล่อยให้ bypass ผิดกฎ และรักษาคำสัญญาเรื่องชื่อพยาน
- **ป้ามะลิ (Mali), หญิง, 61:** เจ้าของร้านขายของชำริมท่า เก็บบัญชีเรือ/ใบส่งน้ำแข็งเป็นหลักฐานว่าฝั่งท้ายคุ้งยังมีคนอยู่ ไม่ยอมให้ชื่อผู้รอดชีวิตหลุดออกอากาศ
- **ครูแย้ม (Yaem), หญิง, 58:** ครูโรงเรียนวัดคลองตาล เก็บฟิล์มภาพ/รายชื่อเด็ก และเคยคัดคำประกาศอพยพผิดตามที่ได้รับมา
- **ผู้ใหญ่จวบ (Chuap), ชาย, 59:** ผู้ใหญ่บ้าน เชื่อว่าคนท้ายคุ้งอพยพหมดแล้วจากรายงานเท็จ แต่รู้ความเสี่ยงและสั่งเปลี่ยนทางน้ำ เป็นคนมีความผิดในการตัดสินใจและปิดบังผล ไม่ได้รู้พิธีทั้งหมด
- **เสี่ยเดช (Det), ชาย, 52:** เจ้าของบริษัทรับเหมา ผลประโยชน์ที่ดิน/โกดังและโครงการรื้อ แก้รายงานอพยพ สั่งใช้วงจรสำรองและต้องการกำจัดพยานหลักฐานบางคน; จ้างมือปิดปากสมพรหลังสมพรเตรียมส่งหลักฐาน
- **พ่อครูเพ็ง (Pheng), ชาย, 67:** หมอพิธีท้องถิ่นที่เคยช่วยคน รู้วิชาจากหลายสายตามเรื่องเล่าที่ชาวบ้านเรียกรวมว่า 'ของเขมร/สายขอม'; รับงานผูกของผู้ตายเข้ากับจุดสำคัญ แล้วยอมรับข้อตกลงที่ผิดศีลธรรม ถูกฝ่ายเสี่ยเดชหักหลัง ต่อมากลับมาแก้แค้นและพร้อมเสียสละชาวบ้าน
- **นพ (Nop), ชาย, 31:** ลูกศิษย์พ่อครู พยายามแก้พิธีเพื่อปลดปล่อยวิญญาณ แต่กลับขยับหลักที่ใช้กันบางสิ่งเก่าแก่ไว้ เขาช่วยคนจริง แต่ข้อมูลไม่ครบและเคยแอบชักจูงผ่านวิทยุ
- **เสก (Sek), ชาย, 38:** อดีตอาสาสื่อสาร รู้เส้นทางและดูเหมือนเป็น 'พี่เสก' ในวิทยุตลอดเรื่อง แต่เป็นลูกน้องรับเหมาที่ใช้เสียงจริง/เทป/สถานีทวนสัญญาณหลอกพาคนไปเก็บสิ่งผูกวิญญาณ เขาเคยช่วยชีวิตทีมจริงเพราะต้องการให้ทีมมีชีวิตถึงห้องลับ
- **แม่คำแก้ว:** แม่ของอ้อม (เสียชีวิต), มีชื่อและคุณค่าในเรื่องนอกเหนือจากการเป็นเหยื่อ เป็นคนช่วยเด็ก 3 คนจนออกไม่ทัน
- **แม่ชื่น:** ผู้สูงอายุซึ่งดูแลศาลใต้ต้นตะเคียน ไม่ใช่แม่มด/ผู้ทำพิธีร้าย เธอสอนข้อห้ามพื้นบ้านและสังเกตเรื่องที่มนุษย์ใช้ผีเป็นข้ออ้าง
- **ตำรวจดาบมนัส:** ตำรวจท้องที่ เคยรับหลักฐานที่ถูกแต่งและปิดคดีเร็วเกินไป ขณะนี้หวั่นพยานถูกทำร้ายอีก

## 4. ปมกลางเรื่อง — สิ่งที่ทำให้เรื่องหลอนและสมเหตุสมผล

**การฆ่าทางน้ำไม่ได้เกิดจากการกดสวิตช์ตัวเดียว:** ประตูบานหลักระบายน้ำออกแม่น้ำถูกสั่งปิด ขณะเดียวกันทางเบี่ยงถูกเปิดให้น้ำไหลเข้าพื้นที่ต่ำบ้านท้ายคุ้ง; รายงานอพยพถูกปลอมว่า 'ไม่มีคนอยู่'; ระบบสำรองที่เอกติดตั้งทำให้สั่งงานจากแผงอีกจุดโดย log ดูเหมือนคำสั่งของช่างสมพร ผู้ใหญ่จวบและเสี่ยเดชรับผิดชอบคนละส่วน

**ผีมีอยู่จริงแต่ไม่ได้ทำให้น้ำท่วม:** โครงสร้างน้ำ/คนคือสาเหตุภัยทางกายภาพ; พิธีหลังโศกนาฏกรรมใช้ของผู้ตายผูกวิญญาณกับสถานที่ และไปรบกวนสิ่งที่คุมทางน้ำมานาน พ่อครูถูกหักหลังและแค้น ผู้เป็นลูกศิษย์แก้พิธีพลาด

**เสียงทางวิทยุมีแหล่งแตกต่าง:**
1. **LIVE** เสียงคนผ่านวิทยุสื่อสารธรรมดา; ผู้พูดอาจโกหกโดยตั้งใจ
2. **EDITED** เสียงเทปแม่เหล็กที่ถูกตัด/อัดทับ/ส่งผ่านวิทยุ มีเสียงห้อง/รอยต่อที่ตรวจได้ ไม่ใช่ระบบสแกน AI
3. **BOUND** เสียงวิญญาณที่ผูกกับคำพูดของผู้ตายหรือเครื่องราง; จำกัดระยะและเวลาตามพื้นที่ ยืมถ้อยคำที่เคยได้ยินได้ แต่ไม่ทราบความรู้ใหม่ที่ไม่เคยรับรู้

**กฎความยุติธรรม:** ก่อนเรื่องพลิก ต้องมีอย่างน้อย 2 เบาะแสอิสระ; คนหลอกผ่านวิทยุต้องเคยช่วยทีมจริงและพูดจริงบางส่วน; ผีไม่อาจอ้างทุกอย่างได้; เทปเครื่องพ่อไม่ใช่เครื่องจับโกหกวิเศษ; เล่นหนึ่งรอบเก็บข้อเท็จจริงหลักครบ

## 5. โครงสร้างแคมเปญแบบไม่ซ้ำฟาร์ม

- **Prologue:** เทปที่ส่งผิดมือ, กลับบ้าน, เสียงเรียกจากท่าน้ำ, พบเพื่อนครบ 4, เรียนรู้เครื่องอัดและเดินทาง
- **Act I:** เปิดฐานบ้านต้น/ร้านป้ามะลิ ฝนส่งวิทยุเก่า; ทีมเริ่มสืบ 4 ย่านได้ตามลำดับ
- **Four districts (non-linear):** (M) ตลาด/ใบส่งของ, (S) วัด-โรงเรียน/ผู้รอดและผีเก่า, (P) โรงสูบน้ำ/ระบบสำรอง, (R) ท้ายคุ้ง-หอ/เสียงปลอมและผู้ตาย. แต่ละย่านมีคนเป็น/ผี/หลักฐาน/เครื่องเล่นต่างกัน
- **Midpoint after any 2 core districts:** หลักฐานบางส่วนชี้ว่าภารกิจของผู้ชี้ทางอาจกำลังย้ายเครื่องผูกวิญญาณ; พายุหนักขึ้น ไม่เปิดเผยผู้โกหกทั้งหมด
- **Act III:** ขุดพบห้องลับใต้สถานี, วิทยุผู้ชี้ทางหักหลัง, พบตัวตนและที่มาของเทปกล้าปลอม, ช่วยผู้รอดจากน้ำท่วมซ้ำ
- **Act IV:** พิธีสองฝ่ายชนกัน, เปิดเผยผู้บงการและการตายสมพร, กล้าปรากฏตัวจริง, ผู้เล่นแก้ทางน้ำและรับมือสิ่งเก่าแก่
- **Final:** เลือกว่าจะเปิดหลักฐาน/ให้พยานพูด/ปิดผนึกโดยยังรับผิดชอบต่อผู้ตายอย่างไร; 5 endings โดยความจริงในแกนหลักไม่ซ่อนหลัง NG+

**สิ่งที่ไม่ใช่ภารกิจหลักอีกต่อไป:** 'ซ่อมเสาสี่ต้นและฆ่าเงาสี่กอง' ล้วน ๆ การคืนอุปกรณ์บางครั้งช่วยคน แต่การนำของผูกพิธีออกมาอาจทำให้ผีเพิ่มขึ้น มีเหตุผลเชิงบทชัดเจน

## 6. โลก Semi-Open + Living Monsoon

### 6.1 เขตแผนที่
- เขต 1 **บ้านต้น–ตลาดคลองตาล**: ร้านป้ามะลิ โรงเก็บข้าว คูส่งข้าว ชุมชนคนอยู่จริง ฐานหลัก
- เขต 2 **วัดคลองตาล–โรงเรียน**: อาคารเรียน ศาลา กุฏิที่เปิดได้ ห้องเก็บภาพ ศาลเพียงตาที่ไม่ใช่ด่านฆ่าผี
- เขต 3 **ทุ่งนา–โรงสี–สถานีสูบน้ำ 2**: ทางดิน ปั๊ม บานหลัก/บานเบี่ยง ห้องตู้ไฟใต้ดิน
- เขต 4 **ท้ายคุ้ง–ท่าน้ำล่าง–หอกระจายข่าวเก่า**: บ้านบนเสา ซอยน้ำลึก จุดผู้ตาย และท่อทางลับเข้าห้องใต้ประตู
- อาคารทุกหลังมี interior ที่มีหน้าที่/เรื่อง/ทรัพยากรอย่างน้อยอย่างหนึ่ง; locked entry ใช้กุญแจ/เจรจา/ปีน/ทางน้ำ ไม่ใช่ประตูปลอมตลอดเกม
- **Streaming:** load active cells only, asynchronous/cell-by-cell boot, pool props and ambience, low-cost collision, LOD, tests for 1–4 human+bot; no 2–3-minute freeze before menu

### 6.2 โลกมีชีวิต
- ดินฟ้าอากาศและกลางวัน–กลางคืนหมุนเวียน (ฝนเบา, พายุ, หมอก, ไฟดับ) โดยไม่บีบให้ผู้เล่นพลาดเรื่องเพราะรอเวลา
- **FLOOD_PHASE** 0–3 ผูกกับเหตุการณ์แกนหลัก ไม่ใช่หมดเวลาชีวิตจริง: 0 ชื้น/น้ำท่วมต่ำ, 1 คลองขึ้น-ทางดินปิดบางช่วง, 2 ถนนล่างท่วม-ต้องเรือ, 3 น้ำสูงสุดก่อน finale-มีทางสำรองเสมอ
- บ้านและชาวบ้านเปลี่ยน: ผู้รอดอพยพ, ร้านย้ายของ, ผีที่ออกเฉพาะน้ำขึ้น/กลางคืน, ซอกห้องลับเปิดเมื่อระดับน้ำลด/ไฟดับ
- **ไม่สร้าง softlock:** ทุก flood phase มีวิธีไป objective ทุกตัว และวิธีกลับ safe area; bot ใช้ swim/boat/nav links ได้

### 6.3 เรือ/มอเตอร์ไซค์
- **เรือหางยาว:** ที่นั่ง 4, คนขับ 1 + ผู้โดยสาร 3, รถ AI ขึ้นตามคำสั่ง/อัตโนมัติ, dock/undock, hull collision, shallow water, fuel management, recovery เมื่อเรือคว่ำ/ติด
- **มอเตอร์ไซค์:** อย่างมาก 2 คนต่อคันตามความปลอดภัยระบบเกม, มีจอด/น้ำมัน/ถนนมีน้ำขัง, bot ใช้คันอื่นหรือเดินตาม; ต้องไม่บังคับให้ 4 คนนั่งคันเดียว
- **Party Rally:** สำรวจทั่วไปแยกกันได้ แต่ cutscene/boss door/choice/vehicle transition ระยะยาวต้องให้มนุษย์ทุกคนพร้อมและ Bot รวมตัวครบก่อน; หาก disconnect ใช้ bot takeover; ผู้เล่นห่างไกลมี waypoint/fast rally แบบยินยอมเฉพาะ safe zone; ไม่ teleport กลางสู้หรือตัดสินใจแทนมนุษย์

## 7. การสำรวจแบบ Living Village

- บ้านมีเจ้าของ/ทรัพย์สิน/ความเสี่ยงจากผี/สิ่งของตามชีวิตจริง; กล่องข้าว, น้ำปลา, เชือก, ถ่านไฟฉาย, ยาสามัญ, สมุดบัญชี, ตะกร้า, มุ้ง, รูป, ตู้เสื้อผ้า, ชุดนักเรียน
- Loot ทั่วไปแบ่ง **free / owner-permission / unattended / protected-evidence**; การขโมยทำให้ Trust ลดและ NPC พูด/ราคาขายเปลี่ยน แต่ไม่ตัดเส้นทางจำเป็น
- Loot location มีสัญญาณบริบท; ไม่สร้างจุดแสงทุก 3 เมตรและไม่เก็บของไร้สาระ
- **Renewable survival:** กิจกรรมแลกงานช่วยชาวบ้าน, ตรวจเช็กเรือ, เก็บเศษถ่านที่ตลาด, สมุนไพรทั่วไป, รื้อเศษลังกระดาษ/ผ้า, งานรับจ้าง/ซ่อมที่กลับมาทำใหม่ตามเวลา; ไม่มี renewable rare ritual relic และไม่มี loot exploit กลบความหลอน
- Ghost threat tied to searching: เสียงเปิดประตู กลิ่น/แสง/เวลาที่ใช้อาจดึงผีได้ แต่ต้อง telegraph; accessibility cue สำหรับหูหนวก

## 8. ผีและ Mob — ต้องทำโมเดลใหม่ (ไม่ใช้เงาดำจากเดิม)

**คำเตือนทางวัฒนธรรม:** 'ของเขมร' เป็นศัพท์เรียกของตัวละครในพื้นที่ตามคำบอกเล่า ไม่ใช่ข้อเท็จจริงว่าคนกัมพูชาหรือประเพณีเขมรคือของชั่วร้าย ไม่ใช้คาถาจริงหรือสร้างสัญลักษณ์ปลอมแล้วอ้างว่าเป็นของโบราณแท้ ผี/พิธีบางชนิดเป็นสิ่งประดิษฐ์ในโลกเกม

**G01 พรายน้ำผู้รอเรือ:** วิญญาณผู้เสียชีวิตปี 2546 บางตนร้องให้ช่วย; หลากแบบ (ช่วย/ล่อ/บ้าคลั่ง) AI ดักท่าน้ำ, ดึงลงจุดน้ำลึก, คลื่นน้ำก่อนโผล่; บางตนปลดได้ด้วยชื่อและของคืน
**G02 ผีตายโหงริมคัน:** โผล่ที่จุดตาย กระชากซ้ำในพื้นที่จำกัด ไม่ไล่ข้ามเขตได้โดยไร้เหตุ; เปิดบันทึกเหตุการณ์ก่อนสงบ
**G03 ผีโขมด:** แสงลวงแยกจากไฟจริง พาไปขอบคัน/ประตูปิด; counter วัดตำแหน่งเสียง/ทำเครื่องหมายทางกลับ ไม่ใช่ยิงแสงแล้วตาย
**G04 กระสือ:** ตัวเลือกผีท้องถิ่นที่มีผู้ต้องสงสัยเป็นคนเป็น ต้องมี clue, ไม่ทำให้เป็นอสุรกายซ้ำที่ฟาร์มกลางแจ้งได้ทุกคืน; หลีกแสง, tracking/stealth ไม่อ้างกลไกนี้เป็นพิธีจริง
**G05 กระหัง:** สถานการณ์ทุ่งนา/ลมแรง; เงาทางอากาศ, dive telegraph, ใช้ที่กำบังและเสียงล่อ, จะผูกกับเรื่องเล่าชาวบ้านไม่เหมารวมว่าผีทุกประเภทเกิดจากปี 2546
**G06 ผีอำ:** encounter ในจุดพักชั่วคราว/ภาพฝัน, puzzle เสียงและการตื่น ไม่ใช่ mob killable
**G07 ผีบ้าน/เจ้าที่/แม่ย่านาง:** neutral/protective; ตอบสนองต่อการดูแลสถานที่หรือการลบหลู่; เป็นผู้ช่วยได้, ไม่ใช่บอส
**G08 ผีผูกของ:** เหยื่อถูกบังคับยืนเฝ้าหลักฐาน, มีรอยเชือก/เถ้า/เทป, ไม่เลือกทำร้ายเองทั้งหมด; counter แก้ปมกับหลักฐานและเปิด safe window
**G09 ผู้เฝ้าบานเบี่ยง (Boss):** ผสมเสียงเครื่องจักรที่คนตายจำได้ + วิญญาณหลายตนที่ติดอยู่ในพิธี; staged phases: คันน้ำ/หางเรือ/ไฟดับ/รางน้ำ; ต้องแก้เงื่อนไขก่อนหยุด
**G10 ผู้ไร้ชื่อในท้องน้ำ (Final Threat):** สิ่งเก่าแก่ในตำนานสมมติของชุมชน ไม่ใช่ 'วิญญาณกัมพูชา'; เจ็บจากการถูกรบกวนที่เฝ้าทางน้ำ, ไม่สามารถกำจัดด้วย HP bar, จุดจบขึ้นกับการคืนของ/คืนชื่อ/ยอมรับความจริง

Each new mob: distinct silhouette, locomotion/audio tell, state graph, pursuit/nav constraints, noncombat or resolution option, links to a scene, boss phases, hitboxes and web budgets, documented 3D asset source/licensing. Do not erase old assets until replacement passes regression.

## 9. อาวุธ 4 ประเภทและ Tactical Horror RPG

**ข้อห้ามหลัก:** เทปเป็นอุปกรณ์หลักของต้นและเนื้อเรื่อง; อาวุธไม่ยิงกระสุนวิเศษไม่จำกัด; finite tactical resources; ยังมีทางหนี/ป้องกัน/ออกหาเสบียงถ้าของหมด

### 9.1 Tape Recorder — เสียง/หลักฐาน/แทรกจังหวะ
- Normal: แอบอัด/ย้อนเสียง/เล่นล่อ; ความดังเพิ่ม danger; ผู้เล่นดูห้อง/รอยต่อและวิเคราะห์หลักฐานร่วมกับพยาน
- Combat: **Tape Loop** ดึงผีที่ผูกกับเสียงให้อยู่กับจังหวะ, **Reverse Cue** เปิดจังหวะเพื่อนไปแก้ของ, **Dead Air** หยุดการเลียนเสียงชั่วคราว
- Resources: AA batteries, blank tape capacity, spool wear/rewind time; ไม่ชาร์จพลังเองไม่จำกัด
- Skills: Combat ตัดจังหวะ, Survival บันทึกเงียบ, Investigation แยกเสียงเบื้องหลัง

### 9.2 Brass Bell — ถอนจังหวะ/กู้ภัย
- Normal: ส่งสัญญาณฉุกเฉิน/เรียกเพื่อน, combat ขัดจังหวะเมื่อผีมี cue, rescue cover สำหรับขิม
- Skills: Combat rhythm parry, Survival team rally alert, Investigation ทดสอบการตอบสนองของผี/จุดอาคม
- Limits: stamina + cooldown + creates noise; ต้องฝึกจังหวะ ไม่ใช้สั่นต่อเนื่องแล้วชนะ

### 9.3 Reflector Lantern — เห็น/เปิดทาง/สกัด
- Normal: สำรวจรอยแห้งผิดธรรมชาติ, สะท้อนอ่านสัญลักษณ์, light stealth tradeoff
- Skills: Combat short dazzle, Survival signal path, Investigation reveal residue
- Limits: fuel / lamp glass / light visibility; ไม่ทำให้ผีทุกชนิดแพ้ไฟ

### 9.4 Sacred Thread + Copper Wire Kit — ป้องกัน/ซ่อม/ตรึง
- Normal: ผูก boundary ตามกฎพิธีสมมติ (สายสิญจน์) หรือวางเครื่องตรวจ/เชื่อมวงจร (ทองแดง); ยืนยันว่า thread กับ copper ทำคนละหน้าที่
- Skills: Combat trap control, Survival ward shelter, Investigation continuity test
- Limits: supplies/time, water shorts unprotected circuits, wards fail if anchored wrong

### 9.5 สมดุลคลาสและตำแหน่ง
- ต้น: **Investigator / Tape** (Affinity speed/efficiency/precision), ห้ามสรุป truth อัตโนมัติ
- ขิม: **Medic / Bell** (Field Heal / Last Rescue), heal = เวชภัณฑ์จริง, spirit possession requires unique ritual/knowledge, Bot prioritizes safe revive
- อ้อม: **Occult / Lantern** (identify spirits & boundaries), ห้าม bypass all investigation solo just by class
- เอก: **Engineer / Threads+Wire** (traps/routing/repair), ห้าม bypass story locks without evidence
- ทุกคนมี Passive + Active + 3 skill branches, 3 tiers ต่อสาย รวม unlock จาก ghost knowledge; respec at base with small cost, co-op scaling enemy pressure without multiplying HP blindly

## 10. AI Party / Command Wheel / Co-op

- Exactly 4 story characters **every scene**. Empty slots run deterministic/goal-based Bot AI; player takeover swaps control authority atomically. No free-choice switching to other characters in Solo; the user picked option B, not option C
- Role AI: Khim triage and revive when safe; Aom tags supernatural tells/holds lamp; Ek repairs/traps as assigned; Ton warns about radio/records. All can fight basic/retreat
- Wheel defaults: **ตามมา / รอ / รักษา/ช่วย / ช่วยสืบ / ป้องกันจุด / โจมตีเป้าหมาย / ถอย / รักษาของ** (contextual; not 30 icons)
- Order priority: emergency self-preservation > downed rescue if safe > user order > class default; follow cooldowns, supplies, authority, physics and water navigation
- Bot never reveals puzzle answer before player obtains evidence; Bot initiates scene dialogue by role, must not break cutscene when possessed/knocked down
- 2–4 humans: ready/rally gates before story scenes; vote important decisions (tie handling: host only as disclosed or deterministic tie prompt), no involuntary player betrayal, no friendly fire by default
- Visual/controller: Xbox/PlayStation keyboard rebinding UI, model-dependent prompts, deadzones, hot swap, Web Gamepad API integration tests. Current input issues are preexisting and must be fixed without undermining new dialogue system

## 11. Death, checkpoint, resources

- Downed character may be revived by any teammate (Khim better); downed timer freezes during story dialogue; death condition **all four simultaneously incapacitated** and no remaining rescue window
- **Checkpoint** at act transition, before boss/major irreversible choice, at safe house; on wipe return to same checkpoint with exact coherent story and inventory snapshot (pre-encounter resource state), no one loses prior unlocked evidence; no save-scum duplication
- Renewable low-tier craft/medicine/AA/fuel from predictable activities and vendor restock; if all resources depleted, ensure *guaranteed recovery path* within reachable safe cell without enemies, with minimal free starter supplies; no infinite boss ammo/heal exploit
- Save serialization includes flood phase, party roster/human ownership/bot goals, trust flags, evidence, ritual markers, world state, inventory, boss stage for checkpoint as appropriate. Host authority + save migration from old schema

## 12. ความสัมพันธ์และคัตซีน

- Use trust bands (strained / guarded / cooperative / reconciled), not floating 'love meters'; visible via tone/body language, camp dialogues and epilogues
- Decisions may affect trust and how quickly confession occurs, but **not** lock all major proof or critical party utility; Aom does not forgive Ek for fixing a pipe alone
- Co-op characters never forced to speak player-choice dialogue contradicting user's intended tone; use authored neutral/role lines, optional player-specific response, vote for group choices
- Bot voice barks not frequent; priority to intelligible ghost/audio cues and captions; profanity contextual, selectable subtitle softening mode that doesn't censor significant story content

## 13. ผลลัพธ์ตอนจบ

Five ending routes, same core truth: **เสียงประกาศ**, **เอาหลักฐานออกไป**, **ให้ผู้ตายได้พูด**, **ปิดทางน้ำ**, **คืนชื่อให้ทุกคน (true)**. These are consequences of how the team handles proof/ghost-bound items/water control and whom they protect, NOT just 'publish vs archive'. Play once can learn all facts regardless of which ending they choose; branching results and personal endings vary.

## 14. QA / acceptance guardrails

- Actual human solo and 2/3/4 player playtests, bots always fill, all-human last-down checkpoint and any one survivor can rescue; disconnect and reconnect during rally/vehicle/boss
- All buildings walk-in interiors, meaningful item or story purpose, no fake doors; drive boat (4 seats), motorbike (1–2 seats), swimming, water transitions; important cutscene requires all humans ready, bots arrive
- Profanity and regional language read naturally in spoken performance; original 2004 tech consistent; all sound types have at least two pre-reveal tells; 20 side sites unique not clones
- All 5 endings reachable in one full campaign save (choose before final / save-before-branch), all important truth accessible on a single playthrough, no hidden mandatory evidence requiring second run
- Browser cold start, memory, frame spikes, WASM/PCK budgets measured; design for lower-end hardware; no claims without physical/browser tests
- No scene assumes Ton must be a human or assumes Khim is male; no dialogue that calls Fon player-character; original source line 'พ่อของขิม' is explicitly obsolete
