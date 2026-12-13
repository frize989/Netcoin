local P=dofile("netcoin/lib/protocol.lua")
local V=dofile("netcoin/lib/validation.lua")
local function ask(s) write(s); return read() end
local side,err=P.open(); if not side then print(err); return end
local server=tonumber(ask("Server ID: ")); if not server then return end
local function req(a,p,s)
  local r,e=P.send(server,a,p,s,"pocket",12)
  if not r then return nil,e end
  if not r.success then return nil,r.error end
  return r.payload
end
local token,address,name
while not token do
  term.clear(); term.setCursorPos(1,1)
  print("NETCoin Pocket")
  print("1 Login  2 Register")
  local c=read()
  if c=="1" then
    local u=ask("User: "); local pw=ask("Password: ")
    local r,e=req("login",{username=u,password=pw})
    if r then token=r.session; address=r.address; name=r.name else print(e); sleep(2) end
  elseif c=="2" then
    local u=ask("User: "); local pw=ask("Password: ")
    local r,e=req("register",{username=u,password=pw})
    print(r and ("Wallet: "..r.address) or e); sleep(3)
  else return end
end
while true do
  term.clear(); term.setCursorPos(1,1)
  print("NETCoin Pocket")
  print(name)
  print("1 Balance")
  print("2 Send")
  print("3 History")
  print("4 Address")
  print("5 Exit")
  local c=read()
  if c=="1" then
    local r,e=req("balance",{},token)
    print(r and ("Balance: "..r.balance/10000) or e); read()
  elseif c=="2" then
    local to=ask("To: "); local amount=tonumber(ask("NTC: "))
    if V.address(to) and amount and amount>0 then
      local yes=ask("Confirm? type YES: ")
      if yes=="YES" then
        local r,e=req("transfer",{to=to,amount=math.floor(amount*10000)},token)
        print(r and "Sent" or e)
      end
    else print("Invalid input") end
    read()
  elseif c=="3" then
    local r,e=req("history",{limit=8},token)
    if r then for _,t in ipairs(r.items) do print(t.kind.." "..t.amount/10000) end else print(e) end
    read()
  elseif c=="4" then print(address); read()
  elseif c=="5" then req("logout",{},token); return end
end
