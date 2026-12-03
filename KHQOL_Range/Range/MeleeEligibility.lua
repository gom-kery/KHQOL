local K=_G.KHQOL
local FR=K.modules.range
local D=FR.Distance
local call,number=K.PublicCall,K.IsPublicNumber
local function integer(v) return number(v) and v==math.floor(v) end
function D:InvalidateMeleeEligibility() self.meleeTalentCache=nil end
function D:MeleeTalentTree(token)
  local cache=self.meleeTalentCache
  if cache and cache.token==token and cache.profile==K.profileGeneration then return cache.tree end
  local api=C_SpecializationInfo
  local group=call(api and api.GetActiveSpecGroup,false,false)
  if not integer(group) or group<1 then group=nil end
  local _,_,classID=call(UnitClass,"player")
  local best,winner,tied=0,nil,false
  for i=1,3 do
    local _,_,_,_,_,_,points=call(api and api.GetSpecializationInfo,i,false,false,nil,nil,group,classID)
    if not integer(points) or points==0 then
      local a,b,c,d,e=call(GetTalentTabInfo,i,false,false,group)
      local legacy=number(a) and e or c
      if integer(legacy) and (not integer(points) or legacy>points) then points=legacy end
    end
    if not integer(points) or points<0 then
      -- Do not cache transiently unreadable data as a known specialization.
      return nil
    end
    if points>best then best,winner,tied=points,i,false
    elseif points==best and points>0 then tied=true end
  end
  local tree=not tied and winner or nil
  self.meleeTalentCache={token=token,profile=K.profileGeneration,tree=tree}
  return tree
end
function D:MeleeClassEligible()
  local _,token=call(UnitClass,"player")
  if token=="ROGUE" or token=="WARRIOR" then return true end
  if token=="PALADIN" then
    local tree=self:MeleeTalentTree(token)
    return tree==2 or tree==3
  end
  if token=="SHAMAN" then return self:MeleeTalentTree(token)==2 end
  if token=="DRUID" then
    if self:MeleeTalentTree(token)~=2 then return false end
    local form=call(GetShapeshiftForm)
    if not integer(form) or form<=0 then return false end
    local _,active,_,spellID=call(GetShapeshiftFormInfo,form)
    -- Spell identity, not localized form names or mutable stance indexes.
    return active==true and (spellID==768 or spellID==5487 or spellID==9634)
  end
  return false
end
function D:MeleeLocationEligible()
  if not FR.db.distance.meleeHintDungeonOnly then return true end
  local inside,kind=call(IsInInstance)
  return inside==true and (kind=="party" or kind=="raid")
end
