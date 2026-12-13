local DB=dofile("netcoin/lib/database.lua")
local E=dofile("netcoin/lib/economy.lua")
local P=dofile("netcoin/lib/protocol.lua")
local V=dofile("netcoin/lib/validation.lua")
local SHA=dofile("netcoin/lib/sha256.lua")
local function randhex(n)
  local t={}
  for i=1,n do t[i]=("%02x"):format(math.random(0,255)) end
  return table.concat(t)
end
local function passwordHash(salt,password) return SHA.hex(salt..":"..password) end
local function findByName(db,name)
  for _,u in pairs(db.users) do if u.name==name then return u end end
end
local function newAddress()
  return "NTC-"..randhex(12):upper()
end
local function session()
  return randhex(32)
end
local ok,err=DB.load()
if not ok then error(err) end
local db=DB.get()
if not db.meta.initialized then
  print("NETCoin first-time setup")
  local name
  repeat name=read("Admin username: ") until V.username(name)
  local pass
  repeat pass=read("Admin password (8+ chars): ",true) until V.password(pass)
  local salt=randhex(16)
  local u={name=name,address=newAddress(),salt=salt,
    password_hash=passwordHash(salt,pass),balance=0,blocked=false,role="admin"}
  db.users[name:lower()]=u
  db.settings.admin={ [name:lower()]=true }
  db.meta.initialized=true
  DB.save()
  print("Admin wallet: "..u.address)
end
local sessions={}
local jobs={}
local lastRequest={}
local function respond(id,msg,rid,success,payload,err)
  P.reply(id,rid,success,payload,err)
end
local function auth(msg)
  local s=sessions[msg.session or ""]
  if not s or s.expires<os.epoch("utc") then return nil end
  s.expires=os.epoch("utc")+900000
  return s
