local P=dofile("netcoin/lib/protocol.lua")
local SHA=dofile("netcoin/lib/sha256.lua")
local side,err=P.open(); if not side then print(err); return end
local server=tonumber(({read("Server computer ID: ")} )[1]); if not server then return end
write("Username: "); local username=read()
write("Password: "); local password=read("*")
local r,e=P.send(server,"login",{username=username,password=password},nil,"desktop",15)
if not r or not r.success then print(e or (r and r.error)); return end
local token=r.payload.session
print("Miner started. Ctrl+T to stop.")
while true do
  local job,je=P.send(server,"mining_job",{},token,"desktop",15)
  if not job or not job.success then print(job and job.error or je); sleep(3)
  else
    local found=nil
    for nonce=0,2147483647 do
      local hash=SHA.hex(job.payload.challenge..":"..nonce)
      if hash:sub(1,job.payload.difficulty)==string.rep("0",job.payload.difficulty) then
        found=nonce; break
      end
      if nonce%500==0 then
        os.queueEvent("yield")
        os.pullEvent("yield")
      end
    end
    if found then
      local res,re=P.send(server,"mining_submit",
        {job_id=job.payload.job_id,nonce=found},token,"desktop",20)
      print(res and res.success and "Block accepted" or (res and res.error or re))
    end
  end
end
