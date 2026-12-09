#!/usr/bin/env python3
"""Regenerate source-linked scene manifest, Thai dialogue JSONL/CSV and combined script.
Uses only Python stdlib. Run from anywhere: python tools/build_manifest.py
Generated line IDs are stable for this snapshot; re-run after editing scripts.
"""
from __future__ import annotations
import json, csv, re, collections
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SCRIPTS = [
    '03_MAIN_STORY_FULL_DIALOGUE_TH.md',
    '04_SIDE_QUESTS_20_FULL_DIALOGUE_TH.md',
    '05_NPC_BARKS_PARTY_VARIANTS_TH.md',
    '06_FIVE_ENDINGS_AND_EPILOGUES_TH.md',
]
S_RE = re.compile(r'^#{1,5}\s+.*?\[([A-Z][A-Za-z0-9_-]+)\](?:\s+(.+?))?\s*$')
SPEAKERS = {'ต้น','ขิม','อ้อม','เอก','ฝน','กล้า','สมพร','ช่างสมพร','ป้ามะลิ','ครูแย้ม','ลุงฤทธิ์',
 'ผู้ใหญ่จวบ','เสี่ยเดช','พ่อครูเพ็ง','นพ','เสก','แม่ชื่น','ลุงขวัญ','แม่คำแก้ว','Bot','คนขับ','เจ้าของบ้าน',
 'เด็กชาย','เด็กชายโอ๊ต','เด็กนักเรียน','เด็กชาย','ยายประนอม','ลุงแป้น','ช่างเฉลิม','ป้าสาย','พี่เพชร',
 'ครูแย้ม','ผู้ดูแลศาลา','เจ้าของโรงสี','คนงาน','คนเฝ้าสาย','ตำรวจดาบมนัส','แป้ง','นายทวี',
 'ชาวบ้าน','ชาวบ้านหญิง','เสียงชาวบ้าน','เสียงผี','เสียงผีชาย','เสียงผีผู้หญิง','เสียงหญิง','เสียงเด็ก',
 'เสียงจากบ้าน','เจ้าหน้าที่ไปรษณีย์','คนขับรถ','ชาวบ้านชาย','เด็กชาย','ผู้ดูแล','ชาวบ้านหญิง'}

def identify_speaker(s: str):
    s = s.strip().strip('*').strip('"').strip('“”')
    if ' (' in s and s.endswith(')'):
        name, ctx = s.split(' (',1)
        ctx = ctx[:-1]
    elif ' (' in s:
        name, ctx = s.split(' (',1)
        ctx=ctx.rstrip(')')
    else:
        name,ctx=s,None
    return (name.strip(),ctx) if name.strip() in SPEAKERS else (None,None)

scene_list=[]
spoken=[]
seen_scenes=set()
per_scene_num=collections.Counter()
for fname in SCRIPTS:
    text=(ROOT/fname).read_text(encoding='utf-8')
    current=None
    for line_no,raw in enumerate(text.splitlines(),1):
        hd=S_RE.match(raw)
        if hd:
            sid,title=hd.group(1),hd.group(2) or ''
            if sid in seen_scenes: raise ValueError('Duplicate scene ID '+sid)
            seen_scenes.add(sid)
            scene_type=('main' if sid.startswith('SCN-') else 'side_quest' if sid.startswith('SQ-') else 'ending' if sid.startswith(('END-','EPI-')) else 'systemic')
            scene_list.append({'scene_id':sid,'scene_type':scene_type,'title':title.strip(),'source_file':fname,'source_line':line_no})
            current=sid
            continue
        if current is None: continue
        s=raw.strip()
        # A few global inline barks are represented as list items with character after label.
        if s.startswith('- ') and '**:' in s:
            s=s.split('**:',1)[-1].strip()
        if ':' not in s: continue
        s=s.removeprefix('- ')
        speaker_part, phrase=s.split(':',1)
        speaker,context=identify_speaker(speaker_part)
        if speaker is None or not phrase.strip(): continue
        phrase=phrase.strip()
        if phrase.startswith('"') and phrase.endswith('"'):
            phrase=phrase[1:-1]
        if phrase.startswith('“') and phrase.endswith('”'):
            phrase=phrase[1:-1]
        per_scene_num[current] += 1
        spoken.append({'line_id':f'{current}-{per_scene_num[current]:03d}',
            'scene_id':current,'speaker':speaker,'voice_context':context,
            'text_th':phrase,'source_file':fname,'source_line':line_no})

