"""Static validation only. This DOES NOT execute Godot/GDScript.
Run `python tools/validate_project.py` after extracting the ZIP.
"""
from pathlib import Path
from PIL import Image
import re, hashlib, sys, zipfile
ROOT=Path(__file__).resolve().parents[1]
errors=[]
def check(cond,message):
 if not cond: errors.append(message)

check((ROOT/'project.godot').is_file(), 'Missing project.godot')
check((ROOT/'scenes/Main.tscn').is_file(), 'Missing scene')
check((ROOT/'HTML_V0_2_KORUNAN/TANRILARIN_CAGI_V0_2.html').is_file(), 'HTML baseline not preserved')
for gd in sorted((ROOT/'scripts').glob('*.gd')):
 src=gd.read_text(encoding='utf-8')
 print('CHECK GDSCRIPT',gd.name,len(src.splitlines()),'lines')
 check(src.startswith('extends '),f'{gd.name}: missing extends')
 check('\t' in src,f'{gd.name}: missing indent?')
 for x in re.findall(r'(?:load|preload)\(\s*"res://([^\"]+)"',src):
  check((ROOT/x).exists() or ("%d" in x and bool(list(ROOT.glob(x.replace("%d", "*"))))),f'{gd.name}: missing res://{x}')
 # Validate basic brackets ignoring string content and line comments.
 stack=[]; pair={')':'(',']':'[','}':'{'}
 i=0;in_s=False; esc=False
 while i<len(src):
  ch=src[i]
  if in_s:
   if esc:esc=False
   elif ch=='\\':esc=True
   elif ch=='"':in_s=False
  else:
   if ch=='#':
    j=src.find('\n',i)
    i=len(src) if j<0 else j
    continue
   elif ch=='"':in_s=True
   elif ch in '([{':stack.append((ch,i))
   elif ch in ')]}':
    if not stack or stack.pop()[0]!=pair[ch]:
     errors.append(f'{gd.name}: unbalanced delimiter near offset {i}')
     break
  i+=1
 check(not in_s,f'{gd.name}: unclosed string')
 check(not stack,f'{gd.name}: unclosed delimiters count {len(stack)}')
for f in sorted((ROOT/'assets').rglob('*.png')):
 try:
  with Image.open(f) as im:
   im.verify()
  with Image.open(f) as im:
   w,h=im.size
   check(w>0 and h>0,f'{f.name}: invalid dimensions')
   if '/characters/' in f.as_posix():check((w,h)==(128,192),f'{f.name}: expected 4 x 4 sprite sheet')
 except Exception as e:errors.append(f'{f}: invalid PNG: {e}')
num_assets=len(list((ROOT/'assets').rglob('*.png')))
check(num_assets>=20,f'Need at least 20 raster assets, found {num_assets}')
main=(ROOT/'scenes/Main.tscn').read_text()
check('res://scripts/Game.gd' in main,'Main scene missing Game.gd')
readme=(ROOT/'README_TR.md').read_text(encoding='utf8')
check('GODOT' in readme or 'Godot' in readme,'Missing run instructions')
check('Gerçek Godot' not in readme or 'henüz' in readme,'Need honest test status')
print('Total PNG assets:',num_assets)
if errors:
 print('STATIC FAILS:',len(errors))
 for x in errors:print(' -',x)
 sys.exit(1)
print('STATIC CHECKS PASS: files, all GDScript resource references, PNGs, sprite sheet sizes, string/delimiter structure.')
print('IMPORTANT: Godot runtime/compiler NOT tested by this script.')
