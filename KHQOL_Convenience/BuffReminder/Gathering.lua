local K,F=_G.KHQOL,_G.ForeverBuffReminder
local call,number=K.PublicCall,K.IsPublicNumber
F.gatheringSpecs={
 {key="findHerbs",id=2383,professionID=182,name="약초 찾기",icon=133939},
 {key="findMinerals",id=2580,professionID=186,name="광물 찾기",icon=136025},
}
for _,spec in ipairs(F.gatheringSpecs) do F.commonSpecs[#F.commonSpecs+1]=spec end
function F:IsGatheringSpell(id)
  for _,spec in ipairs(self.gatheringSpecs) do if id==spec.id then return spec end end
end
function F:GatheringDefault(data,spec)
  -- Respect a previously disabled registration when moving it to common buffs.
  local seen=false
  for _,buff in ipairs(data.buffs or {}) do
    if buff.spellID==spec.id then
      if buff.enabled==true then return true end
      if buff.enabled==false then seen=true end
    end
  end
  return not seen
end
function F:HasGatheringProfession(id)
  local info=call(C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID,id)
  local skill,header,rank=call(function() return info.skillID,info.isHeader,info.rank end)
  if skill==id and header==false and number(rank) then return rank>0 end
  local status,a,b=K.ReadPublicAPI(GetProfessions)
  if status~="ok" then return nil end
  local complete=true
  for _,index in pairs({a,b}) do
    if not number(index) or index<1 or index~=math.floor(index) then complete=false
    else
      local result,_,_,points,_,_,_,skillID=K.ReadPublicAPI(GetProfessionInfo,index)
      if result~="ok" or not number(skillID) or not number(points) then complete=false
      elseif skillID==id then return points>0 end
    end
  end
  if complete then return false end
end
function F:ReadGatheringTracking(spec)
  local modern=C_Minimap and type(C_Minimap.GetNumTrackingTypes)=="function" and type(C_Minimap.GetTrackingInfo)=="function"
  local count=call(modern and C_Minimap.GetNumTrackingTypes or GetNumTrackingTypes)
  if not number(count) or count<0 or count>200 or count~=math.floor(count) then return nil end
  local expectedName=self:GetSpellDetails(spec.id)
  for index=1,count do
    local name,active,id,icon
    if modern then
      local entry=call(C_Minimap.GetTrackingInfo,index)
      name,active,id,icon=call(function() return entry.name,entry.active,entry.spellID,entry.texture end)
      if id==nil then
        local filter=call(C_Minimap.GetTrackingFilter,index)
        id=call(function() return filter.spellID end)
      end
    else
      name,icon,active=call(GetTrackingInfo,index)
    end
    if id==spec.id or (type(expectedName)=="string" and expectedName~="" and name==expectedName) then
      if active==true or active==1 then return "ACTIVE",icon end
      if active==false or active==0 then return "MISSING",icon end
      return nil
    end
  end
  -- Missing tracking metadata is not proof that a profession is untracked.
end
function F:AppendGatheringAlerts(alerts)
  local cfg=self:CommonConfig()
  for _,spec in ipairs(self.gatheringSpecs) do
    if cfg[spec.key] and self:HasGatheringProfession(spec.professionID)==true then
      local state,icon=self:ReadGatheringTracking(spec)
      if state=="MISSING" then
        local _,spellIcon=self:GetSpellDetails(spec.id)
        alerts[#alerts+1]={key="common."..spec.key,state="MISSING",name=spec.name,icon=icon or spellIcon or spec.icon,
          cast=self:IsKnownSpell(spec.id) and spec.id or nil,castUnit="player"}
      end
    end
  end
end
