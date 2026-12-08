# MONSOON: Voices Across the Water — บทพูดและเนื้อเรื่องทั้งหมด
# Complete Dialogue & Story Script (ไทย / English)

รวบรวมจากซอร์สโค้ดเกม (ธ.ค. 2026): `src/story/*`, `src/core/main.gd`, `src/world/merchant.gd`,
`src/world/market_deduction.gd`, `src/world/district_interiors.gd`, `src/world/monsoon_comic.gd`,
`src/systems/classes.gd`, `src/core/areas.gd`, `src/systems/captions.gd`
เกมเป็นแบบสองภาษา — บรรทัดไทยคือข้อความที่ผู้เล่นไทยเห็น บรรทัด *EN* คือฉบับอังกฤษในจุดเดียวกัน

---

## 1. เนื้อเรื่องย่อ (สรุปจากเนื้อความในเกม)

**บ้านท่าขีด พ.ศ. ๒๕๔๗ (Ban Tha Khit, 2004)** — ขิม (Khim) ผู้เล่น ไม่ได้กลับบ้านมาหลายปี
จนวันหนึ่ง **ฝน (Fon)** ส่งเทปม้วนหนึ่งมาให้ ในเทปมีเสียงเตือนว่า *"ถ้าได้ยินเทปนี้ อย่ากลับมาที่หมู่บ้าน…"*
แล้วเทปก็ขาดไป ขิมไม่เคยได้ยินว่าประโยคนั้นจบอย่างไร ขิมจึงกลับมาที่หมู่บ้านริมคลองในคืนฝน
พร้อมเครื่องอัดเทปของพ่อ เพื่อคืนสัญญาณเตือนภัยของหมู่บ้าน 4 จุด และตามหาตอนจบของประโยคที่ขาดไป

ระหว่างทางขิมค่อย ๆ รู้ว่า เมื่อคืนน้ำท่วมปีก่อน คำเตือนไม่เคยไปถึง "บ้านท้ายคลอง" ฝั่งตรงข้าม —
รายการในสมุดถูกติ๊กว่า "ได้รับแล้ว" ทั้งที่ไม่มีใครตอบกลับจริง เพราะพ่อของขิมเอาเสียงทดสอบวนกลับมาใส่ช่องตอบรับ
น้องชายของขิม **กล้า (Kla)** สูญหายไปในคืนนั้น ทิ้งไว้เพียงเสียงในเทปส่วนตัว และประโยคสุดท้าย:

> **กล้า: "พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ"**
> *EN: "You don't have to come looking for me. Just make it home."*

ธีมหลักของเกมคือ **ใครมีสิทธิ์เล่าเรื่องของใคร** — ขิมต้องเลือกว่าจะเอาเรื่องของชาวบ้านไปออกอากาศ
เก็บไว้ในคลัง เปิดช่องให้อีกฝั่งพูดเอง หรือปิดเครื่องคืนเทปให้เจ้าของเรื่อง

## 2. ตัวละคร

| ตัวละคร | บทบาท |
|---|---|
| **ขิม (Khim)** | ผู้เล่น — ลูกชายคนเฝ้าเครื่องส่งสัญญาณ กลับบ้านหลังห่างไปหลายปี |
| **ฝน (Fon)** | เพื่อนสมัยเด็ก อยู่ที่หอกระจายข่าว เจ้าของเทปคำเตือนและเทปของแม่ |
| **กล้า (Kla)** | น้องชายของขิม สูญหายในคืนน้ำท่วม เหลือเพียงเสียงในเทปส่วนตัว |
| **ป้ามะลิ (Aunt Mali)** | เจ้าของร้าน/บัญชีเรือน้ำแข็ง พยานคนสำคัญของ "การส่งของเที่ยวสุดท้าย" |
| **ครูแย้ม (Teacher Yaem)** | ครูโรงเรียนเก่า เก็บฟิล์มภาพหมู่ฉบับเต็ม |
| **ลุงฤทธิ์ (Uncle Rit)** | คนเฝ้าสถานีสูบน้ำ ผู้ติ๊กช่องรับสัญญาณในคืนนั้น |
| **พ่อของขิม** | คนเฝ้าเครื่องรุ่นก่อน ไม่ปรากฏตัว แต่มีจดหมาย/ลายมือเป็นเบาะแส |

---

## 3. คัตซีนเต็ม (Cinematics)

### 3.1 ฉากเปิดเกม (intro · เทปภาคสนาม ๐๑)

ฉลาก: `ขิม / เทปภาคสนาม ๐๑` — *EN: KHIM / FIELD TAPE 01*

> **ขิม: ไม่ได้กลับบ้านมาหลายปี จนฝนส่งเทปม้วนนี้มา**
> *EN: KHIM: I hadn't been home in years. Then Fon sent the tape.*

ฉลาก: `หน้าเอ / พบที่ท่าเรือ` — *EN: SIDE A / FOUND AT THE PIER* · เทปม้วนเขียน `ฝน / หน้าเอ` *(FON / SIDE A)*

> **ขิม: เครื่องอัดของพ่อยังใช้ได้**
> *EN: KHIM: Dad's recorder still worked.*
>
> **[เคาะสองที เว้นจังหวะ แล้วอีกที]**
> *EN: [Two knocks. A pause. One more.]*

ฉลาก: `หน้าเอ / เสียงบันทึกของฝน` — *EN: SIDE A / FON'S RECORDING*

> **ถ้าได้ยินเทปนี้ อย่ากลับมาที่หมู่บ้าน…**
> *EN: If you hear this, don't come back to the village…*
>
> **[เทปติด]** — *EN: [The tape snags.]*

ไตเติลขึ้น: **MONSOON — มรสุม / เสียงจากอีกฝั่ง** *(Voices Across the Water)*

> **ขิม: ผมไม่ได้ยินว่าฝนพูดอะไรต่อ**
> *EN: KHIM: I never heard how that sentence ended.*

### 3.2 คัตซีนตลาด (market · ป้ามะลิ / ของเที่ยวสุดท้าย)

> **ขิม: ฝนทำบัญชีเปียกหมด… ยกเว้นตรงมุมนี้**
> *EN: KHIM: The rain got to the whole ledger… except this corner.*
>
> **ป้ามะลิ: ป้าพับกระดาษไว้กันรอยนิ้วมือเปียก นั่นแหละที่ป้าอยากเอากลับมา**
> *EN: MALI: I folded it over the thumbprint. That was the one thing I wanted to bring back.*
>
> **ขิม: แล้วทำไมสมุดแจ้งเตือนถึงบอกว่าไม่มีใครอยู่ฝั่งนั้นล่ะครับ**
> *EN: KHIM: Then why does the warning log say nobody was there?*

ตรงกลางคัตซีนมี **การ์ตูนความทรงจำ 4 ตอน** (หัวข้อ `ป้ามะลิ / เที่ยวข้ามฟากหลังรถคันสุดท้าย` — *AUNT MALI / AFTER THE LAST BUS*):

1. **รถเที่ยวสุดท้ายข้ามเนินไปแล้ว ทุกคนคิดว่าฝั่งโน้นไม่มีใครเหลืออยู่**
   *EN: The last bus crossed the rise. Everyone thought the far bank had emptied.*
2. **ป้าก็ยังเขียนใบส่งของอยู่ดี น้ำแข็งสามเข่ง ที่เหลือหมึกโดนฝนชะไปหมด**
   *EN: I wrote out the delivery anyway. Three baskets. The rain had taken the rest of the ink.*
3. **พอถึงบันไดท่าน้ำฝั่งโน้น มีมือยื่นฝ่าสายฝนมารับเข่งจากป้า**
   *EN: At the far steps, somebody reached through the rain and took the basket from me.*
4. **เขากดรอยนิ้วมือลงบนใบรับของ ไฟห้องชั้นบนยังเปิดอยู่เลย**
   *EN: They pressed a thumb to the receipt. There was still a light on in the upstairs room.*

### 3.3 คัตซีนโรงสูบน้ำ (pump · ลุงฤทธิ์ / สัญญาณตอบกลับ)

> **ลุงฤทธิ์: ผมได้ยินสวิตช์ดัง ก็เลยขีดว่ารับแล้ว**
> *EN: RIT: I heard the switch click. I ticked the box.*
>
> **ลุงฤทธิ์: แต่ผมไม่เคยได้ยินบ้านฝั่งโน้นตอบกลับมาเลย**
> *EN: RIT: I never heard the house on the far bank answer.*

### 3.4 คัตซีนหอกระจายข่าว (tower)

> **ไม่ใช่ข้อความใหม่ แต่เป็นท้ายประโยคที่ขาดไป**
> *EN: Not a new message. The end of the old one.*
>
> **ฝน (ในเทป): "…ทางท่าล่าง" ให้ใช้ทางเส้นบนไปถึงหอระฆัง**
> *EN: FON, ON TAPE: "…by the lower pier." Take the high road to the bell.*

→ ประโยคเต็มของเทปต้นฉบับจึงเป็น: **"ถ้าได้ยินเทปนี้ อย่ากลับมาที่หมู่บ้าน… ทางท่าน้ำล่างนะ"**
(เตือนให้เลี่ยงท่าล่างและใช้ถนนเส้นบน ไม่ใช่คำห้ามกลับบ้าน)

### 3.5 เทปส่วนตัวของกล้า (last_tape · เทปลับที่ฟังก่อนเลือกตอนจบ)

ฉลาก: `กล้า / เทปส่วนตัว` — *EN: KLA / PRIVATE TAPE* · ม้วนเขียน `กล้า / หน้าบี` *(KLA / SIDE B)*

> **[มอเตอร์เครื่องเล่นเทปเริ่มหมุน]** — *EN: [Tape motor starts.]*
>
> **ขิม: กล้าเหรอ** — *EN: KHIM: Kla?*
>
> **กล้า: พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ**
> *EN: You don't have to come looking for me. Just make it home.*
>
> **[เทปหยุดหมุน]** — *EN: [The tape stops.]*

