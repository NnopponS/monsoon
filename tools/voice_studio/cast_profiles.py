"""Character vocal cast profiles for MONSOON Voice Studio.

Maps all 44 canonical speakers from src/dialogue_db.gd to:
- Authentic native Thai neural voices (th-TH-NiwatNeural / google-th-female)
- Diverse English neural voices (18+ distinct voices across US/GB/AU/SG/PH)
- Praat vocal-tract formant & pitch sculpting (realistic human bounds)
- Per-character Pedalboard EQ/grit tone shaping
"""
from __future__ import annotations

from dataclasses import dataclass


@dataclass(frozen=True)
class VoiceProfile:
    char_id: str
    speaker_th: str
    gender: str  # "M", "F", "C" (child), "G" (ghost)
    th_voice: str
    en_voice: str
    formant: float        # TH Praat formant shift ratio [0.93, 1.14]
    pitch_mul: float      # TH Praat median pitch multiplier [0.90, 1.16]
    rate: int             # Base Edge-TTS speaking rate delta (%)
    en_formant: float     # Subtle EN formant shift [0.95, 1.06]
    en_pitch_mul: float   # Subtle EN pitch multiplier [0.92, 1.08]
    low_db: float = 0.0   # 200 Hz low shelf
    mid_hz: float = 2400.0
    mid_db: float = 0.0   # Presence peak
    air_db: float = 0.0   # 5500 Hz high shelf
    grit: float = 0.0     # Gentle warm saturation (0..1.2 dB)
    is_ghost: bool = False


