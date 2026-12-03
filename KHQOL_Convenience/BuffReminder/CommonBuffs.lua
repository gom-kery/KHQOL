local K,F=_G.KHQOL,_G.ForeverBuffReminder
local call,number=K.PublicCall,K.IsPublicNumber
F.commonSpecs={{key="wellFed",id=1249519,name="포만감",icon="Interface\\Icons\\INV_Misc_Food_15"},
  {key="rested",id=429959,name="충분한 휴식",icon=133662}}
function F:InitCommonDefaults()
  for _,token in ipairs(self.CLASS_TOKENS) do
    local data=ForeverBuffReminderDB.classes[token]
    data.common=type(data.common)=="table" and data.common or {}
    K.MergeDefaults(data.common,{wellFed=true,rested=true},"types")
    for _,spec in ipairs(self.gatheringSpecs or {}) do
      if type(data.common[spec.key])~="boolean" then data.common[spec.key]=self:GatheringDefault(data,spec) end
    end
  end
  ForeverBuffReminderDB.sleepingBag=K.MergeDefaults(type(ForeverBuffReminderDB.sleepingBag)=="table" and ForeverBuffReminderDB.sleepingBag or {},
    {enabled=true,placement="BELOW",expiryAlert=true},"types")
  if ForeverBuffReminderDB.sleepingBag.placement~="ABOVE" then ForeverBuffReminderDB.sleepingBag.placement="BELOW" end
  if ForeverBuffReminderDB.food.placement~="BELOW" then ForeverBuffReminderDB.food.placement="ABOVE" end
end
function F:CommonConfig(selected)
  local token=selected and ForeverBuffReminderDB.selectedClass or self:GetCurrentClass()
  local data=ForeverBuffReminderDB.classes[token]
  return data and data.common or {}
end
function F:IsCommonDuplicate(id)
  if self:IsGatheringSpell(id) then return true end
  local cfg=self:CommonConfig()
  if cfg.rested and id==429959 then return true end
  if cfg.wellFed then
    if id==self.observedWellFedID then return true end
    local name=self:GetSpellDetails(id)
    return name=="포만감" or name=="Well Fed"
  end
end
function F:RelevantSpellData(id)
  if not number(id) then return false end
  if self.pendingSpellIDs and self.pendingSpellIDs[id] then return true end
  for _,spec in ipairs(self.commonSpecs) do if spec.id==id then return true end end
  if id==435 then return true end
  for _,token in ipairs({self:GetCurrentClass(),ForeverBuffReminderDB.selectedClass}) do
    local data=ForeverBuffReminderDB.classes[token]
    for _,buff in ipairs(data and data.buffs or {}) do if buff.spellID==id then return true end end
  end
  return self.castRanks and self.castRanks[id]~=nil or false
end
function F:QueueSpellRefresh()
  local generation=K.profileGeneration or 0
  if self.spellRefreshQueued and self.spellRefreshQueued.profile==generation then return end
  local ticket={profile=generation};self.spellRefreshQueued=ticket
  C_Timer.After(.1,function()
    if F.spellRefreshQueued~=ticket then return end
    F.spellRefreshQueued=nil
    if ticket.profile~=(K.profileGeneration or 0) then return end
    F.Food.observation=nil;F.castRanks=nil
    if F.settings and F.settings:IsVisible() then F:RefreshSettings() end
    F:RefreshAlerts()
  end)
