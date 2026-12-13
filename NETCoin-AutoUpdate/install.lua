print("NETCoin installer + auto-updater")
if not http then print("HTTP API is disabled in CC:Tweaked config."); return end
write("GitHub raw base URL: ")
local base=read():gsub("/+$","")
if not base:match("^https://raw%.githubusercontent%.com/") then
  print("Use https://raw.githubusercontent.com/USER/REPO/BRANCH")
  return
end
print("Device role:")
print("1 Server  2 Desktop wallet  3 Pocket  4 Admin  5 Explorer  6 Exchange")
write("> "); local c=read()
local roles={
 ["1"]={"server","server"},
 ["2"]={"desktop","wallet"},
 ["3"]={"pocket","pocket"},
 ["4"]={"admin","admin"},
 ["5"]={"explorer","explorer"},
 ["6"]={"exchange","exchange"}
}
local selected=roles[c]
if not selected then print("Invalid choice"); return end
local role,app=selected[1],selected[2]
if role=="desktop" then
  print("Desktop startup app: 1 Wallet  2 Miner")
  write("> "); app=read()=="2" and "miner" or "wallet"
end
if role=="server" then app="server" end

fs.makeDir("netcoin"); fs.makeDir("netcoin/lib")
fs.makeDir("netcoin/data"); fs.makeDir("netcoin/backups")
local cfg={base=base,role=role,app=app}
local h=fs.open("netcoin/config","w")
h.write(textutils.serialize(cfg)); h.close()

local function fetch(url)
  local good,res=pcall(http.get,url,nil,true)
  if not good or not res then return nil end
  local body=res.readAll(); res.close(); return body
end
local body=fetch(base.."/netcoin_update.lua")
if not body then print("Cannot download updater; check repository files."); return end
h=fs.open("netcoin/update.lua","w"); h.write(body); h.close()

-- Install startup bootstrap in the computer root.
body=fetch(base.."/startup.lua")
if not body then print("Cannot download startup.lua"); return end
h=fs.open("startup.lua","w"); h.write(body); h.close()

print("Initial update...")
shell.run("netcoin/update.lua")
print("NETCoin installed.")
print("Reboot to start "..app.." automatically.")