PROFILES: dict[str, VoiceProfile] = {
    # --- Core 4 Party ---
    "ต้น": VoiceProfile("ton", "ต้น", "M", "th-TH-NiwatNeural", "en-US-AndrewNeural",
        formant=0.98, pitch_mul=0.97, rate=-2, en_formant=1.00, en_pitch_mul=0.99,
        low_db=1.5, mid_hz=2800, mid_db=1.2, air_db=0.5, grit=0.0),
    "อ้อม": VoiceProfile("aom", "อ้อม", "F", "google-th-female", "en-US-AvaNeural",
        formant=0.97, pitch_mul=0.94, rate=-4, en_formant=0.99, en_pitch_mul=0.98,
        low_db=1.5, mid_hz=2400, mid_db=0.5, air_db=-0.8, grit=0.0),
    "ขิม": VoiceProfile("khim", "ขิม", "F", "google-th-female", "en-US-AriaNeural",
        formant=1.02, pitch_mul=1.03, rate=3, en_formant=1.01, en_pitch_mul=1.02,
        low_db=-0.5, mid_hz=3200, mid_db=2.0, air_db=1.0, grit=0.0),
    "เอก": VoiceProfile("ek", "เอก", "M", "th-TH-NiwatNeural", "en-US-BrianNeural",
        formant=1.03, pitch_mul=1.06, rate=1, en_formant=1.02, en_pitch_mul=1.03,
        low_db=-0.8, mid_hz=2200, mid_db=1.4, air_db=0.5, grit=0.0),

    # --- Key Story Cast ---
    "ฝน": VoiceProfile("fon", "ฝน", "F", "google-th-female", "en-US-EmmaNeural",
        formant=1.06, pitch_mul=1.08, rate=2, en_formant=1.02, en_pitch_mul=1.03,
        low_db=0.0, mid_hz=3000, mid_db=1.5, air_db=1.2, grit=0.0),
    "กล้า": VoiceProfile("kla", "กล้า", "M", "th-TH-NiwatNeural", "en-SG-WayneNeural",
        formant=1.06, pitch_mul=1.10, rate=4, en_formant=1.04, en_pitch_mul=1.06,
        low_db=-1.0, mid_hz=2900, mid_db=1.5, air_db=1.0, grit=0.0),
    "เสก": VoiceProfile("sek", "เสก", "M", "th-TH-NiwatNeural", "en-US-RogerNeural",
        formant=0.93, pitch_mul=0.92, rate=4, en_formant=0.98, en_pitch_mul=0.98,
        low_db=2.0, mid_hz=1800, mid_db=1.5, air_db=0.0, grit=1.2),
    "ป้ามะลิ": VoiceProfile("mali", "ป้ามะลิ", "F", "google-th-female", "en-SG-LunaNeural",
        formant=0.93, pitch_mul=0.90, rate=-8, en_formant=0.96, en_pitch_mul=0.95,
        low_db=2.0, mid_hz=2000, mid_db=0.8, air_db=-1.2, grit=0.0),
    "ลุงฤทธิ์": VoiceProfile("rit", "ลุงฤทธิ์", "M", "th-TH-NiwatNeural", "en-US-ChristopherNeural",
        formant=0.93, pitch_mul=0.90, rate=-6, en_formant=0.96, en_pitch_mul=0.94,
        low_db=3.0, mid_hz=1500, mid_db=1.5, air_db=-1.0, grit=1.2),
    "แม่ชื่น": VoiceProfile("chuen", "แม่ชื่น", "F", "google-th-female", "en-PH-RosaNeural",
        formant=0.93, pitch_mul=0.90, rate=-7, en_formant=0.97, en_pitch_mul=0.96,
        low_db=1.8, mid_hz=2200, mid_db=0.6, air_db=-1.0, grit=0.0),
    "ครูแย้ม": VoiceProfile("yaem", "ครูแย้ม", "F", "google-th-female", "en-AU-NatashaNeural",
        formant=0.93, pitch_mul=0.90, rate=-10, en_formant=0.96, en_pitch_mul=0.95,
        low_db=1.5, mid_hz=2500, mid_db=1.0, air_db=-0.8, grit=0.0),
    "พ่อครูเพ็ง": VoiceProfile("pheng", "พ่อครูเพ็ง", "M", "th-TH-NiwatNeural", "en-GB-OliverNeural",
        formant=0.93, pitch_mul=0.90, rate=-13, en_formant=0.95, en_pitch_mul=0.92,
        low_db=3.2, mid_hz=1400, mid_db=1.2, air_db=-1.5, grit=1.2),
    "สมพร": VoiceProfile("somphon", "สมพร", "M", "th-TH-NiwatNeural", "en-US-GuyNeural",
        formant=0.93, pitch_mul=0.90, rate=-4, en_formant=0.97, en_pitch_mul=0.96,
        low_db=2.2, mid_hz=2100, mid_db=1.0, air_db=-0.5, grit=0.0),
    "ผู้ใหญ่จวบ": VoiceProfile("chuap", "ผู้ใหญ่จวบ", "M", "th-TH-NiwatNeural", "en-US-EricNeural",
        formant=0.93, pitch_mul=0.90, rate=-2, en_formant=0.96, en_pitch_mul=0.95,
        low_db=2.8, mid_hz=1700, mid_db=1.8, air_db=-0.5, grit=1.2),
    "เสี่ยเดช": VoiceProfile("det", "เสี่ยเดช", "M", "th-TH-NiwatNeural", "en-US-SteffanNeural",
        formant=0.93, pitch_mul=0.90, rate=2, en_formant=0.96, en_pitch_mul=0.93,
        low_db=3.0, mid_hz=1900, mid_db=2.2, air_db=0.0, grit=1.2),
    "นพ": VoiceProfile("nop", "นพ", "M", "th-TH-NiwatNeural", "en-PH-JamesNeural",
        formant=1.05, pitch_mul=1.10, rate=5, en_formant=1.03, en_pitch_mul=1.04,
        low_db=-1.0, mid_hz=2700, mid_db=1.2, air_db=0.8, grit=0.0),
    "ผู้ดูแลศาลา": VoiceProfile("caretaker", "ผู้ดูแลศาลา", "M", "th-TH-NiwatNeural", "en-AU-WilliamMultilingualNeural",
        formant=0.93, pitch_mul=0.90, rate=-8, en_formant=0.97, en_pitch_mul=0.96,
        low_db=2.0, mid_hz=1800, mid_db=0.8, air_db=-1.0, grit=1.0),

    # --- Elders & Supporting Villagers (Male) ---
    "ลุงขวัญ": VoiceProfile("kwan", "ลุงขวัญ", "M", "th-TH-NiwatNeural", "en-US-ChristopherNeural",
        formant=0.93, pitch_mul=0.90, rate=-9, en_formant=0.96, en_pitch_mul=0.94,
        low_db=2.6, mid_hz=1600, mid_db=1.0, air_db=-1.0, grit=1.2),
    "ลุงแป้น": VoiceProfile("paen", "ลุงแป้น", "M", "th-TH-NiwatNeural", "en-US-EricNeural",
        formant=0.93, pitch_mul=0.90, rate=-7, en_formant=0.97, en_pitch_mul=0.95,
        low_db=2.2, mid_hz=1750, mid_db=1.1, air_db=-0.8, grit=1.2),
    "นายทวี": VoiceProfile("thawi", "นายทวี", "M", "th-TH-NiwatNeural", "en-GB-OliverNeural",
        formant=0.93, pitch_mul=0.90, rate=-5, en_formant=0.98, en_pitch_mul=0.97,
        low_db=1.6, mid_hz=2000, mid_db=1.0, air_db=-0.4, grit=0.0),
    "เจ้าของโรงสี": VoiceProfile("mill_owner", "เจ้าของโรงสี", "M", "th-TH-NiwatNeural", "en-US-GuyNeural",
        formant=0.93, pitch_mul=0.90, rate=-3, en_formant=0.97, en_pitch_mul=0.95,
        low_db=2.2, mid_hz=1900, mid_db=1.4, air_db=-0.5, grit=1.2),
    "ช่างเฉลิม": VoiceProfile("chaloem", "ช่างเฉลิม", "M", "th-TH-NiwatNeural", "en-AU-WilliamMultilingualNeural",
        formant=0.94, pitch_mul=0.93, rate=-4, en_formant=0.99, en_pitch_mul=0.98,
        low_db=1.8, mid_hz=2100, mid_db=1.0, air_db=-0.4, grit=1.0),
    "คนขับ": VoiceProfile("driver", "คนขับ", "M", "th-TH-NiwatNeural", "en-US-RogerNeural",
        formant=0.96, pitch_mul=0.95, rate=3, en_formant=1.00, en_pitch_mul=0.99,
        low_db=1.2, mid_hz=2200, mid_db=1.3, air_db=0.0, grit=1.2),
    "พี่เพชร": VoiceProfile("phet", "พี่เพชร", "M", "th-TH-NiwatNeural", "en-US-BrianNeural",
        formant=0.95, pitch_mul=0.94, rate=-2, en_formant=0.99, en_pitch_mul=0.98,
        low_db=1.5, mid_hz=2350, mid_db=1.2, air_db=0.2, grit=0.0),
    "เจ้าของบ้าน": VoiceProfile("homeowner", "เจ้าของบ้าน", "M", "th-TH-NiwatNeural", "en-PH-JamesNeural",
        formant=0.97, pitch_mul=0.96, rate=-3, en_formant=1.00, en_pitch_mul=0.99,
        low_db=1.0, mid_hz=2200, mid_db=0.8, air_db=-0.2, grit=0.0),
    "คนงาน": VoiceProfile("worker", "คนงาน", "M", "th-TH-NiwatNeural", "en-US-GuyNeural",
        formant=1.01, pitch_mul=1.04, rate=4, en_formant=1.01, en_pitch_mul=1.02,
        low_db=0.2, mid_hz=2500, mid_db=1.4, air_db=0.4, grit=0.0),
    "คนเฝ้าสาย": VoiceProfile("lookout", "คนเฝ้าสาย", "M", "th-TH-NiwatNeural", "en-PH-JamesNeural",
        formant=1.04, pitch_mul=1.09, rate=2, en_formant=1.02, en_pitch_mul=1.03,
        low_db=-0.4, mid_hz=2600, mid_db=1.3, air_db=0.6, grit=0.0),
    "เจ้าหน้าที่ไปรษณีย์": VoiceProfile("postal", "เจ้าหน้าที่ไปรษณีย์", "M", "th-TH-NiwatNeural", "en-US-EricNeural",
        formant=0.99, pitch_mul=1.00, rate=1, en_formant=1.00, en_pitch_mul=1.00,
        low_db=0.5, mid_hz=2400, mid_db=1.0, air_db=0.3, grit=0.0),
    "ชาวบ้าน": VoiceProfile("villager", "ชาวบ้าน", "M", "th-TH-NiwatNeural", "en-US-RogerNeural",
        formant=1.00, pitch_mul=1.01, rate=0, en_formant=1.00, en_pitch_mul=1.00,
        low_db=0.6, mid_hz=2300, mid_db=1.0, air_db=0.0, grit=0.0),
    "เสียงชาวบ้าน": VoiceProfile("villager_voice", "เสียงชาวบ้าน", "M", "th-TH-NiwatNeural", "en-AU-WilliamMultilingualNeural",
        formant=1.02, pitch_mul=1.03, rate=2, en_formant=1.01, en_pitch_mul=1.01,
        low_db=0.2, mid_hz=2400, mid_db=1.2, air_db=0.2, grit=0.0),
    "Bot": VoiceProfile("bot", "Bot", "M", "th-TH-NiwatNeural", "en-US-BrianNeural",
        formant=0.96, pitch_mul=0.96, rate=-1, en_formant=0.99, en_pitch_mul=0.98,
        low_db=1.0, mid_hz=2600, mid_db=1.0, air_db=0.4, grit=0.0),

    # --- Elders & Supporting Villagers (Female) ---
    "ยายประนอม": VoiceProfile("pranom", "ยายประนอม", "F", "google-th-female", "en-PH-RosaNeural",
        formant=0.93, pitch_mul=0.90, rate=-12, en_formant=0.95, en_pitch_mul=0.93,
        low_db=2.2, mid_hz=1850, mid_db=0.8, air_db=-1.6, grit=0.0),
    "ป้าสาย": VoiceProfile("sai", "ป้าสาย", "F", "google-th-female", "en-SG-LunaNeural",
        formant=0.93, pitch_mul=0.90, rate=-9, en_formant=0.96, en_pitch_mul=0.94,
        low_db=1.8, mid_hz=2100, mid_db=0.9, air_db=-1.0, grit=0.0),
    "แม่คำแก้ว": VoiceProfile("kamkaew", "แม่คำแก้ว", "F", "google-th-female", "en-GB-HollieNeural",
        formant=0.94, pitch_mul=0.90, rate=-11, en_formant=0.97, en_pitch_mul=0.96,
        low_db=1.8, mid_hz=2200, mid_db=0.5, air_db=-0.8, grit=0.0),
    "ชาวบ้านหญิง": VoiceProfile("villager_woman", "ชาวบ้านหญิง", "F", "google-th-female", "en-US-JennyNeural",
        formant=1.00, pitch_mul=1.00, rate=2, en_formant=1.00, en_pitch_mul=1.00,
        low_db=0.2, mid_hz=2600, mid_db=1.2, air_db=0.4, grit=0.0),
    "เสียงหญิง": VoiceProfile("female_voice", "เสียงหญิง", "F", "google-th-female", "en-US-MichelleNeural",
        formant=0.98, pitch_mul=0.96, rate=-5, en_formant=0.99, en_pitch_mul=0.98,
        low_db=0.8, mid_hz=2500, mid_db=1.0, air_db=-0.4, grit=0.0),

    # --- Children (Distinct bright human vocal tracts) ---
    "เด็กชายโอ๊ต": VoiceProfile("ot", "เด็กชายโอ๊ต", "C", "google-th-female", "en-US-AnaNeural",
        formant=1.14, pitch_mul=1.16, rate=5, en_formant=1.04, en_pitch_mul=1.04,
        low_db=-2.0, mid_hz=3100, mid_db=1.5, air_db=1.2, grit=0.0),
    "เด็กนักเรียน": VoiceProfile("student", "เด็กนักเรียน", "C", "google-th-female", "en-US-AnaNeural",
        formant=1.14, pitch_mul=1.16, rate=3, en_formant=1.03, en_pitch_mul=1.02,
        low_db=-1.6, mid_hz=3000, mid_db=1.4, air_db=1.0, grit=0.0),
    "เด็กชาย": VoiceProfile("boy", "เด็กชาย", "C", "google-th-female", "en-US-AnaNeural",
        formant=1.14, pitch_mul=1.16, rate=7, en_formant=1.05, en_pitch_mul=1.06,
        low_db=-2.2, mid_hz=3200, mid_db=1.8, air_db=1.4, grit=0.0),
    "เสียงเด็ก": VoiceProfile("child_voice", "เสียงเด็ก", "C", "google-th-female", "en-US-AnaNeural",
        formant=1.14, pitch_mul=1.16, rate=-2, en_formant=1.05, en_pitch_mul=1.05,
        low_db=-2.0, mid_hz=3000, mid_db=1.0, air_db=1.2, grit=0.0),
    "แป้ง": VoiceProfile("paeng", "แป้ง", "C", "google-th-female", "en-US-AnaNeural",
        formant=1.14, pitch_mul=1.16, rate=2, en_formant=1.04, en_pitch_mul=1.03,
        low_db=-1.8, mid_hz=3100, mid_db=1.2, air_db=1.0, grit=0.0),

    # --- Ghosts / Apparitions ---
    "เสียงผีชาย": VoiceProfile("male_ghost", "เสียงผีชาย", "G", "th-TH-NiwatNeural", "en-GB-OliverNeural",
        formant=0.93, pitch_mul=0.90, rate=-20, en_formant=0.95, en_pitch_mul=0.92,
        low_db=2.8, mid_hz=1200, mid_db=1.5, air_db=-1.8, grit=1.2, is_ghost=True),
    "เสียงผีผู้หญิง": VoiceProfile("female_ghost", "เสียงผีผู้หญิง", "G", "google-th-female", "en-US-MichelleNeural",
        formant=0.95, pitch_mul=0.92, rate=-20, en_formant=0.96, en_pitch_mul=0.94,
        low_db=1.5, mid_hz=1600, mid_db=1.5, air_db=-1.0, grit=0.0, is_ghost=True),
    "เสียงผี": VoiceProfile("ghost_voice", "เสียงผี", "G", "th-TH-NiwatNeural", "en-US-SteffanNeural",
        formant=0.93, pitch_mul=0.90, rate=-20, en_formant=0.95, en_pitch_mul=0.92,
        low_db=2.5, mid_hz=1300, mid_db=1.8, air_db=-1.6, grit=1.0, is_ghost=True),
}

DEFAULT_PROFILE = PROFILES["ต้น"]


def get_profile(speaker: str) -> VoiceProfile:
    return PROFILES.get(speaker.strip(), DEFAULT_PROFILE)
