"""Validate the shipped social atlas contract for every playable village rig."""
import json,hashlib,unittest
from pathlib import Path
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
LIB=ROOT/'assets/characters/shared_library'
KEYS=['listen','chair_listen','floor_listen','carry_idle','drink','chair_drink','floor_drink','read','chair_read','floor_read','give','receive','clean']
class SocialLibraryAssetsTest(unittest.TestCase):
 def test_sources_preserved_and_all_actors_have_full_nonblank_directional_clips(self):
  catalog=json.loads((LIB/'catalog.json').read_text(encoding='utf-8'))
  for key in KEYS:
   spec=catalog['clips'][key]
   self.assertEqual(hashlib.sha256((LIB/spec['source']).read_bytes()).hexdigest(),spec['sha256'],key)
  for actor in catalog['actors']:
   folder=ROOT/'assets/characters'/(actor+'_mixamo');manifest=json.loads((folder/'manifest.json').read_text())
   for key in KEYS:
    with self.subTest(actor=actor,key=key):
     clip=manifest['clips'][key];image=Image.open(folder/clip['file']).convert('RGBA');n=clip['frames'];alpha=image.getchannel('A')
     self.assertEqual(image.size,(n*128,1024));self.assertGreater(clip['duration'],0);self.assertEqual(len(clip['anchors']),8)
     if key.endswith('drink'): self.assertAlmostEqual(clip['duration'],5);self.assertFalse(clip['loop'])
     for row in range(8):
      self.assertEqual(len(clip['anchors'][row]),n)
      for frame in range(n):
       box=alpha.crop((frame*128,row*128,(frame+1)*128,(row+1)*128)).getbbox()
       self.assertIsNotNone(box,'blank pose');self.assertGreater(box[0],0);self.assertLess(box[2],128)
       for hand in ['left_hand','right_hand']:
        at=clip['anchors'][row][frame][hand]
        self.assertEqual(len(at),2);self.assertTrue(all(-128<=v<=256 for v in at))
if __name__=='__main__':unittest.main()