required_sites=['icehouse','looms','kiln','weighhouse','shadow','rainlab','observatory','botany','typeset','masks','sluice','pots','paddy','mill','boatyard','kites','battery','gong','relay','antenna']
covered_sites=[s['scene_id'][3:] for s in scene_list if s['scene_type']=='side_quest']
if sorted(required_sites)!=sorted(covered_sites): raise AssertionError({'missing':sorted(set(required_sites)-set(covered_sites)), 'extra':sorted(set(covered_sites)-set(required_sites))})
endings=['END-E1','END-E2','END-E3','END-E4','END-E5']
for e in endings:
    if not any(s['scene_id']==e for s in scene_list): raise AssertionError('Missing '+e)
for r in ['ต้น','ขิม','อ้อม','เอก']:
    if r not in (ROOT/'01_DESIGN_BIBLE_TH.md').read_text(encoding='utf-8'): raise AssertionError('Missing character '+r)

counts=collections.Counter(s['scene_type'] for s in scene_list)
manifest={
 'project':'MONSOON — มรสุม: เสียงจากอีกฝั่ง',
 'locale_master':'th_TH','year_BE':2547,'tragedy_year_BE':2546,
 'source_type':'proposed_new_script_not_yet_integrated_into_godot',
 'party':{'roles':['ton','khim','aom','ek'],'human_players_min':1,'human_players_max':4,'bot_fills_unclaimed':True,'story_same_for_any_roster':True},
 'weapon_families':['cassette_recorder','brass_bell','reflector_lantern','thread_copper_kit'],
 'major_districts':['market','school_temple','pump','river_tower'],
 'legacy_side_site_ids':required_sites,
 'required_endings':endings,
 'counts':{'scenes_by_type':dict(counts),'all_scene_sections':len(scene_list),'structured_spoken_lines':len(spoken)},
 'required_main_scene_ids':[s['scene_id'] for s in scene_list if s['scene_type']=='main'],
 'scene_sections':scene_list,
 'implementation_note':'Scene text is complete proposed authoring; implement all conditional interactions, cinematics, 3D, gameplay and English localization separately.'
}
(ROOT/'09_SCENE_MANIFEST.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
with (ROOT/'10_DIALOGUE_LINES.jsonl').open('w',encoding='utf-8') as out:
    for line in spoken: out.write(json.dumps(line,ensure_ascii=False)+'\n')
with (ROOT/'11_DIALOGUE_LINES_TH.csv').open('w',newline='',encoding='utf-8-sig') as out:
    columns=['line_id','scene_id','speaker','voice_context','text_th','source_file','source_line']
    w=csv.DictWriter(out,fieldnames=columns)
    w.writeheader()
    w.writerows(spoken)
parts=['# MONSOON: รวมบทพูดเนื้อเรื่องหลัก + ภารกิจย่อย + บทระบบ + ตอนจบ (TH)\n',
       'ไฟล์นี้รวมไฟล์ 03–06 ตามลำดับ สำหรับ AI/นักพากย์ที่ต้องการอ่านบททั้งหมดในไฟล์เดียว แต่เนื้อหาความจริงลับและ Design Bible แยกอยู่ไฟล์ 01–02.\n']
for fname in SCRIPTS:
    parts.append('\n---\n\n# SECTION: '+fname+'\n\n'+(ROOT/fname).read_text(encoding='utf-8'))
(ROOT/'00_COMPLETE_SCRIPT_COMBINED_TH.md').write_text('\n'.join(parts),encoding='utf-8')
print(json.dumps(manifest['counts'],ensure_ascii=False,indent=2))
print('Files created: 09_SCENE_MANIFEST.json, 10_DIALOGUE_LINES.jsonl, 11_DIALOGUE_LINES_TH.csv, 00_COMPLETE_SCRIPT_COMBINED_TH.md')