### 3.6 คัตซีนตอนจบปกติ (ending · หน้าบี / เช้าวันถัดมา)

บรรทัดเปิด (ใช้ร่วมทุกตอนจบ):

> **ขิม: บ้านท้ายคลองได้ยินเราแล้ว ตอนนี้ทั้งคลองเงียบลง**
> *EN: KHIM: The last house heard us. The canal is quiet now.*

แยกตามตอนจบที่เลือก:

- **broadcast (ออกอากาศ):**
  > **ฝน ออกอากาศสด: บ้านท่าขีด นี่ฝนนะ บ้านท้ายคลองได้ยินไหม**
  > *EN: FON, LIVE: Ban Tha Khit, this is Fon. Is the last house with us?*
  >
  > **เสียงจากบ้านท้ายคลอง: พวกเราอยู่นี่**
  > *EN: VOICE FROM THE LAST HOUSE: We're here.*
  ม้วนเทปบนโต๊ะเขียน `สด / ๐๔` *(LIVE / 04)*

- **archive (คลังภาพ):**
  > **ฝน: อย่าตัดขอบนะ ตรงหลังต้นมะม่วงนั่นบ้านฉัน**
  > *EN: FON: Leave the edges. That's my house, behind the mango tree.*
  >
  > **[ภาพเต็มถูกหนีบไว้เหนือโต๊ะตลาด]**
  > *EN: [The full photograph is pinned above the market table.]*

- **witness (ช่องสอง):**
  > **เสียงจากอีกฝั่งคลอง: ใช้ทางเส้นบน พวกเราได้ยินกันครบแล้ว**
  > *EN: VOICE FROM ACROSS THE CANAL: The high road. All of us heard.*
  >
  > **ขิม: ดีแล้ว นี่แหละที่อยากบันทึกไว้**
  > *EN: KHIM: Good. That's the part I wanted on tape.*

- **silence (ปิดเครื่อง):**
  > **ฝน: เทปแม่ฉันขอเอากลับบ้านนะ ขอบใจมาก**
  > *EN: FON: My mother's tape comes home with me. Thank you.*
  >
  > **[เทปหยุดหมุน เช้าวันใหม่ยังดำเนินต่อ]**
  > *EN: [The tape stops. The morning carries on.]*
  ป้ายกล่องเขียน `ส่วนตัว / คืนให้ฝน` *(PRIVATE / RETURN TO FON)*

### 3.7 คัตซีนตอนจบลับ (ending_reply · เฉพาะตอนจบที่ 5)

ฉลาก: `หน้าบี / เสียงตอบของขิม` — *EN: SIDE B / KHIM'S REPLY* · ม้วนเขียน `ถึงกล้า / บี` *(FOR KLA / B)*

> **[เสียงกดปุ่มอัด]** — *EN: [Record key clicks.]*
>
> **ขิม: พี่กลับถึงบ้านแล้วนะ กล้า**
> *EN: KHIM: I made it home, Kla.*

ฉลากปิดท้าย: `ถึงกล้า / ไม่ออกอากาศ` — *EN: FOR KLA / NOT FOR BROADCAST*

---

## 4. ภารกิจหลัก 5 ช่วง (quest_data — เล่น 4 จุดแรกในลำดับใดก็ได้)

### 4.1 ตลาด — "เรือน้ำแข็งเที่ยวสุดท้าย" *(The last ice boat)*

- เป้าหมาย: **อ่านบัญชีน้ำแข็งของป้ามะลิและเก็บเหรียญเรือข้ามฟาก**
  *EN: Read Mali's ice ledger and recover the ferry token.*
- บทพูด: **ป้ามะลิ: กระสอบข้าวขึ้นฝั่ง แต่เรือน้ำแข็งล่องสวนไป ป้ายังเก็บใบรับของไว้**
  *EN: Mali: Rice sacks went uphill. The ice boat went the other way. I still have the receipt.*
- ความจริงที่เปิดเผย: **น้ำแข็งสามเข่งไปถึงอีกฝั่งหลังรถเที่ยวสุดท้ายออก ที่นั่นยังมีคนอยู่**
  *EN: Three baskets reached the far bank after the last bus. Someone was still home.*
- ไอเทม: **เหรียญเรือทองเหลือง** *(Brass ferry token)*
- รายละเอียด: **ขอบใบรับของเปียก แต่ตรงรอยนิ้วมือแห้งสนิท มีคนพับกระดาษเป็นหลังคาเล็ก ๆ กันฝนให้มัน**
  *EN: The last invoice is damp at the edge. Someone folded it into a little roof to keep the thumbprint dry.*

### 4.2 โรงเรียน — "นอกขอบรูปสีขาว" *(Beyond the white border)*

- เป้าหมาย: **ตามหาฟิล์มเนกาทีฟภาพหมู่ฉบับเต็ม**
  *EN: Find the uncropped class negative.*
- บทพูด: **ครูแย้ม: ตอนนั้นครูตัดรูปให้พอดีกรอบติดผนังโรงเรียน แต่แม่น้ำไม่ได้หยุดตรงขอบกระดาษนะ**
  *EN: Yaem: We printed it small for the school wall. The river didn't stop at the edge of the paper.*
- ความจริงที่เปิดเผย: **นอกกรอบภาพมีบ้านใต้ถุนสูงสามหลัง ลำโพงหันไปอีกทาง**
  *EN: Beyond the familiar print are three stilt houses. The loudspeaker points away from them.*
- ไอเทม: **ฟิล์มภาพหมู่ฉบับเต็ม** *(Uncut negative)*
- รายละเอียด: **ด้านหลังมีรูปบ้านหลังที่สี่วาดด้วยดินสอ ใต้ภาพเขียนว่า 'ฝน อายุ ๙ ขวบ'**
  *EN: On the reverse, a child has drawn a fourth house in pencil. The child signed it 'Fon, age nine'.*

### 4.3 โรงสูบน้ำ — "ช่องที่เงียบไป" *(The mute channel)*

- เป้าหมาย: **เก็บสมุดบันทึกรีเลย์จากสถานีสูบน้ำ**
  *EN: Recover the pump station's relay log.*
- บทพูด: **ลุงฤทธิ์: รอยติ๊กนี่แปลว่ามีคนสับสวิตช์ ไม่ได้แปลว่าบ้านท้ายซอยได้ยิน**
  *EN: Rit: A tick means the switch was thrown. It doesn't mean the last house heard us.*
- ความจริงที่เปิดเผย: **ฝั่งนี้ตอบกลับสองครั้ง ส่วนช่องตอบรับของฝั่งโน้นยังว่าง**
  *EN: The near bank answered twice. There is no far-bank reply in the log.*
- ไอเทม: **ใบบันทึกรีเลย์** *(Relay slip)*
- รายละเอียด: **ใต้ปื้นหมึกยังอ่านคำว่า 'ถามอีกครั้ง' ได้จาง ๆ ตรงที่ก้นแก้วกาแฟเคยทับไว้**
  *EN: One operator had written 'ask again'. A coffee ring preserved the words beneath an ink smear.*

### 4.4 หอกระจายข่าว — "เสียงที่บันไดหอ" *(A voice on the stairs)*

- เป้าหมาย: **ตามหาข้อความบอกทางของฝนที่หอกระจายข่าว**
  *EN: Recover Fon's route message at the tower.*
- บทพูด: **ฝน: อย่ากลับมา… ทางท่าน้ำล่างนะ ขิม คราวนี้ได้ยินจบประโยคไหม**
  *EN: Fon: Don't come back… by the lower pier. Khim, can you hear the rest now?*
- ความจริงที่เปิดเผย: **ฝนรอฟังว่าถนนเส้นไหนยังผ่านได้อยู่ชั้นบน เทปส่วนตัวของแม่ไม่ใช่ส่วนหนึ่งของประกาศ**
  *EN: Fon is upstairs, waiting for a route check. Her mother's private recording is not part of the warning.*
- ไอเทม: **ตลับเทปที่ต่อรอยขาดแล้ว** *(Spliced cassette)*
- รายละเอียด: **เสียงเคาะไมค์สองที เว้นจังหวะ แล้วเคาะอีกที เหมือนตอนฝนมาเคาะบานเกล็ดห้องนอนของขิม**
  *EN: Two taps on the mic, then one. It is how Fon used to knock on your bedroom shutter.*

### 4.5 ตอนจบ — "คำตอบจากบ้านหลังสุดท้าย" *(The last house answers)*

- เป้าหมาย: **สลายเสียงสะท้อนหน้าหอแล้วส่งคำเตือนให้ใช้ถนนเส้นบน**
  *EN: Cut through the tower echo and relay the high-road warning.*
- บทพูด: **ขิม: ไม่ต้องดูเข็มหน้าปัดนะ ทวนให้ฟังหน่อยว่าเมื่อกี้บอกให้ไปทางไหน**
  *EN: Khim: Forget the needle on the meter. Which road did you hear me say?*
- ความจริงที่เปิดเผย: **'ทางเส้นบน' เสียงตอบลอยข้ามน้ำมา คราวนี้มีคนหยุดรอฟังคำตอบจริง ๆ**
  *EN: 'The high road.' Three words come back across the water. This time someone listened for the answer.*
- ไอเทม: **เสียงตอบรับจากปลายสาย** *(Confirmed reply)*
- รายละเอียด: **เก็บเส้นทางกับคำตอบไว้ในหอจดหมายเหตุได้ ส่วนเทปส่วนตัวให้เจ้าของเก็บไว้เอง**
  *EN: The archive may keep the route and the reply. The personal tape stays with its owner.*

---

## 5. เครื่อง "ปะติดปะต่อหลักฐาน" ทั้ง 4 (FIELD RECONSTRUCTION)

