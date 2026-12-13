local P=dofile("netcoin/lib/protocol.lua")
local side,err=P.open(); if not side then print(err); return end
write("Server ID: "); local server=tonumber(read()); if not server then return end
write("Username: "); local u=read(); write("Password: "); local pw=read("*")
local r,e=P.send(server,"login",{username=u,password=pw},nil,"desktop",15)
if not r or not r.success then print(e or (r and r.error)); return end
local s=r.payload.session
while true do
  local x,er=P.send(server,"network_stats",{},s,"desktop",15)
  term.clear(); term.setCursorPos(1,1)
  print("NETCoin Explorer")
  if x and x.success then
    local d=x.payload; local q=d.supply
    print("Supply: "..q.circulating/10000.." / "..q.max/10000.." NTC")
    print("Minted: "..q.minted/10000)
    print("Burned: "..q.burned/10000)
    print("Wallets: "..d.wallets)
    print("Transactions: "..d.transactions)
    print("Blocks: "..d.blocks)
    print("Active miners: "..d.miners)
    print("Difficulty: "..d.difficulty)
    print("Reward: "..d.reward/10000.." NTC")
  else print(er or (x and x.error) or "Unavailable") end
  print("Press Enter to refresh; Ctrl+T to exit")
  read()
end
