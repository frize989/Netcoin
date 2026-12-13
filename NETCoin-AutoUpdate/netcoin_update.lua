-- NETCoin updater bootstrap. Installed as netcoin/update.lua.
local CONFIG = "netcoin/config"
local MANIFEST = "manifest.txt"
local function read(path)
  if not fs.exists(path) then return nil end
  local h=fs.open(path,"r"); if not h then return nil end
  local s=h.readAll(); h.close(); return s
end
local cfgText=read(CONFIG)
if not cfgText then print("NETCoin: missing config; run install.lua"); return false end
local ok,cfg=pcall(textutils.unserialize,cfgText)
if not ok or type(cfg)~="table" or type(cfg.base)~="string"
  or type(cfg.role)~="string" then
  print("NETCoin: invalid config"); return false
end
if not http then print("NETCoin: HTTP API disabled; update skipped"); return false end

local function fetch(url)
  local good,res=pcall(http.get,url,nil,true)
  if not good or not res then return nil end
  local body=res.readAll(); res.close()
  return body
end

local manifestBody=fetch(cfg.base.."/manifest.txt")
if not manifestBody then
  print("NETCoin: cannot fetch manifest; using installed files")
  return false
end

local sections,active={},nil
for line in manifestBody:gmatch("[^\r\n]+") do
  line=line:gsub("^%s+",""):gsub("%s+$","")
  if line:match("^%[.+%]$") then
    active=line:sub(2,-2); sections[active]={}
  elseif active and line~="" and not line:match("^#") then
    if not line:find("%.%.",1,true) and not line:match("^/") then
      sections[active][#sections[active]+1]=line
    end
  end
end
local files={}
for _,p in ipairs(sections.common or {}) do files[#files+1]=p end
for _,p in ipairs(sections[cfg.role] or {}) do files[#files+1]=p end
if #files==0 then print("NETCoin: no files listed for role "..cfg.role); return false end

local updated,failed=0,0
for _,rel in ipairs(files) do
  local body=fetch(cfg.base.."/"..rel)
  if not body then
    print("Update failed: "..rel); failed=failed+1
  else
    local path="netcoin/"..rel
    local dir=fs.getDir(path)
    if dir~="" then fs.makeDir(dir) end
    local tmp=path..".update_tmp"
    local h=fs.open(tmp,"w")
    if not h then
      print("Cannot write: "..path); failed=failed+1
    else
      h.write(body); h.close()
      if fs.exists(path) then fs.delete(path) end
      fs.move(tmp,path)
      updated=updated+1
    end
  end
end
print("NETCoin update: "..updated.." updated, "..failed.." failed")
return failed==0
