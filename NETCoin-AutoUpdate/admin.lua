local P=dofile("netcoin/lib/protocol.lua")
local side,err=P.open(); if not side then print(err); return end
write("Server ID: "); local server=tonumber(read()); if not server then return end
write("Admin username: "); local u=read()
write("Password: "); local pw=read("*")
local r,e=P.send(server,"login",{username=u,password=pw},nil,"desktop",15)
if not r or not r.success or r.payload.role~="admin" then print(e or (r and r.error) or "Admin login required"); return end
local s=r.payload.session
local function req(a,p)
  local x,er=P.send(server,a,p,s,"desktop",15)
  if not x then print(er) elseif not x.success then print(x.error) else print("OK") end
end
while true do
  print("NETCoin Admin")
  print("1 Mint 2 Burn 3 Block 4 Unblock 5 Settings 6 Backup 7 Exit")
  local c=read()
  if c=="1" or c=="2" then
    write("Wallet address: "); local a=read()
    write("Amount NTC: "); local n=tonumber(read())
    if n and n>0 then req(c=="1" and "admin_mint" or "admin_burn",{address=a,amount=math.floor(n*10000)}) end
  elseif c=="3" or c=="4" then
    write("Wallet address: "); local a=read()
    req(c=="3" and "admin_block" or "admin_unblock",{address=a})
  elseif c=="5" then
    write("Fee basis points (50=0.5%): "); local f=tonumber(read())
    write("Difficulty (1-5): "); local d=tonumber(read())
    write("Base reward in atomic units: "); local rw=tonumber(read())
    req("admin_settings",{fee_bps=f,difficulty=d,reward=rw})
  elseif c=="6" then req("admin_backup",{})
  elseif c=="7" then return end
end
