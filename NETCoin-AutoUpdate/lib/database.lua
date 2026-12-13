local DB={}
local path="netcoin/data/ledger.db"
local bak="netcoin/backups/ledger.bak"
local state
local function defaults()
  return {version=1,meta={minted=0,burned=0,txid=0,block=0,fees=0,
    treasury=0,processed={}},users={},tx={},blocks={},jobs={},orders={},
    settings={max_supply=10000000000,fee_bps=50,reward=500000,
      halving=10000,difficulty=1,admin={}}}
end
local function read(p)
  if not fs.exists(p) then return nil end
  local h=fs.open(p,"r"); if not h then return nil end
  local s=h.readAll(); h.close()
  local ok,t=pcall(textutils.unserialize,s)
  if ok and type(t)=="table" then return t end
end
local function valid(t)
  if type(t)~="table" or t.version~=1 then return false end
  for _,k in ipairs({"meta","users","tx","blocks","jobs","orders","settings"}) do
    if type(t[k])~="table" then return false end
  end
  local m=t.meta
  return type(m.minted)=="number" and type(m.burned)=="number"
    and m.minted>=m.burned and m.minted<=t.settings.max_supply
end
function DB.load()
  fs.makeDir("netcoin/data"); fs.makeDir("netcoin/backups")
  state=read(path)
  if not valid(state) then
    state=read(bak)
    if valid(state) then DB.save()
    elseif fs.exists(path) or fs.exists(bak) then
      state=nil; return false,"Ledger and backup invalid; refusing to reset"
    else state=defaults(); DB.save()
    end
  end
  return true
end
function DB.get() return state end
function DB.save()
  if not state then return false,"No state" end
  local tmp=path..".tmp"
  local h=fs.open(tmp,"w"); if not h then return false,"Cannot write ledger" end
  h.write(textutils.serialize(state)); h.close()
  if fs.exists(bak) then fs.delete(bak) end
  if fs.exists(path) then fs.copy(path,bak) end
  if fs.exists(path) then fs.delete(path) end
  fs.move(tmp,path)
  return true
end
function DB.atomic(fn)
  local snapshot=textutils.serialize(state)
  local ok,a,b=pcall(fn,state)
  if not ok or a==false then
    state=textutils.unserialize(snapshot)
    return false,ok and b or tostring(a)
  end
  local saved,err=DB.save()
  if not saved then state=textutils.unserialize(snapshot); return false,err end
  return true,a,b
end
function DB.backup()
  local name="netcoin/backups/ledger_"..os.date("%Y%m%d_%H%M%S")..".bak"
  local h=fs.open(name,"w"); if not h then return false,"Cannot create backup" end
  h.write(textutils.serialize(state)); h.close()
  return true,name
end
return DB