end
local function admin(s) return s and s.role=="admin" end
local function action(id,m)
  local p=m.payload or {}
  local s=auth(m)
  if m.action=="register" then
    if not V.username(p.username) or not V.password(p.password) then return false,nil,"Invalid username/password" end
    local key=p.username:lower()
    if db.users[key] then return false,nil,"Username already exists" end
    local salt=randhex(16); local address=newAddress()
    local u={name=p.username,address=address,salt=salt,
      password_hash=passwordHash(salt,p.password),balance=0,blocked=false,role="user"}
    local saved,e=DB.atomic(function(d) d.users[key]=u; return true end)
    if not saved then return false,nil,e end
    return true,{address=address},"Registered"
  elseif m.action=="login" then
    if not V.username(p.username) or not V.password(p.password) then return false,nil,"Invalid credentials" end
    local u=findByName(db,p.username)
    if not u or u.blocked or passwordHash(u.salt,p.password)~=u.password_hash then
      return false,nil,"Login failed"
    end
    local token=session()
    sessions[token]={name=u.name,address=u.address,role=u.role,expires=os.epoch("utc")+900000}
    return true,{session=token,address=u.address,role=u.role,name=u.name}
  end
  if not s then return false,nil,"Authentication required" end
  local u=E.find(db,s.address)
  if not u or u.blocked then return false,nil,"Account unavailable" end
  if m.action=="logout" then sessions[m.session]=nil; return true,{} end
  if m.action=="balance" then return true,{balance=u.balance,address=u.address,fee_bps=db.settings.fee_bps} end
  if m.action=="transfer" then
    local to=p.to; local amount=p.amount
    if not V.address(to) or not V.int(amount,1,db.settings.max_supply) then return false,nil,"Invalid recipient or amount" end
    local saved,e=DB.atomic(function(d) return E.transfer(d,s.address,to,amount,m.request_id) end)
    if not saved then return false,nil,e end
    return true,{message="Transfer accepted"}
  elseif m.action=="history" then return true,{items=E.history(db,s.address,tonumber(p.limit) or 20)}
  elseif m.action=="network_stats" then
    local count=0; for _ in pairs(db.users) do count=count+1 end
    local miners=0; for _,v in pairs(db.miners) do if v.active then miners=miners+1 end end
    return true,{supply=E.supply(db),wallets=count,transactions=db.meta.txid,
      blocks=db.meta.block,miners=miners,difficulty=db.settings.difficulty,
      reward=math.floor(db.settings.reward/(2^math.floor(db.meta.block/db.settings.halving)))}
  elseif m.action=="mining_job" then
    if m.device=="pocket" then return false,nil,"Pocket devices cannot mine" end
    local jobid=randhex(12); local challenge=randhex(24)..":"..db.meta.block..":"..s.address
    jobs[jobid]={owner=s.address,challenge=challenge,expires=os.epoch("utc")+120000,used=false}
    db.miners[s.address]={active=true,last=os.epoch("utc")}
    return true,{job_id=jobid,challenge=challenge,difficulty=db.settings.difficulty}
  elseif m.action=="mining_submit" then
    if m.device=="pocket" then return false,nil,"Pocket devices cannot mine" end
    local j=jobs[p.job_id]
    if not j or j.owner~=s.address or j.used or j.expires<os.epoch("utc") then return false,nil,"Invalid/expired job" end
    if not V.int(p.nonce,0,2147483647) then return false,nil,"Invalid nonce" end
    local hash=SHA.hex(j.challenge..":"..p.nonce)
    if hash:sub(1,db.settings.difficulty)~=string.rep("0",db.settings.difficulty) then return false,nil,"Invalid proof" end
    j.used=true
    local saved,e=DB.atomic(function(d)
      local r,re=E.reward(d,s.address)
      if not r then return false,re end
      d.meta.block=d.meta.block+1
      d.blocks[#d.blocks+1]={height=d.meta.block,hash=hash,miner=s.address,time=os.epoch("utc")}
      return true
    end)
    if not saved then return false,nil,e end
    return true,{hash=hash,reward=math.floor(db.settings.reward/(2^math.floor((db.meta.block-1)/db.settings.halving)))}
  elseif m.action:match("^admin_") then
    if not admin(s) then return false,nil,"Admin only" end
    if m.action=="admin_mint" then
      if not V.address(p.address) or not V.int(p.amount,1,db.settings.max_supply) then return false,nil,"Invalid input" end
      local saved,e=DB.atomic(function(d) return E.mint(d,p.address,p.amount,"admin") end)
      return saved,{ok=saved},e
    elseif m.action=="admin_burn" then
      if not V.address(p.address) or not V.int(p.amount,1,db.settings.max_supply) then return false,nil,"Invalid input" end
      local saved,e=DB.atomic(function(d) return E.burn(d,p.address,p.amount) end)
      return saved,{ok=saved},e
    elseif m.action=="admin_block" or m.action=="admin_unblock" then
      local target
      for _,x in pairs(db.users) do if x.address==p.address then target=x end end
      if not target then return false,nil,"Wallet not found" end
      target.blocked=(m.action=="admin_block"); DB.save()
      return true,{}
    elseif m.action=="admin_settings" then
      if V.int(p.fee_bps,0,1000) then db.settings.fee_bps=p.fee_bps end
      if V.int(p.difficulty,1,5) then db.settings.difficulty=p.difficulty end
      if V.int(p.reward,1,100000000) then db.settings.reward=p.reward end
      DB.save(); return true,{settings=db.settings}
    elseif m.action=="admin_backup" then
      local b,be=DB.backup(); return b,{path=be},be
    end
  elseif m.action=="exchange_list" then
    return true,{orders=db.orders}
  elseif m.action=="exchange_place" then
    if not V.int(p.amount,1,db.settings.max_supply) or not V.int(p.price,1,db.settings.max_supply) then return false,nil,"Invalid order" end
    if p.side~="buy" and p.side~="sell" then return false,nil,"Invalid side" end
    local id="ORD-"..randhex(8)
    db.orders[id]={id=id,owner=s.address,side=p.side,amount=p.amount,price=p.price,time=os.epoch("utc")}
    DB.save(); return true,{order_id=id}
  elseif m.action=="exchange_cancel" then
    local o=db.orders[p.order_id]
    if not o or o.owner~=s.address then return false,nil,"Order not found" end
    db.orders[p.order_id]=nil; DB.save(); return true,{}
  end
  return false,nil,"Unknown action"
end
local side,openErr=P.open()
if not side then error(openErr) end
print("NETCoin server online. Computer ID: "..os.getComputerID())
print("Rednet protocol: "..P.NAME)
while true do
  local sender,msg,proto=rednet.receive(P.NAME)
  if proto==P.NAME and P.valid(msg) then
    local callOK, success, data, err2 = pcall(action,sender,msg)
    if not callOK then
      respond(sender,msg,msg.request_id,false,nil,"Internal server error")
    else
      respond(sender,msg,msg.request_id,success==true,data,err2)
    end
  end
end