end
function F:SyncCommon()
  if self.testMode and self.Sleep then self.Sleep:HideExpiry() end
  local cfg=ForeverBuffReminderDB.sleepingBag
  local enabled=K:GetEnabled("buffReminder") and self:CommonConfig().rested and (cfg.enabled or cfg.expiryAlert)
  if not self.bedEvents then
    self.bedEvents=CreateFrame("Frame")
    self.bedEvents:SetScript("OnEvent",function(_,event)
      if event=="BAG_UPDATE_DELAYED" then F.bedInventoryReady=true end
      if F.Sleep and (event=="PLAYER_STARTED_MOVING" or event=="PLAYER_STOPPED_MOVING") then
        F.Sleep:Movement(event=="PLAYER_STARTED_MOVING");F:RefreshAlerts();return
      end
      if F.bedQueued then return end
      local ticket={profile=K.profileGeneration};F.bedQueued=ticket
      C_Timer.After(.1,function()
        if F.bedQueued~=ticket then return end
        F.bedQueued=nil;F.bedStock=nil
        if ticket.profile~=K.profileGeneration then return end
        if K:GetEnabled("buffReminder") then F:RefreshAlerts() end
      end)
    end)
  end
  if enabled then
    self.bedEvents:RegisterEvent("BAG_UPDATE_DELAYED");self.bedEvents:RegisterEvent("ITEM_LOCK_CHANGED")
    self.bedEvents:RegisterEvent("BAG_UPDATE_COOLDOWN")
    if self.bedProfile~=K.profileGeneration then self.bedStock=nil;self.bedProfile=K.profileGeneration end
    if not self.bedStock then
      local count,usable,reason=self.Food:Stock(211527)
      self.bedStock={count=count,usable=usable,known=number(count) and (count>0 or
        count==0 and reason=="보유하지 않음" and self.bedInventoryReady==true) or false}
    end
  else self.bedEvents:UnregisterAllEvents();self.bedStock=nil;self.bedQueued=nil end
  if self.Sleep and self.Sleep:Enabled() then
    self.bedEvents:RegisterEvent("PLAYER_STARTED_MOVING");self.bedEvents:RegisterEvent("PLAYER_STOPPED_MOVING")
  end
end
function F:StopCommon()
  if self.bedEvents then self.bedEvents:UnregisterAllEvents() end
  self.bedStock=nil
  self.bedQueued=nil
  if self.Sleep then self.Sleep:Stop() end
