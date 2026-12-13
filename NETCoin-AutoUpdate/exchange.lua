local P=dofile("netcoin/lib/protocol.lua")
local side,err=P.open(); if not side then print(err); return end
write("Server ID: "); local server=tonumber(read()); if not server then return end
write("Username: "); local u=read(); write("Password: "); local pw=read("*")
local r,e=P.send(server,"login",{username=u,password=pw},nil,"desktop",15)
if not r or not r.success then print(e or (r and r.error)); return end
local s=r.payload.session
while true do
  print("NETCoin Exchange (order board)")
  print("1 List orders 2 Place order 3 Cancel order 4 Exit")
  local c=read()
  if c=="1" then
    local x,er=P.send(server,"exchange_list",{},s,"desktop",15)
    if x and x.success then
      for id,o in pairs(x.payload.orders) do
        print(id.." "..o.side.." "..o.amount/10000.." NTC @ "..o.price/10000)
      end
    else print(er or (x and x.error)) end
  elseif c=="2" then
    write("Side buy/sell: "); local side2=read()
    write("Amount NTC: "); local a=tonumber(read())
    write("Limit price (NTC units): "); local p=tonumber(read())
    if a and p then
      local z,ze=P.send(server,"exchange_place",
        {side=side2,amount=math.floor(a*10000),price=math.floor(p*10000)},s,"desktop",15)
      print(z and z.success and ("Order "..z.payload.order_id) or (ze or (z and z.error)))
    end
  elseif c=="3" then
    write("Order ID: "); local id=read()
    local z,ze=P.send(server,"exchange_cancel",{order_id=id},s,"desktop",15)
    print(z and z.success and "Cancelled" or (ze or (z and z.error)))
  elseif c=="4" then return end
end