หลังเก็บหลักฐานครบ 2 ชิ้นในแต่ละย่าน ผู้เล่นใช้เครื่องจำลองเพื่อไล่เหตุการณ์ —
แต่ละจุดมีทางเลือกผิด (เครื่องปฏิเสธพร้อมเหตุผล) และทางแยกสุดท้าย 2 แบบ: **เผยแพร่ (signal)** กับ **เก็บรักษา (seal)**
หัวข้อจอ: `ปะติดปะต่อหลักฐาน` *(FIELD RECONSTRUCTION)* · เมื่อทำเสร็จ: `บันทึกผลแล้ว` *(Reconstruction recorded.)*

### 5.1 ตลาด — "บัญชีพับของป้ามะลิ" *(Mali's folding ledger)*

**จุดเริ่ม:**
> แถบกระดาษที่ลิ้นชักเขียนว่า รถออก → ปิดร้าน มีกระดาษอีกใบพับอยู่ใต้เหรียญเรือ
> *EN: The till strip reads BUS → shutter closed. A second sheet is still folded under the brass ferry token.*
- [ทางเลือกผิด] **เก็บตั๋วรถเป็นหลักฐานเที่ยวสุดท้าย** → ถูกปฏิเสธ: *"ตั๋วรถไม่มีชื่อผู้รับ ใต้เหรียญยังมีใบรับของอีกใบ"*
  *EN: "The bus slip has no consignee. The token is holding down a separate receipt."*
- [ทางถูก] **ยกเหรียญแล้วคลี่ใบรับของ** *(Lift the token and unfold the receipt)*

**จุดใบรับของ:**
> น้ำแข็งสามเข่ง ออกหลังรถเที่ยวสุดท้าย รอยนิ้วมือใต้รอยพับยังแห้งอยู่ ส่วนตัวอักษรในตราท่าเรือกลับด้าน
> *EN: Three ice baskets. Dispatch: AFTER THE BUS. Receipt: a dry thumbprint under a fold. The pier stamp shows its letters backwards.*
- [ย้อนกลับ] **พลิกกลับไปดูตั๋วรถ** *(Turn back to the till strip)*
- [ทางเลือกผิด] **เขียนว่า 'ไม่มีคนอยู่' ที่ริมกระดาษ** → ถูกปฏิเสธ: *"แล้วใครรับเข่งไป? ลองอ่านตราท่าเรือบนใบรับของ"*
  *EN: "Then who took receipt of the baskets? Read the second pier stamp."*
- [ทางถูก] **ยกตราทาบไฟแล้วอ่านจากด้านหลัง** *(Hold the stamp to the lamp from behind)*

**จุดตราท่าเรือ (ทางแยกสุดท้าย):**
> ท่าล่าง ป้ามะลิเทียบเหรียญเรือกับใบรับของ หลังรถเที่ยวสุดท้ายออก ที่นี่รับน้ำแข็งสามเข่ง จะเก็บหลักฐานแบบไหนดี
> *EN: LOWER LANDING. Mali matches the brass token to the receipt. Three baskets of ice were received here after the last bus. What should the village keep?*
- **ติดเฉพาะรายการรับของ ไม่ลงรอยนิ้วมือ** *(Post the delivery details, not the thumbprint)* → เผยแพร่
- **ห่อใบรับของฉบับจริงไว้ให้ป้ามะลิ** *(Wrap the stamped original for Mali)* → เก็บรักษา

### 5.2 โรงเรียน — "เครื่องอัดขยายของครูแย้ม" *(Yaem's enlarger)*

**จุดเริ่ม:**
> ในเครื่องอัดขยาย ขอบภาพที่โรงเรียนติดไว้ตัดพอดีกับแม่น้ำ แต่ฟิล์มทางขวายังยาวต่อไป
> *EN: In the enlarger the school print ends neatly at the river. The negative extends past the print on the right.*
- [ทางเลือกผิด] **หมุนปุ่มปรับความชัด** → ถูกปฏิเสธ: *"ใบหน้าชัดขึ้น แต่ปรับความชัดแค่ไหนก็ไม่เห็นส่วนที่หน้ากากกระดาษบังไว้"*
  *EN: "The visible faces sharpen. No amount of focus shows what the paper mask covers."*
- [ทางถูก] **เลื่อนหน้ากากกระดาษไปทางขวา** *(Slide the paper mask to the right)*

**จุดขอบภาพ:**
> บ้านใต้ถุนสูงสามหลังปรากฏขึ้น บนซองฟิล์มมีรูปบ้านดินสอพร้อมลายเซ็น ฝน อายุ ๙ ขวบ ข้างกันมีผังลำโพงบนแผ่นใส
> *EN: Three stilt houses appear. A pencil house on the envelope is signed FON, AGE NINE. Move the transparent speaker diagram over the strip.*
- [ย้อนกลับ] **ปิดหน้ากากเพื่อเทียบภาพติดผนัง** *(Close the mask to compare the wall print)*
- [ทางเลือกผิด] **ทาบผังกับหลังคาที่วาดดินสอ** → ถูกปฏิเสธ: *"ภาพวาดไม่มีมาตราส่วน แต่บันไดกับเสาปรากฏทั้งบนฟิล์มและในผัง"*
  *EN: "The drawing has no scale. The stairs and the mast appear on both the film and the diagram."*
- [ทางถูก] **เลื่อนให้เสาและบันไดของภาพทั้งสองตรงกัน** *(Register the mast and stairs in both layers)*

**จุดพิสูจน์ (ทางแยกสุดท้าย):**
> ลูกศรลำโพงชี้ไปคนละทางกับบ้านสามหลัง ส่วนบ้านหลังที่สี่เป็นภาพจากความทรงจำ ไม่ใช่ตำแหน่งที่สำรวจ
> *EN: Now the loudspeaker arrow points away from the three houses. The drawn fourth house is a memory, not a surveyed address.*
- **ลอกเฉพาะเขตที่เสียงไปไม่ถึง ไม่เก็บใบหน้า** *(Trace the blind patch without faces)* → เผยแพร่
- **คืนฟิล์มเต็มกรอบไว้ในซองของชั้นเรียน** *(Return the full negative to the class sleeve)* → เก็บรักษา

### 5.3 โรงสูบน้ำ — "แผงเสียงตอบของลุงฤทธิ์" *(Rit's return board)*

**จุดเริ่ม:**
> สมุดสวิตช์มีรอยติ๊กสองครั้ง แผงตั้งฟังฝั่งใกล้ เข็มกระดิกสองทีในจังหวะเดิม
> *EN: The switch log has two ticks. The return monitor is listening to NEAR. Its needle jumps twice in the same rhythm.*
- [ทางเลือกผิด] **ลงว่ายืนยันแล้วทั้งสองฝั่ง** → ถูกปฏิเสธ: *"ทั้งสองขีดมาจากฝั่งเดียว เปลี่ยนช่องรับ ไม่ใช่เพิ่มเสียงส่ง"*
  *EN: "Both ticks belong to one bank. Change the return, not the outgoing volume."*
- [ทางถูก] **หมุนตัวเลือกช่องรับไปยังฝั่งไกล** *(Turn the return selector to FAR)*

**จุดฝั่งไกล:**
> ช่องฝั่งไกลเงียบอยู่ บัตรทดสอบมี วนกลับ (เสียงสะท้อนที่เครื่อง) และ รอตอบ (เว้นช่องให้อีกฝั่งพูด)
> *EN: FAR is quiet. The test card offers LOOP (a local echo) and RETURN (leave a gap for the other end).*
- [เทียบ] **เทียบเสียงจากฝั่งใกล้** *(Compare the near-bank track)*
- [ทางลัด] **กด วนกลับ** *(Press LOOP)*
- [ทางถูก] **กด รอตอบ แล้วเว้นจังหวะ** *(Press RETURN and leave a reply gap)*

**จุดวนกลับ (เส้นตาย):**
> เสียงเคาะของตัวเองดังกลับทันทีโดยไม่มีช่วงหายใจ ช่องยืนยันฝั่งไกลยังว่าง
> *EN: Your own tap comes back without a breath between beats. The far-bank column stays blank.*
- [ถอย] **ปล่อยปุ่ม วนกลับ แล้วฟังฝั่งไกล** *(Release LOOP; listen to the far channel)*

**จุดคำตอบ (ทางแยกสุดท้าย):**
> คนอีกฝั่งตอบการทดสอบครั้งใหม่ว่า **'ตอนนี้ได้ยินแล้ว แต่คืนนั้นไม่ได้ยิน'** คำเตือนในบันทึกเดิมยังไม่มีการยืนยัน
> *EN: An operator across the water answers the new test: 'I hear you now, not then.' The earlier warning is still unconfirmed.*
- **เว้นช่องให้ตอบทุกครั้งที่ทดสอบสัญญาณ** *(Leave a gap on every public test call)* → เผยแพร่
- **เก็บช่องว่างเดิมคู่กับใบบันทึกคำตอบใหม่** *(Keep the old blank beside the new reply)* → เก็บรักษา

### 5.4 หอกระจายข่าว — "รางต่อเทปของฝน" *(Fon's splicing block)*

**จุดเริ่ม:**
> ที่ขีดชอล์กแรกมีเสียง 'อย่ากลับมา…' แล้วเทปขาด ตรงขีดที่สองมีเสียงเคาะสองที เว้น แล้วเคาะอีกที แบบที่ฝนเคาะบานเกล็ดบ้านขิม
> *EN: At the first chalk mark: 'Don't come back…' The tape breaks. Under the second mark someone taps twice, then once, the way Fon knocks on Khim's shutter.*
- [ทางเลือกผิด] **ตัดตรงช่องเงียบแรก** → ถูกปฏิเสธ: *"แบบนั้นจะทำให้ครึ่งประโยคกลายเป็นคำสั่ง ลองหาเสียงเคาะที่ตรงกันบนปลายเทป"*
  *EN: "That turns half a sentence into an order. Look for the matching knock on the loose tail."*
- [ทางถูก] **ตั้งปลายเทปตรงเสียงเคาะสามที** *(Cue the loose end at the three knocks)*

