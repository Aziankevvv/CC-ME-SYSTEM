"""Convert the real CraftTweaker recipe and display name dump to compact CC data.
Does not execute the log. Ignores output NBT, recipe callbacks and unsupported
ingredients; IC2 Classic shaped_* flat lists are retained in row-major order.
"""
import argparse, csv, os, re, tempfile, unicodedata
from pathlib import Path
from collections import Counter

parser=argparse.ArgumentParser(description="Merge a CraftTweaker recipe export into a compact CC ME catalog.")
parser.add_argument("log",type=Path)
parser.add_argument("destination",nargs="?",type=Path)
parser.add_argument("-o","--output",type=Path)
parser.add_argument("--replace",action="store_true",help="Replace instead of merging the existing catalog")
args=parser.parse_args()
source=args.log
dest=args.output or args.destination or Path("storage_recipes.db")
lines=source.read_text(encoding="utf-8-sig",errors="replace").splitlines()
item_re=re.compile(r'<([\w.\-/]+):([\w.\-/]+)(?::(\d+|\*))?>',re.ASCII)
def key(t,output=False):
    m=item_re.fullmatch(t.strip())
    if not m: raise ValueError("complex/NBT ingredient or output")
    ns,it,meta=m.groups()
    if ns=="ore" and not output and meta is None: return "#"+it
    if output and (ns=="ore" or meta=="*"): raise ValueError("invalid result")
    return ns+":"+it+"@"+(meta or "0")
def split_top(s):
    out=[]; start=0; depth=0
    for i,c in enumerate(s):
        if c=="[": depth+=1
        elif c=="]": depth-=1
        elif c=="," and depth==0: out.append(s[start:i].strip());start=i+1
        if depth<0: raise ValueError("brackets")
    if depth: raise ValueError("brackets")
    out.append(s[start:].strip())
    return out
def cell(s):
    if s.strip()=="null":return (),0
    # Counted IC2 ingredients are exact per-cell quantities. Do not guess
    # which quantity applies when a multiplier is combined with alternatives.
    m=re.fullmatch(r'(<[^>]+>)\s*\*\s*(\d+)',s.strip())
    if m:
        qty=int(m.group(2))
        if not 1<=qty<=64:raise ValueError("ingredient count")
        return (key(m.group(1)),),qty
    # Deduplicate alternatives without changing the order.
    return tuple(dict.fromkeys(key(x) for x in s.split("|"))),1
def parse(line):
    m=re.fullmatch(r'recipes\.add(Shaped|Shapeless)\s*\((.*)\)\s*;?',line.strip())
    if not m: raise ValueError("unsupported operation")
    parts=split_top(m.group(2))
    if parts and re.fullmatch(r'"[^"]*"',parts[0]): parts.pop(0)
    if len(parts)!=2: raise ValueError("callbacks, NBT or special recipe")
    om=re.fullmatch(r'(<[^>]+>)(?:\s*\*\s*(\d+))?',parts[0].strip())
    if not om: raise ValueError("complex/NBT output")
    result=key(om.group(1),True); count=int(om.group(2) or 1)
    if not 1<=count<=64: raise ValueError("output count")
    g=parts[1].strip()
    if not(g.startswith("[") and g.endswith("]")):raise ValueError("unsupported grid")
    slots=[((),0)]*9
    if m.group(1)=="Shaped":
        rows=split_top(g[1:-1])
        if not 1<=len(rows)<=3:raise ValueError("grid too high")
        for y,row in enumerate(rows):
            if not(row.startswith("[") and row.endswith("]")):raise ValueError("row")
            cols=split_top(row[1:-1])
            if not 1<=len(cols)<=3:raise ValueError("grid too wide")
            for x,c in enumerate(cols):slots[3*y+x]=cell(c)
    else:
        items=split_top(g[1:-1])
        if not 1<=len(items)<=9:raise ValueError("too many ingredients")
        for i,c in enumerate(items):slots[i]=cell(c)
    if not any(x[0] for x in slots):raise ValueError("empty recipe")
    return result,count,tuple(c for c,q in slots),tuple(q for c,q in slots)
def clean(t):
    t=re.sub(r'§.', '',t)
    t=unicodedata.normalize("NFKD",t).encode("ascii","ignore").decode()
    return "".join(c for c in t if c.isprintable() and c not in "|;").strip()[:100]
