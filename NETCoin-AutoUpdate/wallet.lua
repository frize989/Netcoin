local P=dofile("netcoin/lib/protocol.lua")
local UI=dofile("netcoin/lib/ui.lua")
local V=dofile("netcoin/lib/validation.lua")
local side,err=P.open(); if not side then print(err); return end
local server=tonumber(UI.input("Server computer ID: "))
if not server then print("Invalid server ID"); return end
local session,address,name
local function call(a,p)
  local r,e=P.send(server,a,p,session,"desktop",15)
  if not r then return nil,e end
  if not r.success then return nil,r.error end
  return r.payload
end
local function login()
  UI.clear("Login")
  local u=UI.input("Username: ")
  local pw=UI.input("Password: ",true)
  local r,e=P.send(server,"login",{username=u,password=pw},nil,"desktop",15)
  if not r or not r.success then print(e or (r and r.error) or "Login failed"); UI.pause(); return false end
  session=r.payload.session; address=r.payload.address; name=r.payload.name
  return true
end
while not session do
  UI.clear("NETCoin")
  print("1. Login"); print("2. Register"); print("3. Exit")
  local c=read()
  if c=="1" then login()
  elseif c=="2" then
    local u=UI.input("Username: "); local pw=UI.input("Password (8+): ",true)
    local r,e=P.send(server,"register",{username=u,password=pw},nil,"desktop",15)
    print(r and r.success and ("Created: "..r.payload.address) or (e or (r and r.error) or "Failed")); UI.pause()
  elseif c=="3" then return end
end
while true do
  UI.clear("Wallet: "..name)
  print("Address: "..address)
  local b,e=call("balance",{})
  if b then print("Balance: "..string.format("%.4f NTC",b.balance/10000))
  else print("Balance error: "..tostring(e)) end
  print(""); print("1. Refresh  2. Send  3. History  4. Logout")
  local c=read()
  if c=="2" then
    local to=UI.input("Recipient address: ")
    local amount=tonumber(UI.input("Amount (NTC): "))
    if V.address(to) and amount and amount>0 then
      local units=math.floor(amount*10000+0.5)
      print("Send "..(amount).." NTC to "..to.."?")
      if UI.input("Type YES to confirm: ")=="YES" then
        local r,er=call("transfer",{to=to,amount=units})
        print(r and "Transfer sent" or tostring(er))
      end
    else print("Invalid input") end
    UI.pause()
  elseif c=="3" then
    local h,he=call("history",{limit=15})
    if h then for _,t in ipairs(h.items) do print(t.id.." "..t.kind.." "..t.amount/10000) end
    else print(he) end
    UI.pause()
  elseif c=="4" then call("logout",{}); session=nil; return
  end
end
