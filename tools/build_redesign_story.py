#!/usr/bin/env python3
"""Generate embedded redesign story data from canonical TH script files."""
from pathlib import Path
import json,re
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'tools/MONSOON_REDESIGN_FINAL'
OUT=ROOT/'src/story/redesign_story_data.gd'
def gd(v): return json.dumps(v,ensure_ascii=False,separators=(',',':'))
def field(body,name):
 m=re.search(r'\*\*'+re.escape(name)+r':\*\*([^\n]+)',body)
 return re.sub(r'\*\*[^*]+\*\*.*$','',m.group(1)).strip(' .') if m else ''
def heads(file,pattern):
 text=(SRC/file).read_text(encoding='utf-8')
 found=list(re.finditer(pattern,text,re.M))
 rows=[]
 for i,h in enumerate(found):
  end=found[i+1].start() if i+1<len(found) else len(text)
  body=text[h.end():end]
  acts=re.findall(r'^# (ACT [^\n]+)',text[:h.start()],re.M)
  rows.append((h.group(2),h.group(3).strip(),acts[-1] if acts else 'PROLOGUE',body))
 return rows
SPEAKER={'ต้น':'ton','ขิม':'khim','อ้อม':'aom','เอก':'ek','ฝน':'fon','กล้า':'kla','สมพร':'somphon','ช่างสมพร':'somphon','ป้ามะลิ':'mali','ครูแย้ม':'yaem','ลุงฤทธิ์':'rit','ผู้ใหญ่จวบ':'chuap','เสี่ยเดช':'det','พ่อครูเพ็ง':'pheng','นพ':'nop','เสก':'sek','แม่ชื่น':'mae_chuen','แม่คำแก้ว':'khamkaew','แป้ง':'paeng','นายทวี':'thawee'}
def district(sid):
 for prefix,name in [('SCN-M0','market'),('SCN-S0','school'),('SCN-PM','pump'),('SCN-R0','river'),('SCN-MID','midpoint'),('SCN-A3','act3'),('SCN-A4','finale'),('SCN-FB','flashback'),('SCN-CAMP','camp')]:
  if sid.startswith(prefix):return name
 return 'prologue'
def pack(rows):
 actors=[];lines=[]
 for row in rows:
  actor=SPEAKER.get(row['speaker'],row['speaker'])
  if actor not in actors:actors.append(actor)
  lines.append({'id':row['line_id'],'speaker':actor,'speaker_th':row['speaker'],'voice':row.get('voice_context') or '','text_th':row['text_th']})
 return actors,lines
all_lines=[json.loads(x) for x in (SRC/'10_DIALOGUE_LINES.jsonl').read_text(encoding='utf-8').splitlines() if x.strip()]
groups={}
for row in all_lines:groups.setdefault(row['scene_id'],[]).append(row)
scenes={}
for sid,title,act,body in heads('03_MAIN_STORY_FULL_DIALOGUE_TH.md',r'^(#{2,3}) \[(SCN-[^\]]+)\] ([^\n]+)'):
 actors,lines=pack(groups.get(sid,[]));dist=district(sid)
 core=bool(re.match(r'SCN-(P0[0-6]|M0[1-6]|S0[1-6]|PM0[1-6]|R0[1-6]|MID0[1-3]|A3(0[1-9]|1[01])|A40[1-6])$',sid))
 scenes[sid]={'id':sid,'title_th':title,'act':act,'district':dist,'trigger':field(body,'Trigger'),'place':field(body,'Place'),'gameplay':field(body,'Gameplay'),'core':core,'actors':actors,'lines':lines}
ending_scenes={}
for sid,title,_act,_body in heads('06_FIVE_ENDINGS_AND_EPILOGUES_TH.md',r'^(#{2,4}) \[(END-[^\]]+)\] ([^\n]+)'):
 actors,lines=pack(groups.get(sid,[]));m=re.match(r'(END-E\d)',sid)
 ending_scenes[sid]={'id':sid,'ending':m.group(1) if m else 'epilogue','title_th':title,'actors':actors,'lines':lines}
