import unittest,sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'tools'))
from social_motion import frame_range, arm_targets
class SocialMotionTest(unittest.TestCase):
 def test_trim_excludes_walk_and_keeps_original_timing(self):
  self.assertEqual(frame_range({'source_range':[211,361]},(1,457)),(211.,361.))
  self.assertEqual(frame_range({},(1,135)),(1.,135.))
 def test_rejects_wrong_source_or_empty_trim(self):
  for r in [[-1,361],[211,500],[211,211],[361,211]]:
   with self.assertRaises(ValueError): frame_range({'source_range':r},(1,457))
 def test_reading_loop_and_give_return(self):
  for k in ['read','give','receive','clean']:
   a=arm_targets(k,0);b=arm_targets(k,1)
   for side in a:
    for x,y in zip(a[side],b[side]): self.assertAlmostEqual(x,y,places=6)
  self.assertNotEqual(arm_targets('give',0),arm_targets('give',.5))
  self.assertNotEqual(arm_targets('read',.5),arm_targets('read',.7))
if __name__=='__main__': unittest.main()
