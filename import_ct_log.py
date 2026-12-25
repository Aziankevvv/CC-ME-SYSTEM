"""Imports simple /ct recipes lines from CraftTweaker 1.12.2 into a data file.
No ZenScript execution. Unsupported/NBT/stacked-ingredient recipes are skipped.
"""
import argparse,re,pathlib
p=argparse.ArgumentParser()
p.add_argument('log',type=pathlib.Path)
p.add_argument('-o','--output',type=pathlib.Path,default=pathlib.Path('storage_recipes.db'))
a=p.parse_args()
item_re=re.compile(r'<([\w.\-/]+):([\w.\-/]+)(?::(\d+|\*))?>')
def key(t,output=False):
 m=item_re.fullmatch(t.strip())
 if not m:raise ValueError()
 ns,it,meta=m.groups()
 if ns=='ore' and not output and meta is None:return '#'+it
 if output and (ns=='ore' or meta=='*'):raise ValueError()
 return ns+':'+it+'@'+(meta or '0')
def split_top(s):
 out=[];start=0;depth=0
 for i,ch in enumerate(s):
  if ch=='[':depth+=1
  elif ch==']':depth-=1
  elif ch==',' and depth==0:out.append(s[start:i].strip());start=i+1
 out.append(s[start:].strip())
 if depth:raise ValueError()
 return out
def cell(s):
 s=s.strip()
 if s=='null':return '-'
 # Only simple alternatives, no ZenScript operators or amount modifiers.
 return ','.join(key(x) for x in s.split('|'))
def parse(line):
 m=re.search(r'recipes\.add(Shaped|Shapeless)\s*\((.*)\)\s*;?',line)
 if not m:return
 parts=split_top(m.group(2))
 if parts and re.fullmatch(r'"[^"]*"',parts[0]):parts.pop(0)
 if len(parts)!=2:raise ValueError()
 # Split result count only after closing >, not wildcard metadata.
 om=re.fullmatch(r'(<[^>]+>)(?:\s*\*\s*(\d+))?',parts[0].strip())
 if not om:raise ValueError()
 out=key(om.group(1),True);count=int(om.group(2) or 1)
 if not 1<=count<=64:raise ValueError()
 grid=parts[1].strip()
 if not(grid.startswith('[') and grid.endswith(']')):raise ValueError()
 slots=['-']*9
 if m.group(1)=='Shaped':
  rows=split_top(grid[1:-1])
  if not 1<=len(rows)<=3:raise ValueError()
  for y,row in enumerate(rows):
   if not(row.startswith('[') and row.endswith(']')):raise ValueError()
   cols=split_top(row[1:-1])
   if not 1<=len(cols)<=3:raise ValueError()
   for x,c in enumerate(cols):slots[y*3+x]=cell(c)
 else:
  items=split_top(grid[1:-1])
  if not 1<=len(items)<=9:raise ValueError()
  for i,c in enumerate(items):slots[i]=cell(c)
 if all(x=='-' for x in slots):raise ValueError()
 label=out.split(':',1)[1].split('@')[0].replace('_',' ').replace('.',' ').title()
 return '|'.join([out,str(count),label,';'.join(slots)])
old=set(a.output.read_text(encoding='ascii').splitlines()) if a.output.exists() else set()
added=set();skipped=0
for line in a.log.read_text(encoding='utf-8',errors='replace').splitlines():
 if 'recipes.addShaped' not in line and 'recipes.addShapeless' not in line:continue
 try:
  r=parse(line)
  if r:added.add(r)
 except (ValueError,TypeError):skipped+=1
if not added:raise SystemExit('No supported recipe lines found. Run /ct recipes in your own singleplayer world and try the generated log.')
a.output.write_text('\n'.join(sorted(old|added))+'\n',encoding='ascii')
print(f'Added {len(added-old)} unique recipes, {len(old|added)} total; skipped {skipped} unsupported lines.')
