local P={NAME="netcoin_v1",VERSION=1}
local V=dofile("netcoin/lib/validation.lua")
local counter=0
local function id()
  counter=counter+1
  return ("%x-%x-%x"):format(os.epoch("utc"),os.getComputerID(),counter)
end
function P.open()
  local sides={"top","bottom","left","right","front","back"}
  for _,s in ipairs(sides) do
    if peripheral.getType(s)=="modem" then
      if not rednet.isOpen(s) then rednet.open(s) end
      return s
    end
  end
  return nil,"No modem attached"
end
function P.make(action,payload,session,device)
  return {protocol="NETC",version=1,request_id=id(),action=action,
    payload=payload or {},session=session,device=device or "desktop"}
end
function P.send(server,action,payload,session,device,timeout)
  local m=P.make(action,payload,session,device)
  rednet.send(server,m,P.NAME)
  local timer=os.startTimer(timeout or 10)
  while true do
    local ev,a,b,c=os.pullEvent()
    if ev=="rednet_message" and a==server and c==P.NAME
      and type(b)=="table" and b.request_id==m.request_id then
      return b
    elseif ev=="timer" and a==timer then return nil,"Server timeout"
    end
  end
end
function P.reply(target, requestID, success, payload, err)
  rednet.send(target, {
    protocol = "NETC",
    version = P.VERSION,
    request_id = requestID,
    success = success == true,
    payload = payload or {},
    error = err
  }, P.NAME)
end
function P.valid(m) return V.request(m) end
return P
