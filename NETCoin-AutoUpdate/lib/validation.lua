local V = {}
function V.str(x, lo, hi)
  return type(x)=="string" and #x>=(lo or 1) and #x<=(hi or 256)
end
function V.int(x, lo, hi)
  return type(x)=="number" and x==x and x~=math.huge and x~=-math.huge
    and x==math.floor(x) and x>=(lo or 0) and x<=(hi or 9007199254740991)
end
function V.username(x)
  return V.str(x,3,20) and x:match("^[%w_]+$")~=nil
end
function V.password(x) return V.str(x,8,128) end
function V.address(x) return V.str(x,12,40) and x:match("^NTC%-%x+$")~=nil end
function V.request(x)
  return type(x)=="table" and x.protocol=="NETC" and x.version==1
    and V.str(x.request_id,8,64) and V.str(x.action,1,40)
    and (x.session==nil or V.str(x.session,16,128))
    and (x.payload==nil or type(x.payload)=="table")
end
return V