**จุดปลายเทป:**
> ตอนนี้ประโยคต่อเป็น '…ทางท่าน้ำล่างนะ' จากนั้นเสียงห้องเปลี่ยนแล้วมีเพลงกล่อมเด็ก ฝนต้องการเฉพาะคำเตือนเส้นทาง ไม่ใช่เทปของแม่
> *EN: Now the words run into '…by the lower pier.' A lullaby begins after the room tone changes. Fon wants the route warning, not her mother's tape.*
- [ทางเลือกผิด] **ใส่เพลงกล่อมเป็นหลักฐานยืนยันตัวฝน** → ถูกปฏิเสธ: *"นั่นเป็นเทปส่วนตัวคนละม้วน เสียงเคาะตรงกันแล้ว ให้เทียบเสียงห้องที่รอยต่อ"*
  *EN: "It is a separate private recording. The knock already matches; compare the room tone at the splice."*
- [ย้อนกลับ] **กรอกลับไปยังขีดแรก** *(Wind back to the first mark)*
- [ทางถูก] **ต่อเฉพาะคำเตือนก่อนเสียงห้องเปลี่ยน** *(Splice the warning up to the room change)*

**จุดมาสเตอร์ (ทางแยกสุดท้าย):**
> พอฟังเต็มประโยคก็รู้ว่าเป็นคำเตือนให้เลี่ยงท่าล่าง ไม่ใช่คำลา ขิมแยกเทปของแม่ไว้โดยไม่แตะต้อง
> *EN: Played together, the warning is about the lower pier, not a goodbye. You set her mother's reel aside, untouched.*
- **วางเสียงเตือนสั้น ๆ ไว้ที่โต๊ะฟัง** *(Put the route excerpt on the listening desk)* → เผยแพร่
- **ส่งเทปคำเตือนฉบับตัดต่อพร้อมกล่องคืนฝน** *(Give Fon the edited route reel in its case)* → เก็บรักษา

---

## 6. หลักฐานริมคลอง 7 ชิ้น (BANKSIDE EVIDENCE — เบาะแสเสริมที่ไม่บังคับ)

แต่ละชิ้นมีป้ายชื่อในโลก 3D เนื้อเรื่อง คำบรรยายเสียง และทางเลือก "ฟัง/จด/ไว้ค่อยกลับมาดู"
(การเลือก listen = เล่าด้วยความระมัดระวัง care · mark = neutral · seal = care เฉพาะชิ้นสุดท้าย)
ทางเลือก "ไว้ค่อยกลับมาดู" *(Leave it for now)* มีทุกชิ้น

### 6.1 ใบบันทึกตอบรับ / แผงรับเสียงตอบ (ack · Relay reply)

ชื่อเรื่อง: **เสียงตอบกลับมาเร็วเกินไป** *(The reply came too fast)*
> ขิมเคาะปุ่มทดสอบสองที เสียงดังกลับมาทันทีทั้งคู่ ทั้งที่สายฝั่งโน้นไม่ได้เสียบ ในสมุดคืนที่น้ำท่วมมีคนเขียนดินสอว่า 'ได้รับแล้ว'
> *EN: You tap the test button twice. Both taps come straight back, even with the far-bank cable unplugged. On the flood-night log, someone pencilled in 'Received.'*
>
> แคปชัน: **[เสียงก๊อกสองครั้งติดกัน ไม่มีจังหวะหายใจ]**
> *EN: [Two dry taps. No breath between them.]*
>
> ข้อสรุป: **เสียงตอบมาจากตัวเครื่อง ไม่ได้มาจากบ้านอีกฝั่ง**
> *EN: This is a reply from the box, not from a house.*
- เลือกฟัง: **ทดสอบอีกครั้ง** *(Run the test again)* · เลือกจด: **ทำเครื่องหมายว่ายังไม่ยืนยัน** *(Mark the reply unverified)*
- (ครั้งแรกจะมีบรรทัดเสริม: *"เข็มฝั่งใกล้ตอบแล้ว แต่ช่องตอบกลับฝั่งไกลยังว่าง"* — EN: "The near meter moved. The far-bank return slot is blank.")

### 6.2 บัญชีเรือฝั่งโน้น / บัญชีเรือกับเหรียญข้ามฟาก (far_shore · Far-bank ledger)

ชื่อเรื่อง: **ตะเกียงสามดวงอีกฝั่ง** *(Three lamps across the water)*
> รถเที่ยวสุดท้ายออกไปแล้วตอนป้ามะลิวางเหรียญนี้บนสมุด ใบรับของระบุว่าท่าล่างรับน้ำแข็งสามเข่งหลังรถออก ตรงช่องผู้รับมีรอยนิ้วมืออยู่
> *EN: The last bus had gone when Mali put this brass token on the ledger. The receipt says the lower landing took in three baskets of ice after that bus. There's a thumbprint where somebody signed for them.*
>
> แคปชัน: **[ระฆังดังจากอีกฝั่ง ตามด้วยความเงียบจากลำโพง]**
> *EN: [A bell rings across the canal. No loudspeaker follows.]*
>
> ข้อสรุป: **ใบรับของบอกว่าต้องไปดูที่ท่าไหน แต่ไม่ได้บอกว่าใครออกมาได้บ้าง**
> *EN: The receipt tells you which landing to check. It doesn't tell you who made it out.*
- เลือกฟัง: **เทียบเหรียญกับใบรับของ** *(Match the token to the receipt)* · เลือกจด: **วงชื่อท่าล่างในสมุด** *(Mark the lower landing in the ledger)*

### 6.3 ภาพหมู่ฉบับเต็ม (childhood · Full class print)

