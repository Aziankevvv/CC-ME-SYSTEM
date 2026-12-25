-- Tekkit Storage / CC:Tweaked 1.89.2 + Plethora 1.2.3
-- Host/worker 1.2: native turtle inventory RPC; Plethora transfers from the chest side.
local args={...}
local VERSION="1.2"
local HOST_VERSION="1.2 Catalog 2 Bulk Storage"
local LP_PENDING="storage_lp_pending"
local PROTO="tk.storage.craft.v1"
local CONF="storage_config"
local DB="storage_recipes.db"
local EXTRA="storage_learned.db"
local GRID={1,2,3,5,6,7,9,10,11}
local function fail(s) error(s,0) end
local function sorted(t) local r={} for k in pairs(t) do r[#r+1]=k end table.sort(r) return r end
local function split(s,sep) local r={} for v in (s..sep):gmatch("(.-)"..sep) do r[#r+1]=v end return r end
local function key(i) return i.name.."@"..tostring(i.damage or 0) end
local function plain(i) return i and not (i.nbtHash and i.nbtHash~="") end
local function nameOf(k) return (k:gsub("@0$",""):gsub("^minecraft:",""):gsub("_"," ")) end
local function finite(n) return type(n)=="number" and n==math.floor(n) and n>=1 and n<=4096 end
local function methods(n) local ok,r=pcall(peripheral.getMethods,n); local s={} if ok and r then for _,m in ipairs(r) do s[m]=true end end return s end
local function wired(side)
  for _,s in ipairs({"left","right","back","front","top","bottom"}) do
    if not side or side==s then
      local m=peripheral.wrap(s)
      if m and m.isWireless and not m.isWireless() then rednet.close(); rednet.open(s); return s end
    end
  end
  fail("Connect a wired modem directly to this computer/turtle.")
end
local function getConfig()
  if not fs.exists(CONF) then fail("Run storage setup first.") end
  local h=fs.open(CONF,"r"); local c=textutils.unserialize(h.readAll());h.close()
  if type(c)~="table" or type(c.stores)~="table" or #c.stores==0 or type(c.workers)~="table" then fail("Invalid storage_config") end
  return c
end
local function saveConfig(c)
  local h=assert(fs.open(CONF..".new","w"));h.write(textutils.serialize(c));h.close()
  if fs.exists(CONF..".bak") then fs.delete(CONF..".bak") end
  if fs.exists(CONF) then fs.move(CONF,CONF..".bak") end
  fs.move(CONF..".new",CONF)
end
local function turtleInventory()
  local data={}
  for i=1,16 do
    local v=turtle.getItemDetail(i)
    if v then data[i]={name=v.name,damage=v.damage or 0,count=turtle.getItemCount(i)} end
  end
  return data
end
local function worker()
  if not turtle or not turtle.craft then fail("Install a Crafting Table on this turtle.") end
  local host=tonumber(args[2])
  if not host then fail("Usage: storage turtle HOST_ID [modem side]") end
  local side=wired(args[3])
  term.clear();term.setCursorPos(1,1);print("TEKKIT CRAFT WORKER "..VERSION);print("ID: "..os.getComputerID());print("Host: "..host);print("Wired: "..side)
  local lastToken,lastReply
  while true do
    local from,msg=rednet.receive(PROTO)
    if from==host and type(msg)=="table" and type(msg.token)=="string" then
      if msg.token==lastToken and lastReply then rednet.send(host,lastReply,PROTO)
      elseif msg.op=="ping" or msg.op=="inventory" then
        rednet.send(host,{token=msg.token,ok=true,id=os.getComputerID(),version=VERSION,inventory=turtleInventory()},PROTO)
      elseif msg.op=="craft" then
        local ok,err=pcall(function()
          if not finite(msg.n) or msg.n>64 or type(msg.slots)~="table" then fail("Invalid batch") end
          for i=1,16 do
            local item=turtle.getItemDetail(i); local wanted=msg.slots[i]
            if wanted then
              if not item or key(item)~=wanted or turtle.getItemCount(i)~=msg.n then fail("Unexpected ingredients in slot "..i) end
            elseif item then fail("Unexpected extra item in slot "..i) end
          end
          local valid,why=turtle.craft(0);if not valid then fail(why or "No valid recipe") end
          turtle.select(16)
          local made,reason=turtle.craft(msg.n);if not made then fail(reason or "Craft failed") end
        end)
        lastToken=msg.token;lastReply={token=msg.token,ok=ok,reason=ok and nil or tostring(err),inventory=turtleInventory(),version=VERSION}
        rednet.send(host,lastReply,PROTO)
      end
    end
  end
end
if args[1]=="turtle" or args[1]=="worker" then worker();return end
local function choose(prompt,list,optional)
  print(prompt)
  for i,v in ipairs(list) do print(i..") "..v) end
  if optional then print("0) None / done") end
  while true do write("> ");local n=tonumber(read()); if n==0 and optional then return nil end;if n and list[n] then return list[n] end;print("Choose a listed number.") end
end
local function setup()
  wired()
  local stores,workers,monitors={}, {},{}
  for _,n in ipairs(peripheral.getNames()) do
    local m=methods(n)
    if n:match("^turtle[_:]") and m.getID then
      workers[#workers+1]=n
    elseif m.list and m.pushItems and m.pullItems and m.size then
      stores[#stores+1]=n
    end
    if m.setTextScale and m.getSize then monitors[#monitors+1]=n end
  end
  table.sort(stores);table.sort(workers);table.sort(monitors)
  if #stores<2 then fail("Connect at least two inventory peripherals (storage and output).") end

  if #workers==0 then fail("Connect a Crafty Turtle with an activated Wired Modem Block.") end
  print("Only select your own dedicated inventories. LP mode is optional: storage lpsetup right.")
  local c={stores={},workers={}}
  c.output=choose("OUTPUT chest (not an LP provider):",stores,false)
  for i=#stores,1,-1 do if stores[i]==c.output then table.remove(stores,i) end end
  while #stores>0 do
    local n=choose("A storage/provider chest (0 when done):",stores,#c.stores>0)
    if not n then break end;c.stores[#c.stores+1]=n
    for i=#stores,1,-1 do if stores[i]==n then table.remove(stores,i) end end
  end
  local ids={}
  print("Use every detected turtle ("..#workers..") on this private network?")
  write("Type ALL or Enter to choose individually: ")
  local useAll=read():upper()=="ALL"
  while #workers>0 do
    local n=useAll and workers[1] or choose("Crafty Turtle (0 when done):",workers,#c.workers>0);if not n then break end
    local ok,id=pcall(peripheral.call,n,"getID")
    if not ok or type(id)~="number" then write("Computer ID for "..n..": ");id=tonumber(read()) end
    if not id or id<0 or id~=math.floor(id) or ids[id] then fail("Invalid or duplicate turtle ID") end
    ids[id]=true;c.workers[#c.workers+1]={name=n,id=id}
    for i=#workers,1,-1 do if workers[i]==n then table.remove(workers,i) end end
  end
  c.monitor=choose("Advanced Monitor (optional):",monitors,true)
  saveConfig(c)
  print("Saved "..#c.workers.." turtle(s). Host ID: "..os.getComputerID())
  print("On EACH turtle: storage turtle "..os.getComputerID())
  print("Then on this computer: storage")
end
local function call(n,m,...)
  local ok,v=pcall(peripheral.call,n,m,...)
  if not ok then fail(n.." / "..m..": "..tostring(v)) end
  return v
end
local function ilist(n)
  local v=call(n,"list");if type(v)~="table" then fail("Inventory not accessible: "..n) end;return v
end
local function loadDB()
  local r,labels={},{};local total=0
  local function add(k,count,label,g)
    if not (type(k)=="string" and k:match("^[%w_:%./%-]+@%d+$") and finite(count) and count<=64 and next(g)) then return false end
    local rec={out=k,count=count,label=label,grid=g}
    r[k]=r[k] or {};table.insert(r[k],1,rec);labels[k]=label;total=total+1
    return true
  end
  for _,path in ipairs({DB,EXTRA}) do
    if fs.exists(path) then
      local h=fs.open(path,"r")
      local l=h.readLine()
      if l=="!TKDB2" then
        local keys,names,cells={},{},{}
        local function num(s) return tonumber(s,36) end
        local function invalid()
          h.close();fail("Invalid compact recipe database: "..path)
        end
        while true do
          l=h.readLine();if not l then break end
          local p=split(l,"|")
          if p[1]=="K" and #p==3 then
            if not (p[2]:match("^[%w_:%./%-]+@[%d*]+$") or p[2]:match("^#[%w_.%-]+$")) then invalid() end
            keys[#keys+1]=p[2];names[#keys]=p[3]
          elseif p[1]=="C" and #p==2 then
            local c={}
            for _,id in ipairs(split(p[2],",")) do
              local k=keys[num(id) or 0];if not k then invalid() end;c[#c+1]=k
            end
            if #c==0 then invalid() end
            cells[#cells+1]=c
          elseif p[1]=="R" and #p==4 then
            local id=num(p[2]) or 0;local k=keys[id];local n=tonumber(p[3]);local g={}
            local ss=split(p[4],",");if #ss~=9 then invalid() end
            for i=1,9 do local v=num(ss[i]);if not v then invalid() end;if v~=0 then if not cells[v] then invalid() end;g[i]=cells[v] end end
            if not add(k,n,names[id]~="" and names[id] or nameOf(k or ""),g) then invalid() end
          else invalid() end
        end
      else
        while l do
          local p=split(l,"|")
          if #p==4 then
            local ss=split(p[4],";")
            if #ss==9 then
              local g={} for i=1,9 do if ss[i]~="-" then g[i]=split(ss[i],",") end end
              add(p[1],tonumber(p[2]),p[3],g)
            end
          end
          l=h.readLine()
        end
      end
      h.close()
    end
  end
  return r,labels,total
end
local cfg,recipes,labels,total
-- LP typed-object methods are only used through the directly attached request pipe.
-- makeRequest(false) can use both Craft and Provide in this LP release.
-- A physical Firewall that blocks Crafting is mandatory. The API guard checks
-- that no reachable craftable items exist immediately before every request.
local function lpPipe(side)
  local p=peripheral.wrap(side)
  if not p or not p.getAvailableItems or not p.getCraftableItems or not p.makeRequest or not p.getItemAmount then
    fail("LP Request Pipe not readable on "..tostring(side)..". Connect directly; check LP Security Station CC access.")
  end
  return p
end
local function lpCraftables(p)
  local a=p.getCraftableItems()
  if type(a)~="table" then fail("Invalid LP craftable list. No request sent.") end
  local n=0;for _ in pairs(a) do n=n+1 end
  return n
end
local function lpGuard(p)
  local n=lpCraftables(p)
  if n~=0 then fail("LP SAFETY STOP: "..n.." craftable items visible. Block Crafting in the Firewall.") end
end
local function lpRead(p)
  local list=p.getAvailableItems()
  if type(list)~="table" then fail("Invalid LP available-item list.") end
  local amounts,objects,names={},{},{}
  for _,pair in pairs(list) do
    local ok,id,n=pcall(function()return pair.getValue1(),pair.getValue2() end)
    if not ok or not id or type(n)~="number" then fail("Unsupported LP item pair. No request sent.") end
    if n>0 then
      local item,damage,hasTag=id.getIdName(),id.getData(),id.hasTagCompound()
      if type(item)~="string" or type(damage)~="number" or type(hasTag)~="boolean" then fail("Unexpected LP item identity.") end
      if not hasTag and item~="minecraft:air" then
        local k=item.."@"..tostring(damage)
        amounts[k]=(amounts[k] or 0)+n;objects[k]=id
        local okName,label=pcall(function()return id.getName()end)
        names[k]=okName and type(label)=="string" and label or nameOf(k)
      end
    end
  end
  return amounts,objects,names
end
local function lpCheck(side)
  local p=lpPipe(side or "right")
  local craft=lpCraftables(p)
  print("LP visible craftable items: "..craft)
  local a,_,names=lpRead(p);local keys=sorted(a)
  print("LP available item types: "..#keys)
  for i=1,math.min(8,#keys) do local k=keys[i];print(names[k].." : "..a[k]) end
  if craft~=0 then printError("BLOCK CRAFTING at the Firewall. No requests are allowed.")
  else print("Crafting guard passed. Confirm physical firewall before lpsetup.") end
end
local function lpSetup(side)
  if side~="right" and side~="left" and side~="top" and side~="bottom" and side~="front" and side~="back" then fail("Usage: storage lpsetup right") end
  local p=lpPipe(side);lpGuard(p);local a=lpRead(p)
  print("LP reports "..#sorted(a).." item types; zero craftable items.")
  local b=choose("Select the Diamond Compartment directly attached to the Request Pipe:",cfg.stores,false)
  print("WARNING: the compartment must NOT also be an LP Provider/Supplier/Extractor.")
  print("Only this compartment is direct local storage in LP mode. Other configured stores are preserved for lpoff.")
  print("Firewall must be the ONLY path to LP crafting pipes. Providing allowed; Crafting BLOCKED.")
  write("Type BLOCKED to confirm the firewall is installed: ")
  if read()~="BLOCKED" then print("Cancelled. No LP requests enabled.");return end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP batch before changing settings.") end
  cfg.directStores=cfg.directStores or cfg.stores
  cfg.stores={b}
  cfg.previousWorkBuffer=cfg.workBuffer
  if cfg.workBuffer then cfg.workBuffer=b end
  cfg.lp={pipe=side,buffer=b,confirmed=true}
  saveConfig(cfg);print("LP stock-only source enabled. No request was sent.")
end
local function lpOff()
  if fs.exists(LP_PENDING) then fail("Resolve storage_lp_pending before switching LP mode.") end
  if cfg.directStores then cfg.stores=cfg.directStores;cfg.directStores=nil end
  if cfg.previousWorkBuffer then cfg.workBuffer=cfg.previousWorkBuffer;cfg.previousWorkBuffer=nil end
  cfg.lp=nil;saveConfig(cfg);print("LP mode disabled. Direct storage restored.")
end
local function lpClear()
  if not fs.exists(LP_PENDING) then print("No outstanding LP request.");return end
  local h=fs.open(LP_PENDING,"r");print(h.readAll());h.close()
  print("Only clear after verifying all outstanding LP deliveries have arrived or been cancelled.")
  write("Type CLEAR: ");if read()=="CLEAR" then fs.delete(LP_PENDING);print("Pending marker cleared.") end
end
local function countIn(ch,k)
  local n=0;for _,it in pairs(ilist(ch)) do if plain(it) and key(it)==k then n=n+it.count end end;return n
end
local function lpFetch(k,n,progress,id)
  if not cfg.lp or not cfg.lp.confirmed then fail("LP is not enabled.") end
  if fs.exists(LP_PENDING) then fail("Outstanding LP request. Check delivery; storage lpclear only after it is resolved.") end
  local p=lpPipe(cfg.lp.pipe)
  while n>0 do
    local amount=math.min(n,256)
    lpGuard(p)
    local have=p.getItemAmount(id)
    if type(have)~="number" or have<amount then fail("LP stock changed; need "..amount.." x "..nameOf(k)..". No extra craft requested.") end
    local base=countIn(cfg.lp.buffer,k)
    lpGuard(p)
    -- Durable marker before the request. Never resend automatically if it times out.
    local f=assert(fs.open(LP_PENDING,"w"));f.write(textutils.serialize({item=k,amount=amount,before=base,buffer=cfg.lp.buffer}));f.close()
    local ok,status=pcall(function()return p.makeRequest(id,amount,false)end)
    if not ok then fail("LP request result uncertain. Check compartment before clearing: "..tostring(status)) end
    if type(status)=="table" then status=status[1] end
    if status=="NO_POWER" or status=="MISSING" then fs.delete(LP_PENDING);fail("LP: "..status.." for "..nameOf(k)) end
    if status~="DONE" then fail("LP response uncertain: "..tostring(status)..". No automatic retry.") end
    local deadline=os.clock()+120
    local received=0
    repeat
      received=math.max(0,countIn(cfg.lp.buffer,k)-base)
      progress("LP: "..nameOf(k).." "..math.min(received,amount).."/"..amount)
      if received>=amount then break end
      if os.clock()>=deadline then fail("LP delivery timed out. Pending saved; do not retry until resolved.") end
      sleep(0.25)
    until false
    fs.delete(LP_PENDING);n=n-amount
  end
end
-- Only auto-select the user's named storage types, never arbitrary machines.
local function bulkStorageType(name)
  local n=name:lower()
  return n:find("ironchest",1,true) or n:find("crystal_chest",1,true)
      or n:find("crystalchest",1,true) or n:find("black_hole",1,true)
      or n:find("blackhole",1,true)
end
local function newStores(c)
  local existing={[c.output]=true}
  for _,n in ipairs(c.stores) do existing[n]=true end
  local good,skipped={},{}
  for _,name in ipairs(peripheral.getNames()) do
    if not existing[name] and bulkStorageType(name) then
      local m=methods(name)
      if m.list and m.pushItems and m.size then
        local ok,items=pcall(peripheral.call,name,"list")
        if ok and type(items)=="table" then
          local valid=true
          if name:lower():find("controller",1,true) then
            for _,item in pairs(items) do
              local id=type(item)=="table" and item.name or ""
              if id and (id:find("black_hole_unit",1,true) or id:find("black_hole_tank",1,true)) then
                valid=false;break
              end
            end
          end
          if valid then good[#good+1]=name else skipped[#skipped+1]=name.." (lists containers, not contents)" end
        else skipped[#skipped+1]=name.." (list failed)" end
      else skipped[#skipped+1]=name.." (missing list/pushItems/size)" end
    end
  end
  table.sort(good);table.sort(skipped)
  return good,skipped
end
local function addStores(c)
  if c.lp then fail("Run storage lpoff first. Direct stores cannot be added in LP mode.") end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP request first.") end
  local buffer=c.workBuffer or c.stores[1]
  -- Reserve the original first input compartment for all crafted intermediates.
  local m=methods(buffer)
  if buffer==c.output or not (m.list and m.pushItems and m.pullItems) then fail("Original input buffer is not accessible; check storage setup.") end
  local list,skipped=newStores(c)
  print("Input/work buffer: "..buffer)
  print("Output only: "..c.output)
  print("Existing storage: "..#c.stores.." | New storage: "..#list)
  for i,name in ipairs(list) do print(i..") "..name) end
  for _,name in ipairs(skipped) do print("SKIP "..name) end
  if #list==0 then print("No additional compatible storage found.");return end
  print("Only add YOUR Crystal Chests and Black Hole inventories.")
  write("Type ALL or numbers separated by spaces (CANCEL): ")
  local input=read():upper():match("^%s*(.-)%s*$")
  if input=="CANCEL" or input=="" then print("Cancelled.");return end
  local chosen={}
  if input=="ALL" then
    for _,n in ipairs(list) do chosen[#chosen+1]=n end
  else
    local used={}
    for token in input:gmatch("%S+") do
      local i=tonumber(token)
      if not i or i~=math.floor(i) or not list[i] then fail("Invalid selection. No storage changed.") end
      if not used[i] then used[i]=true;chosen[#chosen+1]=list[i] end
    end
  end
  if #chosen==0 then print("Cancelled.");return end
  c.workBuffer=buffer
  for _,name in ipairs(chosen) do c.stores[#c.stores+1]=name end
  saveConfig(c)
  print("Added "..#chosen.." storage inventories.")
  print("Total "..#c.stores.." | Output unchanged | Workers "..#c.workers)
  print("Run storage to view stock. Run addstores again for newly connected inventories.")
end
local function removeStore(c,name)
  if c.lp then fail("Run storage lpoff first.") end
  if not name or name=="" then fail("Usage: storage removestore PERIPHERAL_NAME") end
  if name==(c.workBuffer or c.stores[1]) or name==c.output then fail("Input/output cannot be removed here.") end
  for i,v in ipairs(c.stores) do
    if v==name then table.remove(c.stores,i);saveConfig(c);print("Removed "..name.." from configuration. No items moved.");return end
  end
  fail("Storage not configured: "..name)
end
local cacheMeta={}
local function snapshot(withLP)
  local counts,loc,tag,limits,disp={},{},{},{},{}
  for _,ch in ipairs(cfg.stores) do
    for slot,it in pairs(ilist(ch)) do
      if plain(it) and type(it.name)=="string" and type(it.count)=="number" and it.count>0 then
        local k=key(it)
        counts[k]=(counts[k] or 0)+it.count
        loc[k]=loc[k] or {};loc[k][#loc[k]+1]={ch=ch,slot=slot,count=it.count}
        if not cacheMeta[k] then
          local ok,meta=pcall(peripheral.call,ch,"getItemMeta",slot)
          if ok and type(meta)=="table" then
            cacheMeta[k]={ores=meta.ores or {},max=meta.maxCount or 1,display=meta.displayName or nameOf(k)}
          else cacheMeta[k]={ores={},max=1,display=nameOf(k)} end
        end
        local info=cacheMeta[k];limits[k]=info.max;disp[k]=info.display
        for o,v in pairs(info.ores or {}) do
          local ore=type(o)=="number" and v or o
          if type(ore)=="string" and v~=false then tag[ore]=tag[ore] or {};tag[ore][k]=true end
        end
      end
    end
  end
  local result={counts=counts,loc=loc,tag=tag,limits=limits,display=disp,lpCounts={},lpObjects={},lpDisplay={}}
  if withLP and cfg.lp then
    local p=lpPipe(cfg.lp.pipe);lpGuard(p)
    result.lpCounts,result.lpObjects,result.lpDisplay=lpRead(p)
    -- Reuse actual ore membership of previously observed items when now in LP.
    for k in pairs(result.lpCounts) do
      local info=cacheMeta[k]
      if info then
        for o,v in pairs(info.ores or {}) do
          local ore=type(o)=="number" and v or o
          if type(ore)=="string" and v~=false then tag[ore]=tag[ore] or {};tag[ore][k]=true end
        end
      end
    end
  end
  return result
end
-- Explicit OreDictionary fallbacks for vanilla items which may not yet be stocked.
local oreFallback={
  plankWood={"minecraft:planks@0","minecraft:planks@1","minecraft:planks@2","minecraft:planks@3","minecraft:planks@4","minecraft:planks@5"},
  logWood={"minecraft:log@0","minecraft:log@1","minecraft:log@2","minecraft:log@3","minecraft:log2@0","minecraft:log2@1"},
  stickWood={"minecraft:stick@0"},ingotIron={"minecraft:iron_ingot@0"},ingotGold={"minecraft:gold_ingot@0"},
  gemDiamond={"minecraft:diamond@0"},gemEmerald={"minecraft:emerald@0"},dustRedstone={"minecraft:redstone@0"},
  blockGlass={"minecraft:glass@0"},paneGlass={"minecraft:glass_pane@0"},chestWood={"minecraft:chest@0"},
  cobblestone={"minecraft:cobblestone@0"},stone={"minecraft:stone@0"},sand={"minecraft:sand@0","minecraft:sand@1"},
  coal={"minecraft:coal@0"},blockIron={"minecraft:iron_block@0"},blockGold={"minecraft:gold_block@0"},
  blockDiamond={"minecraft:diamond_block@0"},dustGlowstone={"minecraft:glowstone_dust@0"},gemQuartz={"minecraft:quartz@0"},
  paper={"minecraft:paper@0"},string={"minecraft:string@0"},leather={"minecraft:leather@0"},
}
local function candidates(alts,state,snap)
  local set={}
  for _,a in ipairs(alts) do
    if a:sub(1,1)=="#" then
      local o=a:sub(2);for k in pairs(snap.tag[o] or {}) do set[k]=true end
      for _,k in ipairs(oreFallback[o] or {}) do set[k]=true end
    elseif a:sub(-2)=="@*" then
      local prefix=a:sub(1,-2)
      for k in pairs(state.counts) do if k:sub(1,#prefix)==prefix then set[k]=true end end
      for k in pairs(recipes) do if k:sub(1,#prefix)==prefix then set[k]=true end end
      for k in pairs(state.lp or {}) do if k:sub(1,#prefix)==prefix then set[k]=true end end
      set[prefix.."0"]=true
    else set[a]=true end
  end
  local list=sorted(set)
  table.sort(list,function(a,b)
    local x,y=(state.counts[a] or 0)+(state.lp[a] or 0),(state.counts[b] or 0)+(state.lp[b] or 0)
    return x==y and a<b or x>y
  end)
  return list
end
local function clone(s)
  local c={counts={},ops={},lp={}}
  for k,v in pairs(s.counts) do c.counts[k]=v end
  for k,v in pairs(s.lp or {}) do c.lp[k]=v end
  for i,v in ipairs(s.ops) do c.ops[i]=v end
  return c
end
local function replace(s,c) s.counts=c.counts;s.ops=c.ops;s.lp=c.lp end
local function makePlan(out,n,force,snap)
  local s={counts={},ops={},lp={}};for k,v in pairs(snap.counts) do s.counts[k]=v end
  for k,v in pairs(snap.lpCounts or {}) do s.lp[k]=v end
  local tries=0
  local acquire
  local function craft(st,k,need,vis,depth)
    tries=tries+1
    if tries>4000 or depth>35 or #st.ops>750 then return false,"Recipe chain too complex" end
    if vis[k] then return false,"No raw stock for "..nameOf(k) end
    local rr=recipes[k]
    if not rr then return false,"Missing "..need.." x "..nameOf(k).." (no saved recipe)" end
    vis[k]=true;local last="No usable recipe: "..nameOf(k)
    for _,r in ipairs(rr) do
      local a=clone(st);local rounds=math.ceil(need/r.count);local selected={};local good=true
      if rounds>65536 then good=false;last="Batch too large" end
      for i=1,9 do
        if good and r.grid[i] then
          local cs=candidates(r.grid[i],a,snap);local got=false
          for _,v in ipairs(cs) do
            local b=clone(a);local ok,e=acquire(b,v,rounds,vis,depth+1)
            if ok then a=b;selected[i]=v;got=true;break else last=e end
          end
          if not got then good=false;if #cs==0 then last="Missing ingredient "..table.concat(r.grid[i]," / ") end end
        end
      end
      if good then
        a.ops[#a.ops+1]={out=k,count=r.count,rounds=rounds,grid=selected}
        a.counts[k]=(a.counts[k] or 0)+rounds*r.count-need
        replace(st,a);vis[k]=nil;return true
      end
      if tries>4000 then break end
    end
    vis[k]=nil;return false,last
  end
  acquire=function(st,k,need,vis,depth)
    local have=st.counts[k] or 0;local take=math.min(need,have)
    st.counts[k]=have-take;local shortage=need-take
    if shortage==0 then return true end
    local remote=math.min(shortage,st.lp[k] or 0)
    if remote>0 then
      st.lp[k]=st.lp[k]-remote;st.ops[#st.ops+1]={fetch=k,qty=remote}
      shortage=shortage-remote
    end
    if shortage==0 then return true end
    return craft(st,k,shortage,vis,depth)
  end
  local ok,e
  if force then ok,e=craft(s,out,n,{},0) else ok,e=acquire(s,out,n,{},0) end
  if not ok then return nil,e end
  local merged={}
  for _,o in ipairs(s.ops) do
    if o.fetch then
      local match
      for i=#merged,1,-1 do
        if not merged[i].fetch then break end
        if merged[i].fetch==o.fetch then match=merged[i];break end
      end
      if match then match.qty=match.qty+o.qty else merged[#merged+1]=o end
    else
      local prev=merged[#merged];local same=prev and not prev.fetch and prev.out==o.out and prev.count==o.count
      if same then for i=1,9 do if prev.grid[i]~=o.grid[i] then same=false;break end end end
      if same then prev.rounds=prev.rounds+o.rounds else merged[#merged+1]=o end
    end
  end
  return merged
end
local tokenCounter=0
local function token()
  tokenCounter=tokenCounter+1;return tostring(os.getComputerID())..":"..tostring(os.epoch and os.epoch("utc") or os.clock())..":"..tokenCounter
end
local function sendJobs(jobs,partial)
  local pending={};local replies={}
  for _,j in ipairs(jobs) do
    local t=token();j.msg.token=t;pending[t]=j
    if not rednet.send(j.worker.id,j.msg,PROTO) then fail("No modem for turtle "..j.worker.id) end
  end
  local deadline=os.clock()+(partial and 5 or 25)
  while next(pending) do
    local wait=deadline-os.clock();if wait<=0 then if partial then break end;fail("Worker timeout. STOP: check turtle contents before recovering.") end
    local from,m=rednet.receive(PROTO,wait)
    if not from then if partial then break end;fail("Worker timeout. STOP: check turtle contents before recovering.") end
    if type(m)=="table" and pending[m.token] and pending[m.token].worker.id==from then
      local job=pending[m.token];pending[m.token]=nil;replies[job.worker.id]=m
    end
  end
  return replies
end
local function onlineWorkers()
  local a={}
  for _,w in ipairs(cfg.workers) do
    if peripheral.isPresent(w.name) then
      local ok,id=pcall(peripheral.call,w.name,"getID")
      if ok and id==w.id then a[#a+1]=w end
    end
  end
  if #a==0 then fail("No configured connected Crafting Turtle. Run storage setup after hardware changes.") end
  local pings={}
  for _,t in ipairs(a) do pings[#pings+1]={worker=t,msg={op="ping"}} end
  local replies=sendJobs(pings,true);local ready={}
  for _,t in ipairs(a) do
    local r=replies[t.id]
    if r and r.ok and r.version==VERSION and type(r.inventory)=="table" and not next(r.inventory) then ready[#ready+1]=t end
  end
  if #ready==0 then fail("No empty 1.2 worker responded. Update/start storage turtle HOST_ID, or recover old items.") end
  return ready
end
local function workerInventory(w)
  local r=sendJobs({{worker=w,msg={op="inventory"}}})[w.id]
  if not r or not r.ok or r.version~=VERSION or type(r.inventory)~="table" then fail("Worker inventory unavailable on "..w.id) end
  return r.inventory
end
local function workerWave(w)
  local jobs={}
  for _,t in ipairs(w) do jobs[#jobs+1]={worker=t,msg={op="inventory"}} end
  local response=sendJobs(jobs);local inv={}
  for _,t in ipairs(w) do
    local r=response[t.id]
    if not r or not r.ok or r.version~=VERSION or type(r.inventory)~="table" then fail("Worker inventory unavailable on "..t.id) end
    inv[t.id]=r.inventory
  end
  return inv
end
-- Direct Plethora item transfer between the receiving compartment and workers.
local function moveKey(k,n,destination,toSlot,locations)
  local moved=0
  if locations then
    for _,l in ipairs(locations[k] or {}) do
      if l.count>0 and l.ch~=destination then
        local qty=math.min(n-moved,l.count)
        local got=tonumber(call(l.ch,"pushItems",destination,l.slot,qty,toSlot)) or 0
        l.count=l.count-got;moved=moved+got
        if got<qty then l.count=0 end
        if moved==n then return moved end
      end
    end
    return moved
  end
  for _,ch in ipairs(cfg.stores) do
    if ch~=destination then
      for slot,it in pairs(ilist(ch)) do
        if plain(it) and key(it)==k then
          local need=n-moved;if need<=0 then return moved end
          local amount=math.min(need,it.count)
          local count
          if toSlot then count=call(ch,"pushItems",destination,slot,amount,toSlot) else count=call(ch,"pushItems",destination,slot,amount) end
          moved=moved+(tonumber(count) or 0)
          if moved>=n then return moved end
        end
      end
    end
  end
  return moved
end
local function drain(w,items,skipVerify)
  items=items or workerInventory(w)
  for slot,it in pairs(items) do
    local left=it.count
    local destinations=cfg.workBuffer and {cfg.workBuffer} or cfg.stores
    for _,ch in ipairs(destinations) do
      if left>0 then
        local n=call(ch,"pullItems",w.name,slot,left)
        left=left-(tonumber(n) or 0)
      end
    end
    if left>0 then fail("Cannot pull all items from Turtle "..w.id..". Items remain in turtle. Check transfer paths and free space.") end
  end
  if not skipVerify and next(workerInventory(w)) then fail("Turtle not empty after collection: "..w.id) end
end
local stackable={
 ["minecraft:stick@0"]=64,["minecraft:crafting_table@0"]=64,["minecraft:chest@0"]=64,
 ["minecraft:furnace@0"]=64,["minecraft:torch@0"]=64,["minecraft:iron_ingot@0"]=64,
 ["minecraft:gold_ingot@0"]=64,["minecraft:iron_block@0"]=64,["minecraft:gold_block@0"]=64,
 ["minecraft:diamond_block@0"]=64,["minecraft:diamond@0"]=64,["minecraft:gold_nugget@0"]=64,
 ["minecraft:iron_nugget@0"]=64,["minecraft:glass_pane@0"]=64,["minecraft:glass@0"]=64,
 ["minecraft:redstone@0"]=64,["minecraft:redstone_block@0"]=64
}
for i=0,5 do stackable["minecraft:planks@"..i]=64 end
local function status(s) print(s) end
local function runOp(op,workers,progress)
  local rounds=op.rounds
  while rounds>0 do
    local snap=snapshot()
    local cap=math.min(64, math.max(1,math.floor(7*(snap.limits[op.out] or stackable[op.out] or 1)/op.count)))
    for _,k in pairs(op.grid) do cap=math.min(cap,snap.limits[k] or 1) end
    cap=math.max(1,cap)
    local jobs={}
    local prepared={}
    local initial=workerWave(workers)
    local ok,err=pcall(function()
      -- Spread even a small batch across only the number of workers necessary.
      for _,w in ipairs(workers) do
        if rounds<=0 then break end
        local n=math.min(cap,rounds);rounds=rounds-n
        if next(initial[w.id]) then fail("Turtle "..w.id.." is not empty") end
        local slots={};prepared[#prepared+1]=w
        for i,k in pairs(op.grid) do
          local sl=GRID[i]
          if moveKey(k,n,w.name,sl,snap.loc)~=n then fail("Transfer incomplete: "..nameOf(k)) end
          slots[sl]=k
        end
        jobs[#jobs+1]={worker=w,msg={op="craft",n=n,slots=slots},expected=n*op.count}
      end
      local loaded=workerWave(prepared)
      for _,j in ipairs(jobs) do
        local actual=loaded[j.worker.id];local slots=j.msg.slots;local n=j.msg.n
        for i=1,16 do
          if slots[i] then
            if not actual[i] or key(actual[i])~=slots[i] or actual[i].count~=n then fail("Wrong ingredient loaded in Turtle "..j.worker.id) end
          elseif actual[i] then fail("Unexpected extra item in Turtle "..j.worker.id) end
        end
      end
    end)
    if not ok then
      -- None of these workers have yet received a craft command.
      for _,w in ipairs(prepared) do pcall(drain,w) end
      fail(tostring(err))
    end
    progress("Crafting "..nameOf(op.out).." on "..#jobs.." turtles")
    local replies=sendJobs(jobs)
    local wrong
    for _,j in ipairs(jobs) do
      local r=replies[j.worker.id]
      if not r or type(r.inventory)~="table" then fail("Missing worker result. Stop and inspect turtle "..j.worker.id) end
      local amount=0
      for _,it in pairs(r.inventory) do if key(it)==op.out then amount=amount+it.count end end
      if not r.ok or amount~=j.expected then wrong=wrong or ("Recipe/result mismatch on "..j.worker.id..": "..tostring(r.reason or amount.." / "..j.expected)) end
      drain(j.worker,r.inventory,true)
    end
    local finished=workerWave(prepared)
    for _,w in ipairs(prepared) do if next(finished[w.id]) then fail("Turtle "..w.id.." still contains items") end end
    if wrong then fail(wrong..". Actual results returned to storage.") end
  end
end
local function deliver(k,n)
  local moved=moveKey(k,n,cfg.output)
  if moved~=n then fail("Delivered "..moved.."/"..n..". Output may be full; remaining items stay in storage.") end
end
local function execute(k,n,force,progress,preview)
  if not finite(n) then fail("Amount must be 1..4096") end
  local snap=snapshot(true);local plan,why=makePlan(k,n,force,snap)
  if not plan then fail(why) end
  local sum,fetches=0,0;for _,p in ipairs(plan) do if p.fetch then fetches=fetches+p.qty else sum=sum+p.rounds end end
  if preview then return #plan.." stages, "..sum.." crafts, "..fetches.." LP items" end
  if cfg.lp and fs.exists(LP_PENDING) then fail("Outstanding LP request: check delivery and use storage lpclear only after resolved.") end
  local w={}
  if sum>0 then
    w=onlineWorkers();progress(#w.." turtles ready")
  end
  for i,op in ipairs(plan) do
    progress("Stage "..i.."/"..#plan)
    if op.fetch then
      local id=snap.lpObjects[op.fetch];if not id then fail("LP identifier no longer available.") end
      lpFetch(op.fetch,op.qty,progress,id)
    else runOp(op,w,progress) end
  end
  deliver(k,n)
  return "Delivered "..n.." x "..nameOf(k)
end
local function learn(label)
  if label=="" or label:find("[|;\r\n]") or #label>72 then fail("Use a short recipe label without | or ;") end
  local w=cfg.workers[1];if not w then fail("No worker") end
  print("Learning on Turtle "..w.id..". Put ONE item into each correct grid slot.")
  local inv=workerInventory(w);local cells,slots={},{}
  for i,sl in ipairs(GRID) do
    local it=inv[sl]
    if it then if not plain(it) or it.count~=1 then fail("Use one plain ingredient per slot") end;cells[i]=key(it);slots[sl]=cells[i] else cells[i]="-" end
  end
  for sl in pairs(inv) do if not slots[sl] then fail("Clear slots outside 3x3 grid") end end
  if not next(slots) then fail("Turtle is empty") end
  print("This will craft one real recipe, consuming ingredients.");write("Type YES: ");if read()~="YES" then return end
  local res=sendJobs({{worker=w,msg={op="craft",n=1,slots=slots}}})[w.id]
  if not res.ok then fail(res.reason or "Craft failed") end
  local out,n
  for _,it in pairs(res.inventory or workerInventory(w)) do
    if not plain(it) then fail("NBT output not supported; collect the result manually") end
    local k=key(it);if out and out~=k then fail("Multiple outputs; collect them manually; recipe not saved") end
    out=k;n=(n or 0)+it.count
  end
  if not out or not n or n>64 then fail("Unexpected result") end
  local file=assert(fs.open(EXTRA,"a"));file.writeLine(out.."|"..n.."|"..label.."|"..table.concat(cells,";"));file.close()
  print("Saved "..nameOf(out)..". Result remains in Turtle. Run storage recover to store it.")
end
local function monitor()
  if cfg.monitor and peripheral.isPresent(cfg.monitor) then
    local m=peripheral.wrap(cfg.monitor);if m then pcall(m.setTextScale,0.5);return m end
  end
end
-- Friendly mod labels; the registry namespace remains authoritative on the ID line.
local modNames={
  minecraft="Minecraft",ic2="IndustrialCraft 2",forestry="Forestry",
  advancedsolars="Advanced Solars",industrialforegoing="Industrial Foregoing",
  logisticspipes="Logistics Pipes",computercraft="CC:Tweaked",computronics="Computronics",
  plethora="Plethora",projecte="ProjectE",ironchest="Iron Chests",irontanks="Iron Tanks",
  galacticraftcore="Galacticraft",galacticraftplanets="Galacticraft Planets",
  binniecore="Binnie Core",extrabees="Extra Bees",extratrees="Extra Trees",
  botany="Botany",genetics="Genetics",chisel="Chisel",chiselsandbits="Chisels & Bits",
  railcraft="Railcraft",thaumcraft="Thaumcraft",mystcraft="Mystcraft",
  microblockcbe="Forge Microblocks",wrcbe="Wireless Redstone",
  teslacorelib="Tesla Core Lib",modularforcefieldsystem="MFFS",
  stevescarts="Steve's Carts",enderstorage="Ender Storage",energycontrol="Energy Control",
  quark="Quark",akashictome="Akashic Tome",mocreatures="Mo' Creatures",
  additionalpipes="Additional Pipes",translocators="Translocators",
  graviSuit="GraviSuite",gravisuit="GraviSuite",zettaindustries="Zetta Industries",
}
local function modLabel(k)
  local ns=k:match("^([^:]+):") or "unknown"
  if ns:match("^buildcraft") then return "BuildCraft",ns end
  if ns:match("^projectred%-") then return "ProjectRed",ns end
  return modNames[ns] or ns,ns
end
local function itemRows(snap,filter,query,recipes,labels)
  local all,base,counts,variantCounts={},{},{},{}
  for k in pairs(recipes) do all[k]=true end
  for k in pairs(snap.counts) do all[k]=true end
  for k in pairs(snap.lpCounts) do all[k]=true end
  for k in pairs(all) do
    local label=snap.display[k] or snap.lpDisplay[k] or labels[k] or nameOf(k)
    local mod,ns=modLabel(k)
    local group=(mod.."|"..label):lower()
    local meta=k:match("@(%d+)$") or "0";local variant=group.."@"..meta
    base[k]={label=label,mod=mod,namespace=ns,group=group,meta=meta,variant=variant}
    counts[group]=(counts[group] or 0)+1
    variantCounts[variant]=(variantCounts[variant] or 0)+1
  end
  local q=query:lower();local words={}
  for word in q:gmatch("%S+") do words[#words+1]=word end
  local function matches(t)
    t=t:lower()
    for _,word in ipairs(words) do if not t:find(word,1,true) then return false end end
    return true
  end
  local rows={}
  for k,b in pairs(base) do
    local count=(snap.counts[k] or 0)+(snap.lpCounts[k] or 0)
    if (filter=="ALL" or filter=="STOCK" and count>0 or filter=="CRAFT" and recipes[k])
       and matches(b.label.." "..b.mod.." "..k) then
      local prefix=b.mod
      local suffix=""
      if counts[b.group]>1 then
        prefix=b.mod.."@"..b.meta
        if variantCounts[b.variant]>1 then suffix=" ("..(k:match("^[^:]+:(.-)@%d+$") or k)..")" end
      end
      rows[#rows+1]={k=k,label=b.label,mod=b.mod,namespace=b.namespace,count=count,
        title="["..prefix.."] "..b.label..suffix}
    end
  end
  table.sort(rows,function(a,b)
    if a.label~=b.label then return a.label<b.label end
    if a.mod~=b.mod then return a.mod<b.mod end
    return a.k<b.k
  end)
  return rows
end
local function renderUI()
  local mon=monitor()
  local screens={{d=term.current(),touch=false}}
  if mon then screens[#screens+1]={d=mon,touch=true} end
  local query="";local filter="ALL";local amount=1;local selected;local page=1;local message="Ready"
  local snap=snapshot(true);local rows={}
  local function update()
    rows=itemRows(snap,filter,query,recipes,labels)
    selected=math.min(selected or 1,math.max(1,#rows))
  end
  local function draw()
    for _,s in ipairs(screens) do
      local d=s.d;local w,h=d.getSize();local btn={}
      local function line(x,y,txt,fg,bg)
        if y<1 or y>h or x>w then return end
        d.setCursorPos(x,y);d.setTextColor(fg or colors.white);d.setBackgroundColor(bg or colors.black);d.write(tostring(txt):sub(1,w-x+1))
      end
      local function bar(y,txt,fg,bg) line(1,y,string.rep(" ",w),fg,bg);line(2,y,txt,fg,bg) end
      local function button(x,y,txt,action)
        if x+#txt-1<=w then line(x,y,txt,colors.black,colors.cyan);btn[#btn+1]={x=x,x2=x+#txt-1,y=y,act=action};return x+#txt+1 end
        return x
      end
      d.setBackgroundColor(colors.black);d.clear()
      bar(1,"TEKKIT  /  STORAGE & CRAFT",colors.yellow,colors.gray)
      bar(2,"RECIPES "..total.."  WORKERS "..#cfg.workers..(cfg.lp and "  LP STOCK" or ""),colors.lightGray,colors.black)
      local x=1;x=button(x,3," ALL ","all");x=button(x,3," STOCK ","stock");x=button(x,3," CRAFT ","craftfilter");x=button(x,3," SEARCH ","search")
      line(1,4,filter.." / "..(query~="" and query or "all items"),colors.cyan)
      local per=math.max(1,h-11);local first=(page-1)*per+1
      -- Terminal and monitor may have different rows; each uses its own page size.
      s.per=per;s.first=first
      for i=1,per do
        local idx=first+i-1;local r=rows[idx]
        if not r then break end
        local bg=idx==selected and colors.blue or (i%2==0 and colors.gray or colors.black)
        local marker=recipes[r.k] and "+" or " "
        local ct=tostring(r.count)
        line(1,4+i,string.rep(" ",w),colors.white,bg)
        local text=r.title
        if #text+#r.k+5<=w-#ct-4 then text=text.." ("..r.k..")" end
        line(1,4+i,marker.." "..text:sub(1,math.max(1,w-#ct-5)),colors.white,bg)
        line(math.max(1,w-#ct+1),4+i,ct,r.count>0 and colors.lime or colors.lightGray,bg)
        btn[#btn+1]={x=1,x2=w,y=4+i,act="row:"..idx}
      end
      local row=rows[selected]
      bar(h-6,row and ("ID: "..row.k) or "No item selected",colors.lightGray,colors.black)
      btn[#btn+1]={x=1,x2=w,y=h-6,act="details"}
      bar(h-5,row and (row.mod.." | "..row.label.." ("..row.count..")") or "No items",colors.yellow,colors.black)
      x=1;x=button(x,h-4," -1 ","minus");x=button(x,h-4," +1 ","plus");x=button(x,h-4," -64 ","minus64");x=button(x,h-4," +64 ","plus64");line(x,h-4,"QTY "..amount,colors.white)
      x=1;x=button(x,h-3," TAKE ","take");x=button(x,h-3," MAKE ","make");x=button(x,h-3," PLAN ","plan");x=button(x,h-3," REF ","refresh")
      x=1;x=button(x,h-2," PREV ","prev");x=button(x,h-2," NEXT ","next");line(x,h-2,"Page "..page.."  "..#rows.." items",colors.white)
      bar(h-1,message,colors.yellow,colors.black);line(1,h,"Q exit | S search | I ID | Enter get",colors.lightGray)
      s.buttons=btn
    end
  end
  local function showDetails(row)
    if not row then return end
    for _,s in ipairs(screens) do
      local d=s.d;local w,h=d.getSize();local y=1
      d.setBackgroundColor(colors.black);d.clear()
      local function put(t,fg)
        d.setTextColor(fg or colors.white)
        -- Wrap even long registry names instead of truncating the identifier.
        repeat
          if y>=h then return end
          d.setCursorPos(1,y);d.write(t:sub(1,w));t=t:sub(w+1);y=y+1
        until #t==0
      end
      put("ITEM DETAILS",colors.yellow)
      put(row.label,colors.white)
      put("MOD: "..row.mod,colors.cyan)
      put("ID: "..row.k,colors.white)
      local id,meta=row.k:match("^(.-)@(%d+)$")
      if id then put("Registry: "..id,colors.lightGray);put("Metadata: "..meta,colors.lightGray) end
      put("In stock: "..row.count,colors.lime)
      d.setTextColor(colors.cyan);d.setCursorPos(1,h);d.write(("Click or press a key to return"):sub(1,w))
    end
    while true do
      local e=os.pullEvent()
      if e=="key" or e=="mouse_click" or e=="monitor_touch" then break end
    end
  end
  local function currentPer(s) return (s and s.per) or screens[#screens].per or 1 end
  update()
  while true do
    draw()
    local ev,a,b,c=os.pullEvent()
    local action,ss
    if ev=="monitor_touch" and cfg.monitor==a then ss=screens[#screens];for _,z in ipairs(ss.buttons) do if c==z.y and b>=z.x and b<=z.x2 then action=z.act;break end end
    elseif ev=="mouse_click" then ss=screens[1];for _,z in ipairs(ss.buttons) do if c==z.y and b>=z.x and b<=z.x2 then action=z.act;break end end
    elseif ev=="key" then
      if a==keys.q then break elseif a==keys.s then action="search" elseif a==keys.i then action="details" elseif a==keys.enter then action="take" elseif a==keys.up then selected=math.max(1,selected-1);page=math.floor((selected-1)/currentPer(screens[1]))+1 elseif a==keys.down then selected=math.min(#rows,selected+1);page=math.floor((selected-1)/currentPer(screens[1]))+1 elseif a==keys.left then action="prev" elseif a==keys.right then action="next" end
    elseif ev=="mouse_scroll" then action=a>0 and "next" or "prev";ss=screens[1] end
    if action then
      if action:find("^row:") then selected=tonumber(action:sub(5))
      elseif action=="details" then showDetails(rows[selected])
      elseif action=="all" or action=="stock" or action=="craftfilter" then filter=action=="craftfilter" and "CRAFT" or action:upper();page=1;selected=1;update()
      elseif action=="search" then
        message="Type search at computer, Enter";draw();term.setBackgroundColor(colors.black);term.setTextColor(colors.white);term.setCursorPos(1,select(2,term.getSize()));term.clearLine();write("Search: ");query=read();page=1;selected=1;message="Ready";update()
      elseif action=="plus" then amount=math.min(4096,amount+1)
      elseif action=="minus" then amount=math.max(1,amount-1)
      elseif action=="plus64" then amount=math.min(4096,amount+64)
      elseif action=="minus64" then amount=math.max(1,amount-64)
      elseif action=="prev" then page=math.max(1,page-1)
      elseif action=="next" then page=math.min(math.max(1,math.ceil(#rows/currentPer(ss))),page+1)
      elseif action=="refresh" then cacheMeta={};local ok,v=pcall(snapshot,true);if ok then snap=v;message="Inventory refreshed";update() else message=tostring(v) end
      elseif action=="make" or action=="take" or action=="plan" then
        local r=rows[selected]
        if r then
          message="Planning "..r.label;draw()
          local ok,v=pcall(execute,r.k,amount,action=="make",function(t)message=t;draw() end,action=="plan")
          message=ok and tostring(v) or ("ERROR: "..tostring(v))
          if action~="plan" then local success,vv=pcall(snapshot,true);if success then snap=vv;update() end end
        end
      end
    end
  end
  term.setBackgroundColor(colors.black);term.setTextColor(colors.white);term.clear();term.setCursorPos(1,1)
  if mon then mon.setBackgroundColor(colors.black);mon.clear() end
end
local function main()
  if args[1]=="setup" then setup();return end
  if args[1]=="lpcheck" then lpCheck(args[2] or "right");return end
  cfg=getConfig();wired()
  if args[1]=="lpsetup" then lpSetup(args[2] or "right");return
  elseif args[1]=="lpoff" then lpOff();return
  elseif args[1]=="lpclear" then lpClear();return
  elseif args[1]=="addstores" then addStores(cfg);return
  elseif args[1]=="removestore" then removeStore(cfg,args[2]);return end
  recipes,labels,total=loadDB()
  if total==0 then fail("Missing storage_recipes.db on host. Copy it next to storage.lua.") end
  if args[1]=="learn" then learn(table.concat(args," ",2));return
  elseif args[1]=="recover" then
    print("Only use after all workers are idle. Moves every item in configured turtles into selected storage.")
    write("Type YES: ");if read()=="YES" then for _,w in ipairs(cfg.workers) do drain(w) end;print("Recovered.") end;return
  elseif args[1]=="workers" then
    local jobs={}
    for _,w in ipairs(cfg.workers) do if peripheral.isPresent(w.name) then jobs[#jobs+1]={worker=w,msg={op="inventory"}} end end
    local replies=sendJobs(jobs,true)
    for _,w in ipairs(cfg.workers) do
      local r=replies[w.id];local st
      if not r then st="offline/not running" elseif r.version~=VERSION then st="old worker version" elseif type(r.inventory)~="table" then st="inventory unavailable" elseif next(r.inventory) then st="not empty" else st="ready" end
      print(w.name.." ID "..w.id.." : "..st)
    end
    return
  elseif args[1]=="status" then
    print("Host "..os.getComputerID().." / "..HOST_VERSION.."; "..total.." recipes")
    if cfg.lp then print("LP stock input "..cfg.lp.pipe.." -> "..cfg.lp.buffer) end
    for _,w in ipairs(cfg.workers) do print(w.id.." "..w.name.." "..(peripheral.isPresent(w.name) and "connected" or "missing")) end
    print("Storage inventories: "..#cfg.stores)
    print("Input/work buffer: "..(cfg.workBuffer or cfg.stores[1]))
    print("Output: "..cfg.output)
    return
  elseif args[1]=="craft" or args[1]=="take" or args[1]=="plan" then
    local k=args[2] or "";if not k:find("@",1,true) then k=k.."@0" end
    print(execute(k,tonumber(args[3]) or 1,args[1]=="craft",status,args[1]=="plan"));return
  end
  renderUI()
end
if rawget(_G,"STORAGE_TEST") then return {loadDB=loadDB,itemRows=itemRows,newStores=newStores,addStores=addStores,removeStore=removeStore,makePlan=function(s,r,l) recipes=r;labels=l;return makePlan(s.key,s.n,s.force,s.snap) end,main=main,execute=execute,setConfig=function(c,r,l)cfg=c;recipes=r;labels=l end,snapshot=snapshot,runOp=runOp,lpRead=lpRead,lpGuard=lpGuard,lpFetch=lpFetch} end
local ok,e=pcall(main)
if not ok then printError(tostring(e)) end