names={}
for line in lines:
    if line.startswith('"<'):
        try:
            row=next(csv.reader([line]))
            if len(row)==2:
                k=key(row[0],True); label=clean(row[1])
                if label:names.setdefault(k,label)
        except (ValueError,csv.Error,StopIteration):pass
records=set()
skipped=Counter()
total=0
for line in lines:
    if not line.startswith("recipes.add"):continue
    total+=1
    try:records.add(parse(line))
    except ValueError as ex:skipped[str(ex)]+=1
if not records:raise SystemExit("No recipes")
# Preserve a pre-existing catalog. The older flat format is also accepted
# for imports from local JSON recipe files. Do not mix flat lines into TKDB2.
new_records=set(records)
if dest.exists() and not args.replace:
    previous=dest.read_text(encoding="ascii").splitlines()
    if previous and previous[0]=="!TKDB2":
        old_keys=[];old_cells=[]
        for line in previous[1:]:
            p=line.split("|")
            if p[0]=="K" and len(p)==3:
                old_keys.append(p[1])
                if p[2]:names.setdefault(p[1],p[2])
            elif p[0]=="C" and len(p)==2:
                old_cells.append(tuple(old_keys[int(x,36)-1] for x in p[1].split(",")))
            elif p[0]=="R" and len(p) in (4,5):
                out=old_keys[int(p[1],36)-1]
                slots=tuple(old_cells[int(x,36)-1] if int(x,36) else () for x in p[3].split(","))
                qs=tuple(map(int,p[4].split(","))) if len(p)==5 else tuple(1 if c else 0 for c in slots)
                if len(slots)!=9 or len(qs)!=9:raise ValueError("Invalid previous compact catalog")
                records.add((out,int(p[2]),slots,qs))
            else:raise ValueError("Invalid previous compact catalog; original left unchanged")
    else:
        for line in previous:
            if not line.strip():continue
            out,count,label,cells=line.split("|")
            slots=tuple(() if c=="-" else tuple(c.split(",")) for c in cells.split(";"))
            if len(slots)!=9:raise ValueError("Invalid previous flat catalog")
            records.add((out,int(count),slots,tuple(1 if c else 0 for c in slots)))
            if label:names.setdefault(out,label)

outputs={r[0] for r in records}
keys=sorted(outputs|{k for r in records for c in r[2] for k in c})
ids={k:i+1 for i,k in enumerate(keys)}
cells=sorted({c for r in records for c in r[2] if c})
cids={c:i+1 for i,c in enumerate(cells)}
def b36(n):
    s=""
    while n:n,r=divmod(n,36);s="0123456789abcdefghijklmnopqrstuvwxyz"[r]+s
    return s or "0"
with tempfile.NamedTemporaryFile("w",encoding="ascii",newline="\n",dir=dest.parent,delete=False) as f:
    pending=Path(f.name)
    f.write("!TKDB2\n")
    for k in keys:
        label=names.get(k,"") if k in outputs else ""
        if k in outputs and not label:label=clean(k.split(":",1)[1].split("@")[0].replace("_"," ").replace("."," ").title())
        f.write("K|"+k+"|"+label+"\n")
    for c in cells:f.write("C|"+",".join(b36(ids[k]) for k in c)+"\n")
    for out,count,slots,quantities in sorted(records):
        line="R|"+b36(ids[out])+"|"+str(count)+"|"+",".join(b36(cids[c]) if c else "0" for c in slots)
        if max(quantities)>1:line+="|"+",".join(map(str,quantities))
        f.write(line+"\n")
os.replace(pending,dest)
print("Recipe lines:",total,"unique supported:",len(records),"outputs:",len(outputs),"display names:",sum(k in names for k in outputs),"keys:",len(keys),"cells:",len(cells),"file:",dest.stat().st_size,"bytes")
print("Counted recipes:",sum(max(x[3])>1 for x in records))
print("Skipped:",sum(skipped.values()),dict(skipped),"duplicate supported:",total-sum(skipped.values())-len(new_records))
for k in sorted(outputs):
    if k.startswith("advancedsolars:") and k.endswith("solarpanel@0"): print(k,names.get(k),sum(x[0]==k for x in records))