ชื่อเรื่อง: **ทางข้ามของกล้า** *(Kla's way across)*
> กล้าวาดแผ่นสะท้อนมีเลขสามแผ่นบนกระดาษเหน็บใต้ภาพหมู่ ข้างกันมีเทปที่เขาอัดตอนสอนขิมเล่นเกมไฟฉายบนสะพาน
> *EN: Kla sketched three numbered reflectors on a slip tucked under the school print. Beside it is the tape he made when he taught Khim their torch game on the bridge.*
>
> แคปชัน: **กล้า: 'สอง หนึ่ง สาม ทีนี้ตาพี่ขิมแล้ว'**
> *EN: Kla: 'Two, one, three. Now you try, P'Khim.'*
>
> ข้อสรุป: **หมุนแผ่นสะท้อนตามที่กล้าบอก: ๒ → ๑ → ๓** *(ใช้ไขปริศนาในย่านโรงเรียน)*
> *EN: Turn the reflectors in the order Kla calls them: 2 → 1 → 3.*
- เลือกฟัง: **เปิดเทปสมัยเด็ก** *(Play the childhood tape)* · เลือกจด: **จดเลขทั้งสามตัว** *(Jot the three numbers)*
- (มีบรรทัดเสริมเสมอ: *"บนไม้มีรอยเคาะสองครั้ง เว้นหนึ่งจังหวะ แล้วเคาะอีกที"* — EN: "Two knocks are marked in the wood, then a pause, then one more knock.")

### 6.4 ตะขอเรือของกล้า / ทุ่นของกล้า (kla · Kla's boat hook)

ชื่อเรื่อง: **เสียงที่เหลือ ไม่ใช่รอยเท้า** *(A voice, not a footprint)*
> กล้า น้องชายของขิม ขีดชื่อไว้บนทุ่น คนออกตามหาใช้ตะขอนี้เกี่ยวมันขึ้นมา ในใบค้นหายังลงว่า 'สูญหาย' เจอทุ่นก็ไม่ได้แปลว่าเจอกล้า
> *EN: Kla, Khim's little brother, scratched his name into the float. The search crew fished it out on this hook. Their sheet ends at 'Missing.' Finding the float wasn't finding Kla.*
>
> แคปชัน: **[กล้าเริ่มพูด เสียงเครื่องเรือกลบคำที่เหลือ]**
> *EN: [Kla starts to speak. A boat engine covers the rest.]*
>
> ข้อสรุป: **เก็บชื่อกล้าไว้ตามเดิม ยังไม่มีหลักฐานว่าเจอเขาแล้วหรือว่าเขาไม่อยู่แล้ว**
> *EN: Keep his place on the list. There's nothing here to mark him found or gone.*
- เลือกฟัง: **ฟังเทปที่ลงรายการไว้คู่กัน** *(Listen to the tape logged with it)* · เลือกจด: **เก็บสถานะว่ายังสูญหาย** *(Keep the status as missing)*

### 6.5 กล่องเครื่องมือพ่อ (father · Father's toolbox)

ชื่อเรื่อง: **รอยแก้ด้วยดินสอ** *(A correction in pencil)*
> ฝากล่องทับกระดาษไว้แผ่นหนึ่ง ขิมจำลายมือพ่อได้ 'พ่อเอาเสียงทดสอบวนกลับมาใส่ช่องตอบรับ ฝั่งโน้นยังไม่มีใครตอบ เว้นช่องนี้ไว้'
> *EN: The toolbox lid pins a note in Khim's father's handwriting: 'I put our test loop in the return column. Nobody across the water answered. Leave it blank.'*
>
> แคปชัน: **[กระดาษเกี่ยวหัวตะปู ด้านหลังถูกพับซ่อนไว้]**
> *EN: [Paper catches on a nail. The reverse is folded in.]*
>
> ข้อสรุป: **เก็บหน้าที่ลงครั้งแรกไว้คู่กับหน้าที่พ่อแก้ จะได้เห็นทั้งสองฉบับ**
> *EN: Keep the original beside his correction. The record should show both.*
- เลือกฟัง: **คลี่กระดาษที่พ่อเขียนแก้** *(Unfold the correction)* · เลือกจด: **เก็บคำแก้ไว้คู่สมุด** *(Keep the correction with the log)*
- (ถ้าเคยเห็นชิ้น "ใบบันทึกตอบรับ" แล้วจะมีบรรทัดเสริม: *"ตรารับเดิมตรงกับสายทดสอบวนกลับ"* — EN: "The old stamp matches the local test loop.")

### 6.6 เทปของฝน / กล่องเทปสองกล่อง สองป้าย (fon · Fon's tapes)

ชื่อเรื่อง: **ส่วนที่ฝนแยกไว้** *(What Fon left out)*
> กล่องหนึ่งเขียนว่า 'คำเตือนเส้นทาง' อีกกล่องมีเพียงชื่อ 'ขิม' ฝนแยกเทปของครอบครัวขิมไว้ก่อนซ่อมรอยต่อ
> *EN: One case reads ROUTE WARNING. The other simply says KHIM. Fon separated the family recording before she repaired the splice.*
>
> แคปชัน: **ฝน: 'ม้วนนี้ให้ขิมฟัง ไม่ได้แปลว่าเอาไปออกหอได้'**
> *EN: Fon: 'This one's for you to hear. That's not the same as putting it on the radio.'*
>
> ข้อสรุป: **ถ้าต้องบอกทางก็บอกเฉพาะทาง เสียงของครอบครัวไม่ต้องออกอากาศ**
> *EN: Share a route if you have to. The family voice stays off the channel.*
- เลือกฟัง: **ฟังว่าฝนยอมให้ทำอะไร** *(Hear what Fon agreed to)* · เลือกจด: **ติดป้ายแยกให้สองกล่อง** *(Label the cases separately)*

### 6.7 ชั้นบันทึกเสียง / ถาดจัดเก็บเอกสาร (recordings · Listening archive)

ชื่อเรื่อง: **เทปที่ไม่ได้อัดให้ทั้งหมู่บ้าน** *(The tape that isn't for the village)*
> ถาดแยกช่องใส่เทปคำเตือนกับเทปครอบครัว ป้าย 'เปิดให้ฟัง' มีแค่ช่องเดียว ขิมจะฟังที่โต๊ะ หรือหยุดเทปแล้วเก็บกลับบ้านก็ได้
> *EN: The archive tray has separate spaces for the road warning and the family tape. Only one has a public label. Khim can listen at the desk, or stop the reel and take it home.*
>
> แคปชัน: **[เทปหมุนอยู่ แต่ถอดสายลำโพงหอไว้แล้ว]**
> *EN: [The deck turns. The tower speaker is disconnected.]*
>
> ข้อสรุป: **หมู่บ้านต้องรู้ว่าใช้ถนนไหน ไม่จำเป็นต้องได้ยินประโยคสุดท้ายของกล้า**
> *EN: The village needs the road warning. It doesn't need Kla's last sentence.*
- เลือกฟัง: **ฟังผ่านหูฟัง** *(Listen on headphones)* · เลือกจด: **เก็บเฉพาะคำเตือนเส้นทาง** *(Keep only the public route)*
- เลือกพิเศษ (ปลดเงื่อนไขตอนจบลับ): **หยุดเทปแล้วเก็บกลับบ้าน** *(Stop the tape and take it home)* — นับเป็น care

---

## 7. เครื่องรับฝั่งไกล (ปริศนาจังหวะเคาะ — กุญแจสู่ตอนจบลับ)

เมื่อพบหลักฐานครบ 3 ชิ้นที่เกี่ยวกับสัญญาณ (far_shore, childhood, recordings) จะเปิดตัวเลือก
**"ลองตอบจากเครื่องรับส่วนตัว"** *(Answer at the private receiver)* ที่หลักฐาน recordings

หน้าจอ: **เครื่องรับฝั่งไกล** *(Far-bank receiver)*
> เครื่องนี้ไม่ต่อกับลำโพงสาธารณะ
> *EN: This receiver is not connected to the public speakers.*

ผู้เล่นป้อนจังหวะด้วยปุ่ม **เคาะ** *(Knock)* / **เว้นจังหวะ** *(Leave a beat)* แทนด้วยสัญลักษณ์ `●` และ `—`
แพทเทิร์นที่ถูกคือ **เคาะ เคาะ เว้น เคาะ** (`● ● — ●` — จังหวะเดียวกับที่ฝนเคาะบานเกล็ดและกล้าใช้เล่นไฟฉาย)
ปุ่มเสริม: **ส่งคำตอบ** *(Send the reply)* · **เริ่มจังหวะใหม่** *(Clear the pattern)* · **ถอยจากเครื่อง** *(Step away)*

- ผิด: **ฝั่งนี้ดัง แต่ฝั่งไกลไม่ตอบ** — *EN: The near speaker clicks. The far bank stays quiet.*
- ถูก: **สัญญาณตอบกลับจากอีกฝั่ง ไม่ใช่เสียงวน** — *EN: A return from the far bank. Not an echo.*

---

## 8. ตอนจบทั้งหมด

หลังผ่านคลื่นรบกวน 3 ระลอกที่ท่าน้ำปลายคลอง และฟังเทปสุดท้าย จอตัดสินใจจะถามว่า:

**"ให้ใครเล่าเรื่องคืนนี้?"** *(Who gets to tell this night?)*
> เทปส่วนตัวอยู่กับฝน ส่วนเสียงที่หมู่บ้านยินยอมให้เล่า คุณจะส่งต่ออย่างไร
> *EN: Fon keeps the private tape. How will you share the stories the village consented to tell?*
> (ถ้าได้ฟังเทปของกล้าก่อน จะนำหน้าด้วย: **กล้า: พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ** — *EN: Kla: You don’t have to come looking for me. Just make it home.*)

### 8.1 ตอนจบ "เสียงที่ไปถึง" (broadcast · A Voice That Carried)

เงื่อนไข: เลือกได้เสมอ · คำใบ้: **ให้ฝนเลือกเล่าด้วยเสียงของตัวเอง** *(Let Fon tell the story in her own voice.)*
> เช้าอาทิตย์ ฝนพูดผ่านไมค์เป็นครั้งแรก เธอเรียกชื่อท่าน้ำทีละแห่งและรอให้คนท้ายคลองยืนยันว่าได้ยิน ก่อนกดหยุด เธอขอถอดชื่อคนที่ยังไม่พร้อมออกจากเทป
> *EN: On Sunday Fon speaks first. She calls each landing, waiting for the last house to answer. Before she stops the tape, she removes the names of people not ready to be heard.*

### 8.2 ตอนจบ "ภาพที่เผื่อขอบไว้" (archive · Room at the Edges)

เงื่อนไข: เลือกได้เสมอ · คำใบ้: **ให้ชาวบ้านเลือกว่าจะเล่าเรื่องตรงไหนของรูป** *(Let each household decide what belongs in the public record.)*
> ฝนหนีบภาพเต็มกรอบไว้เหนือโต๊ะข้าวแกง ป้ามะลิวางสมุดเปล่าข้างรูป ให้คนในภาพเขียนเองว่าอยากให้ใครเห็นบ้าง บ้านท้ายคลองได้ชี้บ้านตัวเองลงในรูปเป็นครั้งแรก
> *EN: Fon hangs the uncropped print over the food counter. Mali puts a blank ledger beside it so each person can choose who sees their story. The last house points to itself on the map for the first time.*

### 8.3 ตอนจบ "สัญญาณอีกฝั่ง" (witness · The Second Frequency)

เงื่อนไข: ต้องจบย่านชุมชนครบ ≥4 แห่ง **และ** เลือกท่าที "ฟัง" กับป้ามะลิ · คำใบ้: **ส่งข้อความทดสอบผ่านเสารองและรอคำตอบ** *(Use the repaired side channels to let the other bank decide.)*
> ข้อความแรกไม่ใช่ชื่อคนหรือคำตัดสิน เป็นเพียงคำถามจากฝนว่าอีกฝั่งอยากพูดอะไร พอฝนปล่อยปุ่มพูด เสียงหนึ่งก็ตอบกลับมา พอคนนั้นพูดจบ อีกคนก็ขอพูดบ้าง ครั้งนี้หมู่บ้านไม่ได้มีแค่ไมค์เดียว
> *EN: Fon sends neither names nor a verdict, only a question: what does the far bank want to say? Fon lets go of the talk button. One voice answers; when it falls quiet, a second asks for a turn. For once the village has more than one microphone.*

### 8.4 ตอนจบ "คืนที่ปิดไว้" (silence · An Unsent Tape)

เงื่อนไข: เลือกได้เสมอ · คำใบ้: **ปิดเครื่องและคืนเทปฉบับเดียวให้ฝน** *(Power down and return the only copy to Fon.)*
> ขิมหยุดถอดเสียงทันทีที่ฝนขอและส่งม้วนต้นฉบับคืน หอกระจายข่าวปิดโดยไม่มีรายชื่อ ส่วนสมุดว่างยังอยู่ที่ร้านป้ามะลิ เผื่อวันหนึ่งเจ้าของเรื่องอยากเปิดมันเอง
> *EN: Khim stops transcribing when Fon asks and returns the only reel. The tower closes without announcing names. Mali keeps a blank ledger at the shop in case the people who lived the story wish to open it themselves.*

### 8.5 ตอนจบลับ "คำตอบสุดท้าย" (last_reply · The Last Reply) — ตอนจบที่ 5 ที่ซ่อนอยู่

เงื่อนไข: พบหลักฐานครบทั้ง 7 ชิ้น + ตอบจังหวะสัญญาณฝั่งไกลถูก + เลือกแบบ care กับเทปของฝนและชั้นบันทึกเสียง และ care อีกอย่างน้อย 2 ชิ้นจากชิ้นอื่น
คำอธิบาย: **ส่งคำเตือนเส้นทาง เก็บเสียงกล้าไว้ในเทปของครอบครัว**
*EN: Send the road warning. Leave Kla's voice in the family tape.*
> ฝั่งโน้นทวนคำเตือนให้ใช้ถนนเส้นบน ก่อนขิมจะปิดลำโพง พอกลับถึงบ้าน ขิมวางเทปของกล้าไว้ข้างโคมหน้าชาน กล้ายังสูญหาย ไฟยังเปิดรออยู่
> *EN: The other bank repeats the high-road warning before Khim switches off the speaker. At home, Khim sets Kla's tape beside the porch lamp. Kla is still missing. The light stays on.*
>
> ประโยคสุดท้ายของกล้า: **"พี่ไม่ต้องมาตามผมก็ได้ แค่กลับบ้านให้ถึงก็พอ"**

### 8.6 ภาคส่งท้ายตามย่าน (epilogue evidence — แทรกท้ายตอนจบตามการตัดสินใจของผู้เล่น)

แต่ละตอนจบมีลำดับย่านของตัวเอง (broadcast: หอ→ตลาด→สูบน้ำ→โรงเรียน / archive: โรงเรียน→สูบน้ำ→ตลาด→หอ / witness: สูบน้ำ→ตลาด→โรงเรียน→หอ / silence: ตลาด→หอ→โรงเรียน→สูบน้ำ) แล้วเล่าฉากของย่านแรกที่ผู้เล่นเคยปะติดปะต่อหลักฐานเสร็จสมบูรณ์

**ตลาด — ถ้าเลือกเผยแพร่ (signal):**
> ที่ท่าน้ำ ชาวบ้านส่งกระดาษที่พับจนยับต่อกัน ในนั้นเขียนว่า หลังรถเที่ยวสุดท้ายออก ท่าล่างรับน้ำแข็งสามเข่ง
> *EN: At the landing a creased note passes from hand to hand: three baskets of ice received at the lower landing after the last bus.*

**ตลาด — ถ้าเลือกเก็บรักษา (seal):**
> ป้ามะลิเก็บใบรับของฉบับจริงลงกล่องเหล็ก ตรงรอยพับเป็นหลังคายังแห้งอยู่
> *EN: Mali slips the original ice receipt into her tin. Its folded paper roof is still dry.*

**โรงเรียน — signal:**
> บนแผนที่สาธารณะมีรูปหลังคาสามหลังกับลูกศรหนึ่งอัน ไม่มีหน้าคน ไม่มีชื่อใคร
> *EN: Three little roofs and an arrow are chalked onto the public map. No faces, no names.*

**โรงเรียน — seal:**
> ครูแย้มเก็บฟิล์มใส่ซอง คราวนี้บนซองเขียนไว้ว่าใครขอดูได้บ้าง
> *EN: Yaem returns the negative to its sleeve. This time the label says who can ask to see it.*

**สูบน้ำ — signal:**
> หลังทดสอบแต่ละครั้ง ลุงฤทธิ์เว้นหนึ่งลมหายใจ คราวนี้ฝั่งไกลมีเวลาพูดตอบ
> *EN: Rit leaves a breath of silence after each test. The far bank has time to speak.*

**สูบน้ำ — seal:**
> ใบบันทึกสองใบวางคู่กัน ช่องว่างของคืนก่อนอยู่ข้างคำตอบที่เพิ่งเขียน ไม่มีใครเขียนทับอดีต
> *EN: Two slips stay side by side: the old empty reply and the new one in ink. Neither overwrites the other.*

**หอกระจายข่าว — signal:**
> ที่โต๊ะฟัง เสียงเตือนเส้นทางจบก่อนเพลงกล่อมของแม่จะขึ้น
> *EN: On the listening desk the route excerpt ends before the lullaby begins.*

**หอกระจายข่าว — seal:**
> ฝนวางเทปคำเตือนกับเทปของแม่ไว้คนละชั้น ทั้งสองม้วนยังอยู่กับเธอ
> *EN: Fon puts the route reel on one shelf and her mother's reel on another. Both stay in her hands.*

---

## 9. บทสนทนา NPC

### 9.1 ป้ามะลิ (ร้านค้า) — บทพูดหมุนเวียนตามความคืบหน้า (เลือก "ถามเรื่องเทป"/เข้าร้าน)

ตอนยังไม่คืนสัญญาณเลย:
> **ขิม ลองนับเข่งน้ำแข็งดูสิ หลังรถเที่ยวสุดท้ายออก ยังมีคนขนข้ามฟากอีกสามเข่ง ป้าจดไว้เอง**
> *EN: Count the ice baskets, Khim. Three went over the river after the last bus. I wrote it down.*

คืนสัญญาณ 1 จุด:
> **เห็นคราบน้ำตรงเคาน์เตอร์ไหม ห้องเรียนอยู่สูงกว่านี้ ลองถามครูแย้มดูว่าตอนนั้นเก็บอะไรไว้บ้าง**
> *EN: See the waterline on my counter? The schoolroom was higher. Ask Teacher Yaem what she kept up there.*

คืนสัญญาณ 2 จุด:
> **ในสมุดที่สถานีสูบน้ำมีช่องให้จดเสียงตอบกลับนะ ช่องว่างไม่ได้แปลว่าทุกคนหนีทัน**
> *EN: The pump log has a box for replies. Blank doesn't mean everyone got out.*

คืนสัญญาณ 3 จุด:
> **ตอนฝนมาซื้อถ่าน ชอบเคาะสองที เว้นจังหวะ แล้วเคาะอีกที ร้านเปิดอยู่ก็ยังเคาะ**
> *EN: When Fon came for batteries she knocked twice, waited, then knocked once. Even when the shop was open.*

คืนสัญญาณ 4 จุด:
> **ถ้าได้ยินคนตอบ ให้เขาทวนชื่อถนนด้วยนะ เสียงซ่าอย่างเดียวไม่นับ**
> *EN: If somebody answers, ask them which road they heard. A crackle isn't a reply.*

หลังจบเกม/ตอบสำเร็จ:
> **นั่นไง เสียงจากอีกฝั่ง ขิมช่วยตั้งกาน้ำร้อนที กว่าพวกเขาจะเดินกลับมาก็คงเหนื่อยกัน**
> *EN: There. A voice from the other bank. Put the kettle on, Khim. They have a long walk back.*

บททักทายพิเศษ (welcome):
- หลังพิสูจน์ใบรับน้ำแข็ง: **ตรานี้มาจากท่าฝั่งโน้น ขิม… ยังมีคนอยู่หลังรถเที่ยวสุดท้าย**
  *EN: That stamp came from the far landing. Khim… someone was still there after the last bus.*
- ถ้าเคยเลือกท่าที "ฟัง": **ได้ยินอะไรที่ปลายคลอง กลับมาเล่าให้ป้าฟังบ้างนะ**
  *EN: When you get back from the far bank, tell me what you heard.*
- ถ้าเคยเลือกท่าที "จดโดยไม่เอ่ยชื่อ": **เล่มนี้ป้าเว้นที่ไว้ให้แล้วนะขิม ไม่ต้องลงชื่อก็ได้**
  *EN: I left a line in the ledger for you, Khim. No name needed.*

### 9.2 คำถามเรื่องเทปของป้ามะลิ (ตั้งท่าทีการเล่าเรื่องของทั้งเกม)

เมื่อเลือก "ถามเรื่องเทป" — ป้ามะลิถาม:
> **คนที่อยู่ในเทปยังอยู่แถวนี้นะขิม ถ้าจะให้ใครฟัง ลองถามเขาก่อนดีไหมลูก**
> *EN: The people on that tape still live here, Khim. Before you play it for anyone… could you ask them?*

ตัวเลือกตอบ:
- **ผมจะไปฟังคนปลายคลองก่อน** *(I'll listen to the far bank first.)* → ท่าที "ฟัง" (ปลดตอนจบ witness)
- **ผมจะจดไว้โดยไม่เอ่ยชื่อ** *(I'll write it down without names.)*

### 9.3 ครูแย้ม (โรงเรียน)

> **รูปติดบอร์ดถูกตัดตรงขอบ ลองเปิดตู้แผนที่ในห้องเก็บเอกสารดูนะ**
> *EN: The photo on the board was cropped. Try the map drawer in the old records annex.*

### 9.4 ลุงฤทธิ์ (โรงสูบน้ำ)

> **ไฟขึ้นว่ารับแล้ว ไม่ได้แปลว่าปลายทางตอบ ฟังให้ถึงจังหวะสุดท้าย**
> *EN: That light says 'received', not 'replied'. Listen through the last beat.*

### 9.5 ฝน (หอกระจายข่าว — ปรากฏตัวหลังคืนสัญญาณหอ)

> **ถ้าจะเปิดเทปนั้น ฟังคนเดียวก่อนนะ แล้วค่อยเลือกว่าจะให้ใครได้ฟัง**
> *EN: If you play that tape, listen alone first. Then decide who else should hear it.*

(ทุกคนปิดท้ายด้วยตัวเลือก **"ไว้คุยกันใหม่"** — *EN: Take care.*)

---

## 10. สมุดเรือน้ำแข็ง (มินิเกมเทียบเอกสารของป้ามะลิ)

เมื่อขอดูใบรับน้ำแข็งจากป้ามะลิ จะเปิดโต๊ะตรวจเอกสาร 3 ใบ:

**ใบที่ 1 — แถบกระดาษหน้าร้าน (Till strip):**
- รถเที่ยวสุดท้าย — ออกแล้ว *(LAST BUS — departed)*
- ร้าน — ปิดบานไม้ *(SHOP — shutter closed)*
- ไม่มีชื่อผู้รับหรือตรารับของ *(No consignee or delivery stamp)*

**ใบที่ 2 — ใบแจ้งงดเดินเรือ (Dispatch notice):**
- ท่าบน *(UPPER LANDING)*
- เรือโดยสารเที่ยวสุดท้ายตามตาราง — งดเที่ยว *(Final scheduled passenger ferry — canceled)*
- เฉพาะเรือโดยสารตามตาราง *(Applies to scheduled passenger service)*

**ใบที่ 3 — ใบรับน้ำแข็งที่มีตราท่า (Stamped ice receipt):**
- ท่าล่าง — หลังรถออก *(LOWER LANDING — after the bus)*
- รับน้ำแข็งสามเข่ง *(Three baskets of ice received)*
- รอยนิ้วมือผู้รับแห้งอยู่ใต้รอยพับ ไม่มีรายชื่อผู้โดยสาร *(Dry receiving thumbprint; no passenger list)*

ข้อสรุปให้เลือก (ต้องทำเครื่องหมายครบ 3 ใบก่อน):
- [ถูก] **น้ำแข็งสามเข่งถึงท่าล่างหลังรถเที่ยวสุดท้ายออก** *(Three baskets of ice reached the lower landing after the last bus.)*
- [ผิด] **หลังรถเที่ยวสุดท้ายออก ไม่มีน้ำแข็งไปถึงท่าล่าง** *(No ice reached the lower landing after the last bus.)*
- [ผิด] **ใบรับของยืนยันได้ว่าผู้โดยสารคนไหนกลับถึงบ้าน** *(The receipt proves which passengers came home.)*

ถ้ายังไม่ครบ: **ทำเครื่องหมายแถบหน้าร้าน ใบแจ้งงดเดินเรือ และใบรับน้ำแข็งที่มีตรา ก่อนนำมาเทียบกัน**
*EN: Mark the till strip, the cancellation notice, and the stamped receipt before you compare them.*

เมื่อตอบถูก ป้ามะลิพูด:
> **เรือโดยสารเที่ยวสุดท้ายงด แต่หลังรถเที่ยวสุดท้ายออก ที่ท่าล่างยังมีคนรับน้ำแข็งสามเข่ง ส่วนใครกลับถึงบ้าน ป้าตอบไม่ได้**
> *EN: That last ferry was canceled. But after the last bus left, someone at the lower landing took in three baskets of ice. Who made it home? I can't tell you.*

เมื่อตอบผิดแบบแรก:
> **ท่าบนงดเรือโดยสารเที่ยวสุดท้าย แต่ใบรับของที่ท่าล่างระบุว่ารับน้ำแข็งสามเข่งหลังรถเที่ยวสุดท้ายออก**
> *EN: The upper landing canceled its last passenger ferry. The receipt at the lower landing records three baskets of ice after the last bus.*

เมื่อตอบผิดแบบสอง:
> **รอยนิ้วมือยืนยันว่ามีคนรับน้ำแข็ง แต่ในใบรับของไม่มีชื่อผู้โดยสารเลย**
> *EN: The thumbprint confirms someone took the ice. There are no passenger names on the receipt.*

ทางเลือกเก็บเอกสาร (policy):
- **คัดเฉพาะชื่อท่ากับรายการรับของ** *(Copy the landing and the delivery.)* → ป้ามะลิ: **"งั้นวงท่าล่างไว้ก็พอ รอยนิ้วมือฝากไว้กับป้านะ แค่นี้เขาก็รู้แล้วว่าควรไปดูที่ไหน"**
  *EN: "Mark the lower landing, then. Leave the thumbprint with me. That gives them somewhere to look."*
- **ฝากฉบับจริงไว้กับป้ามะลิ** *(Leave the original with Mali.)* → ป้ามะลิ: **"ป้าจะเก็บฉบับจริงไว้ในตู้ ลองวงท่าล่างในสมุดของขิมเองก็ได้ ไม่ต้องลงชื่อใคร"**
  *EN: "I'll keep the original locked away. You can mark the lower landing in your own notebook. No names."*

บันทึกลงแผนที่: **ใบรับน้ำแข็ง · ท่าล่าง** — *"เรือโดยสารเที่ยวสุดท้ายงด น้ำแข็งสามเข่งถึงท่าล่างหลังรถเที่ยวสุดท้ายออก"*
*EN: Ice receipt · Lower landing — "Last passenger ferry canceled. Three baskets of ice reached the lower landing after the last bus."*

---

## 11. หลักฐานในอาคาร (interior evidence)

**ห้องขายตั๋วเรือ (Ferry Ticket Office) — สมุดเที่ยวเรือ:**
> **เที่ยวกลับ ๒๑.๑๘ น. «มีผู้โดยสารหนึ่งคน» แต่ช่องชื่อถูกขูดออก**
> *EN: 21:18 return ferry. One passenger; the name has been scraped out.*

**ห้องเอกสารโรงเรียนเก่า (Old School Records Annex) — ลิ้นชักแผนที่:**
> **แผนที่ของฝน: เธอวงท่าน้ำล่างไว้ แล้วเขียนว่า «ไม่ใช่ท่าหลัก»**
> *EN: Fon circled the lower pier on this map: 'Not the main landing.'*

---

## 12. บทบาท (เลือกตอนเริ่มเกม — แต่ละบทมีลอร์เชื่อมเนื้อเรื่อง)

**วิศวกรสัญญาณ (Signal Engineer)** — คู่เครื่องอัดเทป
> ลอร์: **เสียงตอบที่กลับมาเร็วเกินไปอาจยังไม่เคยข้ามคลอง ฟังช่องรับกลับก่อนเชื่อสิ่งที่เขียนในสมุด**
> *EN: A reply that comes too quickly might never have crossed the canal. Listen to the return before you trust the log.*
- รายละเอียด: *"จูนเครื่องอัดเทปให้ส่งคลื่นได้ไกลขึ้นและใช้พลังน้อยลง เหมาะกับเงาทีละตัว"* · ความสามารถ: **จูนตัวกรอง** (Filter tuning)

**ช่างภาพ (Photographer)** — คู่ตะเกียงกระจก
> ลอร์: **รูปที่ติดประกาศถูกตัดพอดีขอบน้ำ คุณจึงรู้ว่าบางครั้งเรื่องสำคัญอยู่นอกกรอบ**
> *EN: The official print stopped at the waterline. You learned to look past the edge of the frame.*
- รายละเอียด: *"เล็งตะเกียงกระจกเพื่อส่งแสงวาบได้ไกลขึ้น ถอยให้มีระยะก่อนจัดแนวแสงแต่ละครั้ง"* · ความสามารถ: **เปิดหน้ากล้องนาน** (Long exposure)

**ช่างกล (Mechanic)** — คู่ระฆังมรสุม
> ลอร์: **ช่างโรงสูบสอนให้คุณฟังว่าอะไรเปลี่ยนไปเมื่อเครื่องเริ่มสั่น คืนนี้ถึงตาคุณยืนรับมือกับมัน**
> *EN: The pump crew taught you to hear what changed when a machine started rattling. Tonight it is your turn to hold the line.*
- รายละเอียด: *"เสริมระฆังมรสุมให้กวาดเงาใกล้ ๆ ได้สูงสุดห้าตัว รับแรงกระแทกได้มากขึ้นแต่เดินช้าลง"* · ความสามารถ: **เสริมระฆัง** (Reinforced bell)

**ผู้สำรวจลำน้ำ (River Scout)** — คู่กระสวยหยก
> ลอร์: **พอถนนจมน้ำ คุณจำไว้ว่าคนยังไปถึงท่าน้ำไหนได้บ้าง**
> *EN: When a road vanished under water, you kept track of the landings people could still reach.*
- รายละเอียด: *"ปล่อยคลื่นด้วยกระสวยหยกได้ถี่และใช้พลังน้อยลง เหมาะกับพุ่งหลบแล้วสู้ระหว่างเคลื่อนที่"* · ความสามารถ: **ปล่อยคลื่นฉับไว** (Quick cast)

---

## 13. จุดสำรวจย่อย 20 แห่ง (งานชุมชนแบ่งตาม 4 ย่าน — ชื่อและเป้าหมาย)

**ฝั่งตลาด:**
| จุด | ชื่อไทย | เป้าหมาย |
|---|---|---|
| icehouse | โรงน้ำแข็ง | เปิดคอยล์ หมุนวาล์ว แล้วปล่อยน้ำแข็ง (คอยล์เย็น/วาล์วน้ำ/รางน้ำแข็ง) |
| looms | ลานกี่ทอผ้า | เก็บกระสวยสามสีจากราวผ้า (กระสวยคราม/ครั่ง/เหลือง) |
| kiln | เตาเผาโอ่ง | ยืนคุมลานเผาจนโอ่งเย็นลง |
| weighhouse | โรงชั่งข้าว | ตั้งศูนย์ชั่ง วางตุ้ม แล้วพิมพ์ใบชั่ง |
| shadow | โรงหนังตะลุง | สลายเงากระดาษให้หมดก่อนเปิดม่าน |

**ฝั่งโรงเรียน:**
| จุด | ชื่อไทย | เป้าหมาย |
|---|---|---|
| rainlab | สวนวัดฝน | อ่านมาตรวัดฝนเมื่อวาน ย่ำรุ่ง และช่วงพายุ |
| observatory | หอดูดาวหลังคาสังกะสี | ตั้งมุม หมุนเลนส์ แล้วเปิดช่องตา |
| botany | เรือนกล้วยไม้ | คุมแปลงพ่นหมอกจนกิ่งชำได้รับน้ำ |
| typeset | โรงพิมพ์ตัวเรียง | ตามเก็บบล็อกตัวพิมพ์ที่เหลือสามชิ้น (บล็อกอากาศ/เรือ/น้ำหลาก) |
| masks | โรงหน้ากาก | สลายกลุ่มเงาที่เข้ายึดโรงหน้ากาก |

**ฝั่งโรงสูบน้ำ:**
| จุด | ชื่อไทย | เป้าหมาย |
|---|---|---|
| sluice | ประตูน้ำสามบาน | เปิดทางน้ำเข้า ปรับระดับ แล้วเปิดทางน้ำออก |
| pots | ลานสานลอบ | หาแผ่นป้ายลอบสามใบในลานเครื่องจักสาน (ป้ายน้ำตื้น/ป่าโกงกาง/น้ำลึก) |
| paddy | ยุ้งเมล็ดพันธุ์ | เฝ้าลานเมล็ดพันธุ์จนตราผนึกแห้ง |
| mill | โรงสีริมน้ำ | ปลดเพลา คล้องสายพาน แล้วเปิดกรวยข้าว |
| boatyard | อู่เรือหางยาว | สลายสัญญาณรบกวนที่ติดใต้ท้องเรือ |

**ฝั่งหอกระจายข่าว:**
| จุด | ชื่อไทย | เป้าหมาย |
|---|---|---|
| kites | ลานว่าวรับลม | เก็บธงบอกลมสามผืนจากรอกว่าว (ธงตะวันออก/ตะวันตก/พายุ) |
| battery | โรงแบตเตอรี่ | ตัดวงจร ใส่เซลล์ แล้วต่อสายส่ง |
| gong | ศาลาฆ้องฝน | คุมลานกังวานให้เสียงฆ้องดังจนจบ |
| relay | ลานม้วนสายสัญญาณ | เก็บปลายสายจากม้วนสายทั้งสาม (สายทองแดง/สายกลับ/สายถักดิน) |
| antenna | ลานจานฟังพายุ | สลายเงาของคลื่นสุดท้ายในลานจานรับสัญญาณ |

พื้นที่หลัก: ศาลาริมทาง (hub) · ตลาดริมน้ำ · โรงเรียนเก่า · โรงสูบน้ำ · หอกระจายข่าว · ท่าน้ำปลายคลอง (finale)

---

## 14. ข้อความแจ้งเตือนที่เล่าเรื่องระหว่างเล่น (toasts/objectives)

**เริ่มเกม:**
> **เทปของฝนชี้ไปสี่จุด เปิดแผนที่ด้วย M** — *EN: Fon's tape points to four sites. Open the map with M.*

**เมื่อตรวจหลักฐานไม่ครบ/เงาขวาง:**
> เก็บหลักฐานสองชิ้นรอบ ๆ ก่อน — *EN: Collect both nearby clues first*
> สัญญาณถูกรบกวน สลายเงาที่เหลือก่อน — *EN: Clear the remaining echoes to restore the signal*

**ตลาด (หลังจุดตะเกียงเรือ):**
> เปิดเสียงตอบจากท่าล่างแล้ว ป้องกันจุดรับสัญญาณ — *EN: Lower pier answering. Defend its receiver.*

**โรงเรียน (ปริศนาสองหน้าเทป):**
> ด้านเอเข้าที่แล้ว ส่งคลื่นใส่เครื่อง (F) เพื่อฟังด้านบี — *EN: Side A aligned. Pulse the machine (F) to play Side B.*
> ทั้งสองหน้าประกบกันแล้ว — *EN: The two sides line up*

**สูบน้ำ:**
> รอให้พลังเทปกลับมาถึง 60 ก่อน — *EN: Recharge to 60 signal before syncing the pump*
> เปิดเครื่องสูบแล้ว คลื่นรบกวนกำลังเข้ามา — *EN: Pump tuned. Interference is inbound.*

**หอกระจายข่าว:**
> เปิดไมค์แล้ว ป้องกันจนได้ยินเสียงตอบ — *EN: Mic live. Hold it until a reply comes through.*

**ทุกครั้งที่คืนสัญญาณ:** `คืนสัญญาณแล้ว: <ชื่อจุด>` — *EN: Signal restored*
ครบ 3 จุด: **ปลดล็อกกระสวยหยก กด 4** — *EN: Jade Spool unlocked · Press 4*

**ตอนจบที่ท่าน้ำปลายคลอง:**
> ปลายคลองยังเงียบ คืนสัญญาณให้ครบ 4 จุดก่อน — *EN: Restore all four sites before opening the canal relay*
> คลื่นรบกวนระลอก x/3 — *EN: Interference wave x/3*
> ฟังเทปสุดท้ายที่เครื่องรับท่าน้ำ — *EN: Play the last tape at the landing receiver*

**เป้าหมายกลาง:** `คืนสัญญาณหมู่บ้าน x/4` — *EN: Restore village signals x/4*
ขั้นย่อย: `สลายเงาที่รบกวนสัญญาณ` / `สำรวจหลักฐาน x/2` / `ตรวจหลักฐานที่เครื่องรับ` / `ส่งคลื่นใส่เครื่องรับเพื่อฟังด้านบี` / `กลับไปเปิดเครื่องรับ`

**ตาย (จอ "คลื่นดับ" / Signal lost):**
> เศษเทปที่เก็บไว้ใช้ข้ามคืนได้ — *EN: Banked fragments carry over to the next night*

---

## 15. คำบรรยายเสียง (sound captions — ขึ้นหน้าจอตามเหตุการณ์)

- ฝนตกกลางแจ้ง / ฝนกระทบหลังคาสังกะสี *(Rain falls outside / patters on tin)*
- น้ำคลองกระทบไม้ท่าน้ำ *(Canal water laps at the landing)*
- เสียงก้าวบนกรวดเปียก / ไม้ลั่นใต้ฝ่าเท้า / เสียงเท้าบนโคลน *(footsteps)*
- เสียงกบจากคูน้ำ *(Frogs call from the canal)*
- คลื่นสะท้อนจากอุปกรณ์ *(Resonance pulses)*
- เสียงเทปบิดเบี้ยว *(Tape distortion snarls — เงาศัตรู)*
- คลิก… พบชิ้นส่วนเทป *(Click… tape fragment found)*
- เครื่องรับสัญญาณติดขึ้น *(The receiver comes alive)*
- เสียงสะท้อนจากหอกระจายข่าว *(A reply echoes from the radio tower)*
- เทปเริ่มหมุน เสียงซ่าเบา ๆ *(The cassette turns; faint hiss)*
- เสียงสวิตช์คลิก *(A switch clicks)*
- เครื่องยิงคลื่นสั้น / คลื่นกระทบเป้าหมาย *(pulse cast/hit)*
- เสียงครูดอยู่ใกล้ ๆ *(Something scrapes nearby)*
- สลักสับตำแหน่ง / แบตเตอรี่เข้าล็อก *(gear/battery)*
- ดนตรีค่อย ๆ คลี่คลาย *(The score softens into dawn — ตอนจบ)*
- เครื่องส่งเสียงเตือนสั้น ๆ *(A short warning chirp)*
- เสียงลมพุ่งผ่าน *(A rush of wind — dash)*
- บอส: แผ่นเหล็กคราง · เข้ากลางวง / เหล็กขูดลาก · ออกจากแนวพุ่ง / เครื่องส่งชะงัก · มีช่องให้โจมตี *(boss cues)*

---

## 16. ป้ายและตัวหนังสือในโลกเกม

- `ห้องทะเบียน` — ป้ายหน้าอาคาร (registry room)
- `ปลาแม่น้ำ` — ป้ายร้านในตลาด (river fish)
- `ระดับน้ำหน้าฝน` — ป้ายระดับน้ำก่อนฤดูฝน
- `ตั๋วเรือท่าล่าง` — ป้ายห้องขายตั๋ว (lower landing ferry tickets)
- `สูบน้ำ ๒` — ป้ายโรงสูบน้ำ (pump house no. 2)
- `FIELD · C-04` — ตัวพิมพ์บนเครื่องมือภาคสนาม
- ใบรับของในคัตซีนตลาดมีตัวเลข `2547` (ปี พ.ศ.), `03`, `FERRY`, `04` และเหรียญเรือเลข `๒`
- เครื่องอัดในคัตซีนเขียนฉลากตามม้วน: `ฝน / หน้าเอ`, `กล้า / หน้าบี`, `ถึงกล้า / บี`

---

## 17. ข้อความหน้าจอหลักและอื่นที่เกี่ยวกับเนื้อเรื่อง

**หน้าชื่อเกม:**
> บ้านท่าขีด · พ.ศ. ๒๕๔๗ *(Ban Tha Khit · 2004)*
> เสียงในพายุเรียกชื่อคุณ — *EN: A voice in the storm knows your name.*
> เทป ๐๑ / เรือเที่ยวสุดท้าย — *EN: TAPE 01 / THE LAST FERRY*

**เตือนเริ่มใหม่ทับเซฟ:**
> เริ่มใหม่แทนจุดบันทึกเดิมไหม — *EN: Replace your checkpoint?*
> ความคืบหน้าและหลักฐานที่พบในการสำรวจครั้งนี้จะหายไป — *EN: This expedition and its evidence will be lost.*

**จอจบเกม (END OF RECORDING):**
> เสียงตอบจากรุ่งอรุณ — *EN: The dawn answers* (ถ้าจบเกม) / สัญญาณขาดหาย — *EN: The signal went dark* (ถ้าตาย)
> ปุ่ม: โรงเก็บเทปข้ามคืน (Legacy workshop) · เริ่มการสำรวจครั้งใหม่ · หน้าหลัก

**แผนที่ภาคสนาม:** `สมุดสำรวจน้ำหลาก / พ.ศ. ๒๕๔๗` · `ผังชุมชนริมน้ำ / ๒๕๔๗` — *EN: FLOOD SURVEY / 2004 · The river / Village survey*

**ของในร้านป้ามะลิ:** น้ำขิงร้อน (Ginger broth) · ถ่านไฟฉายสำรอง (Spare dry cells) · ระฆังมรสุม (Storm Bell) · ตะเกียงกระจก (Mirror Lantern) · กระสวยหยก (Jade Spool)

**สมุมุติฐานตามเนื้อเรื่อง (ไม่ใช่ข้อความในเกม):** "เงาที่รบกวนสัญญาณ" ในเกมคือเสียงสะท้อนที่บิดเบี้ยวจากเทป — ตาม README: *"The recorder's fictional pulse disrupts nonhuman spectral echoes."* — ไม่มีบทพูดของเงาในเกม

---

*สิ้นสุดการรวบรวม — ครอบคลุม: คัตซีน 7 ฉาก, ภารกิจหลัก 5 ช่วง, เครื่องปะติดปะต่อหลักฐาน 4 เครื่อง, หลักฐานริมคลอง 7 ชิ้น, ปริศนาสัญญาณ, ตอนจบ 5 แบบ+ภาคส่งท้าย 8 ฉาก, บทสนทนา NPC ทั้งหมด, เอกสารในเกม, การ์ตูนความทรงจำ 4 ตอน, ลอร์บทบาท 4 บท, จุดสำรวจ 20 แห่ง, แคปชันเสียง และตัวหนังสือในโลก*