end
function F:AppendCommonAlerts(alerts,food,batch,schedule)
  local common=self:CommonConfig()
  local resting=batch[1331671] and batch[1331671].state=="ACTIVE"
  local restCount=self.Sleep and self.Sleep:ReadCount(batch)
  -- UNKNOWN is not evidence of absence. Combat can make an existing aura unreadable.
  local rested=batch[429959]
  local stock=self.bedStock
  local absent=stock and stock.known==true and stock.count==0
  local showBed=call(InCombatLockdown)==false and call(UnitAffectingCombat,"player")==false
    and rested and rested.state=="MISSING" and restCount==0 and not absent
  local bedRemaining
  local now=call(GetTime)
  if common.rested and ForeverBuffReminderDB.sleepingBag.expiryAlert and rested and rested.state=="ACTIVE"
      and number(now) and number(rested.expirationTime) and rested.expirationTime>now then
    local remaining=rested.expirationTime-now
    if remaining<=120 then bedRemaining=remaining;schedule(.5) end
  end
  local fed=common.wellFed and self.Food:ReadObservation().fed
  if fed and fed.state=="ACTIVE" then
    self.observedWellFedID=fed.id
    if number(fed.icon) or type(fed.icon)=="string" then self.observedWellFedIcon=fed.icon end
  end
  local function append(spec,observed)
    if not common[spec.key] or not observed then return end
    local state,remaining=observed.state,nil
    if spec.key=="rested" then
      if bedRemaining then state="EXPIRING";remaining=bedRemaining
      elseif showBed then state=resting and "RESTING" or "MISSING"
      else return end
    elseif state=="ACTIVE" then
      if number(observed.expirationTime) and observed.expirationTime>0 then
        local now=call(GetTime);if not number(now) then return end
        remaining=observed.expirationTime-now
        if remaining<=0 then return end
        if remaining<=self:GetThreshold() then state="EXPIRING";schedule(.5)
        else schedule(remaining-self:GetThreshold());return end
      else return end
    end
    if state~="MISSING" and state~="EXPIRING" and state~="RESTING" and state~="PENDING" then return end
    local _,icon=self:GetSpellDetails(spec.id)
    if spec.key=="wellFed" then
      local name=self:GetSpellDetails(spec.id)
      icon=self.observedWellFedIcon or ((name=="포만감" or name=="Well Fed") and icon or nil)
    end
    local alert={key="common."..spec.key,state=state,remaining=remaining,name=spec.name,icon=icon or spec.icon,noGlow=spec.key=="rested",muted=state=="PENDING"}
    if spec.key=="wellFed" and food then alert.progress=food.progress;food.progress=nil end
    alerts[#alerts+1]=alert
  end
  append(self.commonSpecs[1],fed)
  append(self.commonSpecs[2],batch[429959])
  if food then
    food.utility=true;food.utilityOf="common.wellFed";food.placement=ForeverBuffReminderDB.food.placement
    alerts[#alerts+1]=food
  end
  if common.rested and ForeverBuffReminderDB.sleepingBag.enabled and (showBed or bedRemaining) and stock and stock.count>0 then
    local cooldown=self.Sleep:ReadItemCooldown()
    if cooldown then schedule(math.min(1,cooldown.remaining)) end
    alerts[#alerts+1]={key="sleepingBag",state=resting and "RESTING" or "MISSING",name="아늑한 침낭",icon=133662,noGlow=true,
      item=not resting and stock.usable and not cooldown and 211527 or nil,cooldown=cooldown,
      castUnit="player",utility=true,utilityOf="common.rested",placement=ForeverBuffReminderDB.sleepingBag.placement}
  end
end
function F:BuildCommonSettings(b)
  for _,spec in ipairs(self.commonSpecs) do
    local key=spec.key
    local title=key=="wellFed" and "포만감 (처치 5%)" or key=="rested" and "침낭 버프" or spec.name
    local get=function() return self:CommonConfig(true)[key] end
    local c=b:Checkbox(title,get,function(v)
      self:CommonConfig(true)[key]=v;self:RefreshAlerts()
    end)
    c.khqolStaticSetting=true;K.UsageDiagnostics:Bind(c,title,get)
    if spec.professionID then K.UI:AttachTooltip(c,title,"접속 캐릭터가 해당 전문기술을 보유하고 추적이 꺼져 있는 것으로 확인될 때만 알립니다. 기술·추적 상태를 읽지 못하면 표시하지 않습니다.") end
  end
end
function F:BuildBedSettings(b)
  b:Section("충분한 휴식·침낭")
  b:Checkbox("침낭 버프 만료 알림",function() return ForeverBuffReminderDB.sleepingBag.expiryAlert end,function(v)
    ForeverBuffReminderDB.sleepingBag.expiryAlert=v;self:RefreshAlerts()
  end)
  b:Description("충분한 휴식의 공개 만료 시각을 기준으로 2분 전에 한 번 알립니다. 침낭 아이콘 사용이 켜져 있으면 버프 유지 알림에도 보유한 침낭을 표시합니다. 재사용 대기 중에는 남은 시간을 표시하며 사용하지 않습니다. 아이템 클릭은 비전투·위치 잠금 상태에서 가능합니다.")
  b:Checkbox("침낭 아이콘 사용",function() return ForeverBuffReminderDB.sleepingBag.enabled end,function(v)
    ForeverBuffReminderDB.sleepingBag.enabled=v;self:RefreshAlerts()
  end)
  b:Dropdown("침낭 아이콘 위치",{{value="ABOVE",text="충분한 휴식 위"},{value="BELOW",text="충분한 휴식 아래"}},
    function() return ForeverBuffReminderDB.sleepingBag.placement end,function(v)
      ForeverBuffReminderDB.sleepingBag.placement=v;self:RefreshAlerts()
    end)
  b:Description("침낭을 보유하면 비전투 중 아이콘을 클릭해 설치할 수 있습니다. 새 휴식 효과 획득 시 충분한 휴식이 없으면 1분씩 3회, 있으면 1회를 예상 진행으로 표시합니다. 접속 시 이미 있던 휴식은 시간을 추정해 재시작하지 않습니다. 미소지가 확인되면 침낭 관련 아이콘만 숨깁니다.",true)
end
