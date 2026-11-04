"""Validate source retention and rendered eight-direction clips; no third-party modules."""
import hashlib,json,struct
from pathlib import Path
root=Path(__file__).resolve().parents[1]
library=root/'assets/characters/shared_library'
catalog=json.loads((library/'catalog.json').read_text(encoding='utf-8'))
assert len(catalog['clips'])>=35
for key,clip in catalog['clips'].items():
 source=library/clip['source']
 assert source.is_file(),key
 assert hashlib.sha256(source.read_bytes()).hexdigest()==clip['sha256'],key
for actor in catalog['actors']:
 directory=root/'assets/characters'/f'{actor}_mixamo'
 manifest=json.loads((directory/'manifest.json').read_text())
 assert len(manifest['directions'])==8
 assert all(k in manifest['clips'] for k in ['idle','walk','chair_idle','floor_idle'])
 for key,clip in catalog['clips'].items():
  if clip.get('category')=='imported' and actor not in clip.get('actors',[]): continue
  if catalog['actors'][actor].get('base_only') and key not in manifest['clips']: continue
  data=manifest['clips'][key]
  image=(directory/data['file']).read_bytes()
  assert image[:8]==b'\x89PNG\r\n\x1a\n'
  assert struct.unpack('>II',image[16:24])==(128*data['frames'],1024),(actor,key)
  assert image[25]==6,'RGBA transparent image expected'
  assert data['loop']==clip['loop']
  assert len(data['anchors'])==8 and all(len(row)==data['frames'] for row in data['anchors'])
print(f"CharacterLibrary PASS: {len(set(c['source'] for c in catalog['clips'].values()))} original FBXs, {len(catalog['actors'])} actors, {len(catalog['clips'])} catalog clips (actor-specific imports checked)")
