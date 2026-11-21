-- Pure snapshot operations. Live replacement and detached copying remain distinct.
local _, KHQOL = ...
local function copy(value, seen)
  if type(value)~="table" then return value end
  seen=seen or {}; if seen[value] then return seen[value] end
  local result={}; seen[value]=result
  for k,v in pairs(value) do result[copy(k,seen)]=copy(v,seen) end
  return result
end
-- Keep every live subtable stable: older settings panels close over them.
-- Profile snapshots never share those tables, or each other's nested tables.
local function replace(target, source)
  for key in pairs(target) do if source[key]==nil then target[key]=nil end end
  for key,value in pairs(source) do
    if type(value)=="table" then
      if type(target[key])~="table" then target[key]={} end
      replace(target[key],value)
    else target[key]=value end
  end
  return target
end
KHQOL.CopyProfileValue = copy
KHQOL.ReplaceProfileValue = replace
-- Fields unknown to this module version must survive older profile snapshots.
function KHQOL.PreserveUnknownProfileValue(target, source, defaults)
  for key,value in pairs(target) do
    if source[key]==nil and defaults[key]==nil then source[key]=copy(value)
    elseif type(value)=="table" and type(source[key])=="table" then
      KHQOL.PreserveUnknownProfileValue(value,source[key],type(defaults[key])=="table" and defaults[key] or {})
    end
  end
  return source
end