facts={
'M_EVAC_NOT_COMPLETE':{'th':'รายงานอพยพไม่ครบและมีคนถูกทิ้งไว้','en':'The evacuation report was incomplete.','scenes':['SCN-M02','SCN-M06'],'district':'market'},'S_HOUSES_EXIST':{'th':'บ้านท้ายคุ้งและผู้คนที่หลงลืมยังมีตัวตน','en':'The far-bank houses and missing residents existed.','scenes':['SCN-S02','SCN-S06'],'district':'school'},'P_ALTERNATE_CONTROL':{'th':'มีจุดควบคุมสำรองที่สั่งงานแยกจากแผงหลัก','en':'An alternate control point could operate the water gates.','scenes':['SCN-PM02','SCN-PM06'],'district':'pump'},'FATHER_ORDER_OPEN':{'th':'ช่างสมพรสั่งให้เปิดทางหลัก ไม่ใช่ปิดน้ำ','en':'Somphon ordered the main channel opened, not closed.','scenes':['SCN-PM04','SCN-PM06'],'district':'pump'},'R_EDITED_KLA_TAPE':{'th':'เสียงกล้าที่ล่อทีมถูกตัดต่อจากเทป','en':'The voice luring the party was an edited Kla tape.','scenes':['SCN-R05','SCN-R06'],'district':'river'},'FON_PROTECT_WITNESS':{'th':'ฝนตัดชื่อเพื่อปกป้องพยานที่ยังมีชีวิต','en':'Fon edited copies to protect living witnesses.','scenes':['SCN-R04','SCN-R06'],'district':'river'},'RIT_PARTIAL_TESTIMONY':{'th':'ลุงฤทธิ์เห็นสมพรที่แผงแต่ให้การไม่ครบ','en':'Rit saw Somphon at the panel but testified only partially.','scenes':['SCN-PM03','SCN-A303'],'district':'pump'},'SEK_MANIPULATED':{'th':'เสกช่วยจริงแต่ค่อย ๆ บิดเส้นทางทีมเพื่อพิธี','en':'Sek helped while manipulating the party toward the ritual.','scenes':['SCN-MID03','SCN-A306'],'district':'midpoint'},'PHENG_BOUND_DEAD':{'th':'พ่อครูเพ็งผูกสิ่งของและวิญญาณคนตายไว้กับสถานที่','en':'Pheng bound the dead through their belongings.','scenes':['SCN-A305','SCN-A311'],'district':'act3'},'NOP_MISTAKE':{'th':'นพพยายามปลดพิธีแต่แก้ผิดวิธีจนคนเป็นเสี่ยง','en':'Nop tried to free the spirits but altered the ritual dangerously.','scenes':['SCN-A309'],'district':'act3'},'KLA_ALIVE':{'th':'กล้ายังมีชีวิตและซ่อนตัวเพื่อปกป้องพยาน','en':'Kla is alive and hiding to protect witnesses.','scenes':['SCN-A310'],'district':'act3'},'FATHER_MURDER':{'th':'ช่างสมพรถูกฆ่าปิดปาก ไม่ใช่ฆ่าตัวตาย','en':'Somphon was murdered and the suicide was staged.','scenes':['SCN-A308'],'district':'act3'},'DET_COVERUP':{'th':'เสี่ยเดชปกปิดคำสั่งและการตายของสมพร','en':'Det covered up the orders and Somphon’s murder.','scenes':['SCN-A404'],'district':'finale'},'CHUAP_DIVERSION':{'th':'ผู้ใหญ่จวบอนุมัติการเบี่ยงน้ำโดยเชื่อรายงานเท็จ','en':'Chuap approved the diversion while trusting false reports.','scenes':['SCN-A401','SCN-A404'],'district':'finale'},'FLOOD_REDIVERSION_STOPPED':{'th':'ทีมหยุดการเบี่ยงน้ำซ้ำและรักษาเส้นทางระบายจริง','en':'The party stopped the repeat diversion and restored the true drainage path.','scenes':['SCN-A401','SCN-A406'],'district':'finale'}}
care={'CARE_M_PREECHA':{'district':'market','th':'คืนชื่อปรีชาและป้ายชื่อครอบครัว','en':'Restore Preecha’s name and family tag.'},'CARE_M_BOATMAN':{'district':'market','th':'คืนเชือกผูกเรือและเรื่องคนลากเรือ','en':'Return the boatman’s rope and story.'},'CARE_S_SHRINE':{'district':'school','th':'เคารพข้อห้ามของศาลก่อนย้ายของผูก','en':'Respect the shrine before moving bound objects.'},'CARE_S_CHILD_VOICE':{'district':'school','th':'แยกเสียงเด็กในเทปจากเด็กที่ยังมีชีวิต','en':'Separate the recorded child from living children.'},'CARE_P_SHIFT_WORKER':{'district':'pump','th':'คืนชื่อคนเข้าเวรที่ถูกลบ','en':'Restore the erased shift worker’s name.'},'CARE_R_KHAMKAEW':{'district':'river','th':'คืนผ้าของแม่คำแก้วให้อ้อม','en':'Return Khamkaew’s cloth to Aom.'},'CARE_R_TOWER_ECHO':{'district':'river','th':'แยกเทปครอบครัวออกจากประกาศสาธารณะ','en':'Keep family tapes out of the public broadcast.'}}
endings={'END-E1':{'title_th':'เสียงที่ทุกบ้านได้ยิน','title_en':'A Voice Every House Can Hear','choice_th':'เปิดเสียงและหลักฐานต่อสาธารณะ','choice_en':'Broadcast the truth publicly','always_after_core':True,'scenes':['END-E1-C1','END-E1-C2']},'END-E2':{'title_th':'หลักฐานที่ไม่หายไปอีก','title_en':'Evidence That Will Not Vanish Again','choice_th':'ส่งสำเนาหลักฐานให้คนนอกตรวจสอบ','choice_en':'Send verified evidence outside','always_after_core':True,'scenes':['END-E2-C1','END-E2-C2']},'END-E3':{'title_th':'คนตายไม่ใช่เครื่องมือ','title_en':'The Dead Are Not Tools','choice_th':'คืนชื่อและของให้วิญญาณก่อนคดี','choice_en':'Release and name the dead first','always_after_core':True,'scenes':['END-E3-C1','END-E3-C2']},'END-E4':{'title_th':'ปิดห้องไว้ก่อนฟ้าสาง','title_en':'Seal the Room Before Dawn','choice_th':'ปิดห้องลับเพื่อรักษาคนเป็น','choice_en':'Contain the chamber to protect the living','always_after_core':True,'scenes':['END-E4-C1','END-E4-C2']},'END-E5':{'title_th':'คืนชื่อให้ทุกคน','title_en':'Return Every Name','choice_th':'คืนชื่อ หลักฐาน และความรับผิดชอบไปพร้อมกัน','choice_en':'Return names, evidence, and accountability together','always_after_core':False,'scenes':['END-E5-C1','END-E5-C2']}}
out='''extends RefCounted
## Generated story data. Use redesign_story.gd rather than editing this file.
const CHARACTER_IDS: Array[String] = ["ton","khim","aom","ek"]
const DISTRICT_ORDER: Array[String] = ["market","school","pump","river"]
const DISTRICT_SCENE_PREFIX := {"market":"SCN-M","school":"SCN-S","pump":"SCN-PM","river":"SCN-R"}
const ENDING_ORDER: Array[String] = ["END-E1","END-E2","END-E3","END-E4","END-E5"]
'''
out+='const MANDATORY_FACTS: Array[String] = '+gd(list(facts.keys()))+'\n'
out+='const REQUIRED_MAIN_SCENE_IDS: Array[String] = '+gd(list(scenes.keys()))+'\n'
for name,value in [('FACTS',facts),('CARE_EVENTS',care),('ENDINGS',endings),('SCENES',scenes),('ENDING_SCENES',ending_scenes)]:
 out+='const '+name+' := '+gd(value)+'\n'
OUT.write_text(out,encoding='utf-8')
print('wrote',OUT,'scenes',len(scenes),'ending scenes',len(ending_scenes),'bytes',OUT.stat().st_size)
