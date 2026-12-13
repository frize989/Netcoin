local U={}
function U.clear(title)
  term.setBackgroundColor(colors.black); term.setTextColor(colors.white); term.clear()
  term.setCursorPos(1,1); term.write("NETCoin | "..(title or ""))
  local w,h=term.getSize(); term.setCursorPos(1,2); term.write(string.rep("-",w))
end
function U.center(y,s)
  local w=term.getSize(); term.setCursorPos(math.max(1,math.floor((w-#s)/2)+1),y); term.write(s)
end
function U.say(s)
  print(tostring(s or ""))
end
function U.input(label,secret)
  write(label)
  if secret then return read("*") end
  return read()
end
function U.pause()
  print(""); print("Press Enter...")
  read()
end
function U.money(n) return require and tostring(n) or tostring(n) end
return U
