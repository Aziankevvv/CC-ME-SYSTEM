"""Read Minecraft 1.12.2 recipe JSON from local jars; no downloads.
Produces storage_recipes.db (safe data, no executable Lua).
"""
import argparse,json,zipfile,re,glob,pathlib,collections
P=argparse.ArgumentParser()
P.add_argument('paths',nargs='+',help='jar files or mod/instance directories')
P.add_argument('-o','--output',default='storage_recipes.db')
P.add_argument('--replace',action='store_true',help='replace previous catalog instead of adding recipes')
a=P.parse_args()
files=set()
for v in a.paths:
 for m in glob.glob(v):
  p=pathlib.Path(m)
  if p.is_file():files.add(p)
  elif p.is_dir():files.update(p.rglob('*.jar'))
rows={}
if not a.replace and pathlib.Path(a.output).exists():
 existing=pathlib.Path(a.output).read_text(encoding="ascii").splitlines()
 if existing and existing[0]=="!TKDB2":
  raise SystemExit("Compact catalog left unchanged. Skip the mods-folder step and use the CraftTweaker log importer, or export JSON recipes to a separate file.")
 for line in existing:rows[line]=1
def exact(x,d=0):
 if ':' not in x:x='minecraft:'+x
 if not re.fullmatch(r'[a-zA-Z0-9_:.\-/]+',x):raise ValueError()
 if d==32767:return x+'@*'
 return x+'@'+str(int(d))
def ingredient(x,const,depth=0):
 if depth>8:raise ValueError()
 if isinstance(x,list):return sorted(set(k for i in x for k in ingredient(i,const,depth+1)))
 if not isinstance(x,dict):raise ValueError()
 if x.get('nbt') or x.get('count',1)!=1:raise ValueError()
 if x.get('type')=='forge:ore_dict' or 'ore' in x:
  ore=x['ore']
  if not re.fullmatch(r'[A-Za-z0-9_]+',ore):raise ValueError()
  return ['#'+ore]
 if x.get('type','minecraft:item') not in ('minecraft:item','minecraft:item_nbt','item'):raise ValueError()
 item=x['item']
 if item.startswith('#'):return ingredient(const[item[1:]],const,depth+1)
 return [exact(item,x.get('data',0))]
def norm(rid,r,const):
 t=r.get('type','').split(':')[-1]
 if t not in ('crafting_shaped','crafting_shapeless','ore_shaped','ore_shapeless'):return
 o=r.get('result')
 if not isinstance(o,dict) or not isinstance(o.get('item'),str) or o.get('nbt'):return
 out=exact(o['item'],o.get('data',0))
 if out.endswith('@*'):return
 oc=int(o.get('count',1))
 if not 1<=oc<=64:return
 # Exclude conditional recipes from optional mods, as actual availability is not known.
 if r.get('conditions'):return
 slots=['-']*9
 if 'shaped' in t:
  pat=r.get('pattern',[])
  if not 1<=len(pat)<=3 or any(len(row)>3 for row in pat):return
  for y,row in enumerate(pat):
   for x,ch in enumerate(row):
    if ch!=' ':slots[y*3+x]=','.join(ingredient(r['key'][ch],const))
 else:
  items=r.get('ingredients',[])
  if not 1<=len(items)<=9:return
  for n,item in enumerate(items):slots[n]=','.join(ingredient(item,const))
 label=rid.split('/')[-1].replace('item.pe_','').replace('_',' ').replace('.',' ').title()
 if rid.startswith('assets/minecraft/') and label.startswith('Recipes '):label=label[8:]
 label=re.sub(r'[^ -~]','',label)[:72]
 row='|'.join([out,str(oc),label,';'.join(slots)])
 rows[row]=1
for f in sorted(files):
 try:
  with zipfile.ZipFile(f) as z:
   names=[n for n in z.namelist() if re.fullmatch(r'assets/[^/]+/recipes/.+\.json',n)]
   const_by_namespace={}
   for n in names:
    if n.endswith('/_constants.json'):
     try:const_by_namespace[n.split('/')[1]]={x['name']:x['ingredient'] for x in json.loads(z.read(n))}
     except:pass
   for n in names:
    if n.rsplit('/',1)[1].startswith('_'):continue
    try:norm(n[:-5],json.loads(z.read(n)),const_by_namespace.get(n.split('/')[1],{}))
    except (ValueError,TypeError,KeyError,AttributeError):pass
 except (zipfile.BadZipFile,OSError):pass
with open(a.output,'w',encoding='ascii',newline='\n') as f:
 for row in sorted(rows):f.write(row+'\n')
print(f'{len(rows)} supported JSON recipes from {len(files)} archives -> {a.output}')
