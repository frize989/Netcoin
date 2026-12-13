-- NETCoin auto-update and launch. CC:Tweaked runs root startup.lua on boot.
local updater="netcoin/update.lua"
if fs.exists(updater) then
  shell.run(updater)
else
  print("NETCoin updater missing. Run installer.")
  return
end

local path="netcoin/config"
if not fs.exists(path) then print("NETCoin config missing."); return end
local h=fs.open(path,"r")
local raw=h.readAll(); h.close()
local ok,cfg=pcall(textutils.unserialize,raw)
if not ok or type(cfg)~="table" or type(cfg.app)~="string" then
  print("NETCoin config invalid."); return
end
local allowed={
  server="netcoin/server.lua",
  wallet="netcoin/wallet.lua",
  pocket="netcoin/pocket.lua",
  miner="netcoin/miner.lua",
  admin="netcoin/admin.lua",
  explorer="netcoin/explorer.lua",
  exchange="netcoin/exchange.lua"
}
local app=allowed[cfg.app]
if not app or not fs.exists(app) then
  print("NETCoin app not installed: "..tostring(cfg.app))
  return
end
shell.run(app)
