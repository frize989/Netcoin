local E={UNIT=10000}
local function user(db,address)
  for _,u in pairs(db.users) do if u.address==address then return u end end
end
local function tx(db,kind,from,to,amount,fee,note)
  db.meta.txid=db.meta.txid+1
  local id="NTX-"..db.meta.txid
  db.tx[id]={id=id,kind=kind,from=from,to=to,amount=amount,fee=fee or 0,
    note=note or "",time=os.epoch("utc")}
  return id
end
function E.find(db,address) return user(db,address) end
function E.transfer(db,from,to,amount,rid)
  if type(rid)~="string" or db.meta.processed[rid] then return false,"Duplicate/invalid request" end
  if type(amount)~="number" or amount<=0 or amount~=math.floor(amount) then return false,"Invalid amount" end
  local a,b=user(db,from),user(db,to)
  if not a or not b then return false,"Wallet not found" end
  if a.blocked or b.blocked then return false,"Account blocked" end
  if from==to then return false,"Same wallet" end
  local fee=math.floor(amount*db.settings.fee_bps/10000)
  if a.balance<amount+fee then return false,"Insufficient balance" end
  a.balance=a.balance-amount-fee; b.balance=b.balance+amount
  db.meta.fees=db.meta.fees+fee; db.meta.treasury=db.meta.treasury+fee
  tx(db,"transfer",from,to,amount,fee)
  db.meta.processed[rid]=true
  return true
end
function E.mint(db,address,amount,kind)
  local u=user(db,address)
  if not u then return false,"Wallet not found" end
  if type(amount)~="number" or amount<=0 or amount~=math.floor(amount) then return false,"Invalid amount" end
  if db.meta.minted+amount>db.settings.max_supply then return false,"Supply cap exceeded" end
  db.meta.minted=db.meta.minted+amount; u.balance=u.balance+amount
  tx(db,kind or "mint","NETWORK",address,amount,0)
  return true
end
function E.burn(db,address,amount)
  local u=user(db,address)
  if not u then return false,"Wallet not found" end
  if type(amount)~="number" or amount<=0 or amount~=math.floor(amount) then return false,"Invalid amount" end
  if u.balance<amount then return false,"Insufficient balance" end
  u.balance=u.balance-amount; db.meta.burned=db.meta.burned+amount
  tx(db,"burn",address,"BURN",amount,0)
  return true
end
function E.reward(db,address)
  local halvings=math.floor(db.meta.block/db.settings.halving)
  local reward=math.floor(db.settings.reward/(2^halvings))
  if reward<1 then return false,"Reward exhausted" end
  return E.mint(db,address,reward,"mining")
end
function E.history(db,address,limit)
  local out={}
  for _,t in pairs(db.tx) do
    if t.from==address or t.to==address then out[#out+1]=t end
  end
  table.sort(out,function(a,b) return a.time>b.time end)
  while #out>(limit or 20) do table.remove(out) end
  return out
end
function E.supply(db)
  return {minted=db.meta.minted,burned=db.meta.burned,
    circulating=db.meta.minted-db.meta.burned,max=db.settings.max_supply}
end
function E.format(n)
  n=math.floor(tonumber(n) or 0)
  return ("%d.%04d"):format(math.floor(n/10000),n%10000)
end
return E
