local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local L={};P.loot=L
local methods={
  {enum="Freeforall",legacy="freeforall",title="자유 획득"},
  {enum="Roundrobin",legacy="roundrobin",title="차례대로 획득"},
  {enum="Masterlooter",legacy="master",title="담당자 획득"},
  {enum="Group",legacy="group",title="그룹 획득"},
  {enum="Needbeforegreed",legacy="needbeforegreed",title="주사위 우선 획득"},
  {enum="Personal",legacy="personalloot",title="개인 획득"},
}
function L:Normalize(value)
  if not K.IsPublicValue(value) then return nil end
  for _,m in ipairs(methods) do
    local id=Enum and Enum.LootMethod and Enum.LootMethod[m.enum]
    if P:Number(id) and value==id or P:Text(value) and value==m.legacy then return m end
  end
end
function L:Available()
  local result={};local api=C_PartyInfo
  -- Without an availability query, guessing a legacy fixed menu is unsafe.
  if not api or type(api.IsLootMethodAvailable)~="function" then return result end
  local values=P:Read(api.GetAvailableLootMethods)
  if not P:Table(values) then return result end
  for _,v in ipairs(values) do
    if K.IsPublicValue(v) then
      local m=self:Normalize(v)
      if m and P:Read(api.IsLootMethodAvailable,v)==true then result[#result+1]={method=m,value=v} end
    end
  end
  return result
end
function L:Environment()
  local inside,kind=P:Read(IsInInstance)
  local name,infoKind,_,_,maxPlayers,_,_,id=P:Read(GetInstanceInfo)
  if type(inside)~="boolean" or not P:Text(kind) or not P:Text(infoKind) or not P:Text(name) then return nil,"환경 확인 불가" end
  if inside==false and kind=="none" and infoKind=="none" then return false,"던전 밖" end
  if inside~=true or kind~="party" or infoKind~="party" or not P:Number(id) or id==0 or not P:Number(maxPlayers) or maxPlayers<2 then return nil,"일반 파티 던전에서 사용" end
  return id
end
function L:Eligible(manual)
  local env,why=self:Environment()
  if env==false and manual then env=0 end
  if env==nil or env==false then return nil,why end
  if P:Read(IsInRaid)~=false or P:Read(IsInGroup)~=true then return nil,"일반 파티 필요" end
  if P:Read(UnitIsGroupLeader,"player")~=true then return nil,"파티장만 사용 가능" end
  if P:Read(InCombatLockdown)~=false then return nil,"전투 종료 후 직접 변경하세요." end
  return env
end
function L:Snapshot()
  local api=C_PartyInfo
  local method,partyID,raidID=P:Read(api and api.GetLootMethod or GetLootMethod)
  local m=self:Normalize(method);local master
  if m and m.legacy=="master" then
    if P:Number(raidID) and raidID>0 then master=P:FullName("raid"..raidID)
    elseif P:Number(partyID) then master=P:FullName(partyID==0 and "player" or "party"..partyID) end
  end
  local quality=P:Read(GetLootThreshold);if not P:Number(quality) then quality=nil end
  return m,master,quality
end
function L:QualityText(quality,title)
  if not P:Text(title) then return "확인 불가" end
  local r,g,b=K.modules.generalConvenience:BagTrashQualityColor(quality)
  return ("|cff%02x%02x%02x%s|r"):format(math.floor(r*255+.5),math.floor(g*255+.5),math.floor(b*255+.5),title)
end
function L:Qualities()
  local values={}
  -- These exact 2/3/4 controls exist in Forever's UnitPopupShared source.
  -- Require the corresponding loaded native controls and localized constants.
  for q=2,4 do
    local mixin=_G["UnitPopupItemQuality"..q.."DescButtonMixin"]
    local text=_G["ITEM_QUALITY"..q.."_DESC"]
    if type(GetLootThreshold)=="function" and type(SetLootThreshold)=="function" and type(mixin)=="table" and P:Text(text) then values[#values+1]={value=q,title=text} end
  end
  return values
end
function L:CancelPending()
  P:Cancel(self,"verify");self.pending=nil;self.verifyCount=0
end
function L:Close()
  self:CancelPending()
  if self.frame then self.frame:Hide() end
end
function L:Reset()
  self:Close();P:Cancel(self,"entry");self.visit=nil;self.shown=nil;self.entryAttempts=0
end
function L:Poll()
  if not self.pending then return end
  local env=self:Eligible(self.manualMode)
  if not env or env~=self.openEnvironment or not P:DB().lootPrompt then self:Close();return end
  local m,master,q=self:Snapshot();local p=self.pending
  local match
  if p.kind=="preset" then
    local methodDone=not p.methodPlan or self:Matches(p.methodPlan,m,master,q)
    local qualityDone=not p.qualityPlan or self:Matches(p.qualityPlan,m,master,q)
    local methodText=p.methodError and ("요청 실패: "..p.methodError) or methodDone and "확인" or "확인 대기"
    local qualityText=p.qualityError and ("요청 실패: "..p.qualityError) or qualityDone and "확인" or "확인 대기"
    self.message="프리셋 · 방식 "..methodText.." / 품질 "..qualityText
    match=methodDone and qualityDone
  else match=self:Matches(p,m,master,q) end
  if match then
    local message=self.message;self:CancelPending();self.message=p.kind=="preset" and message or "실제 값 반영 확인"
  elseif self.verifyCount>=4 then
    local message=self.message;self:CancelPending();self.message=p.kind=="preset" and (message.." · 확인 종료") or "반영 확인 안 됨 · 현재 값 확인"
  else self.verifyCount=self.verifyCount+1;P:Later(self,"verify",.75,function() L:Poll() end) end
  self:Refresh()
end
function L:RequestChange(kind,value)
  if self.preview then return nil,"미리보기는 값을 변경하지 않습니다." end
  if not P:DB().lootPrompt then return nil,"전리품 설정 기능을 켜세요." end
  local env,why=self:Eligible(self.manualMode)
  if not env or env~=self.openEnvironment then return nil,why or "그룹/방문 상태가 변경되었습니다." end
  if not C_Timer or type(C_Timer.NewTimer)~="function" then return nil,"확인 예약 API 미지원" end
  local current,currentMaster,quality=self:Snapshot()
  local plan={kind=kind,value=value};local fn,arg,master
  if kind=="method" then
    for _,entry in ipairs(self:Available()) do if entry.value==value then plan.method=entry.method end end
    if not plan.method or not current then return nil,"방식 지원/현재 값 확인 불가" end
    if plan.method.legacy=="master" then
      master=P:FullName("player");if not master then return nil,"담당자 이름 확인 불가" end
    end
    plan.master=master
    plan.same=current==plan.method and (plan.method.legacy~="master" or currentMaster==master)
    fn=C_PartyInfo and C_PartyInfo.SetLootMethod;arg=value
    if type(fn)~="function" then fn=SetLootMethod;arg=plan.method.legacy end
  elseif kind=="quality" then
    local valid=false;for _,entry in ipairs(self:Qualities()) do if entry.value==value then valid=true end end
    if not valid or quality==nil then return nil,"품질 지원/현재 값 확인 불가" end
    plan.same=quality==value;fn=SetLootThreshold;arg=value
  else return nil,"지원하지 않는 변경" end
  if plan.same then return plan end
  if type(fn)~="function" then return nil,"변경 API 미지원" end
  local ok,result
  if kind=="method" then ok,result=pcall(fn,arg,master) else ok,result=pcall(fn,arg) end
  if not ok or not K.IsPublicValue(result) or result==false then return nil,"요청 거절 또는 제한" end
  return plan
end
function L:Matches(plan,method,master,quality)
  if not plan then return false end
  if plan.kind=="quality" then return quality==plan.value end
  return method and method==plan.method and (method.legacy~="master" or master==plan.master) or false
end
function L:Change(kind,value)
  if self.pending then self.message="이전 요청 확인 대기";self:Refresh();return end
  local plan,why=self:RequestChange(kind,value)
  if not plan then self.message=why;self:Refresh();return end
  if plan.same then self.message="이미 같은 값입니다.";self:Refresh();return end
  self.pending=plan;self.verifyCount=0;self.message="확인 대기";self:Poll()
end
function L:Preset(slot)
  local saved=P:DB().lootPresets[slot]
  return type(saved)=="table" and saved or {quality=3}
end
function L:SavePresetField(slot,key,value)
  if not P:Number(slot) or slot%1~=0 or slot<1 or slot>3 then return end
  if key=="method" then
    local method=self:Normalize(value);if not method then return end;value=method.legacy
  elseif key=="quality" then
    local valid=false;for _,q in ipairs(self:Qualities()) do if q.value==value then valid=true end end
    if not valid then return end
  else return end
  local saved=P:DB().lootPresets[slot]
  if type(saved)~="table" then saved={quality=3};P:DB().lootPresets[slot]=saved end
  saved[key]=value;P:Changed()
end
function L:ApplyPreset(slot)
  if self.pending then self.message="이전 요청 확인 대기";self:Refresh();return end
  if self.preview then self.message="미리보기에서는 적용하지 않습니다.";self:Refresh();return end
  local saved=self:Preset(slot);local desired=self:Normalize(saved.method);local value
  for _,entry in ipairs(self:Available()) do if entry.method==desired then value=entry.value end end
  if value==nil then self.message="프리셋 방식 미선택 또는 현재 그룹에서 지원하지 않음";self:Refresh();return end
  -- Both calls belong to this hardware click. Each rechecks current authority,
  -- values and support independently; no callback invokes a mutation API.
  local method,methodError=self:RequestChange("method",value)
  local quality,qualityError=self:RequestChange("quality",saved.quality)
  self.pending={kind="preset",methodPlan=method,qualityPlan=quality,methodError=methodError,qualityError=qualityError}
  self.verifyCount=0;self:Poll()
end
function L:BuildPresets(f)
  local UI=K.UI
  UI:CreateLabel(f,"전리품 프리셋 3개",14,-337,15)
  UI:CreateDescription(f,"선택 즉시 저장 · 적용 버튼을 눌러 변경",14,-359)
  f.presets={}
  local function options()
    local values={}
    for _,method in ipairs(methods) do
      local id=Enum and Enum.LootMethod and Enum.LootMethod[method.enum]
      if P:Number(id) then values[#values+1]={value=method.legacy,text=method.title} end
    end
    return values
  end
  for i=1,3 do
    local slot=i;local y=-387-(i-1)*38
    UI:CreateLabel(f,tostring(i),14,y-3,15)
    local method=UI:CreateDropdown(f,36,y,145,options,function() return L:Preset(slot).method end,function(v) L:SavePresetField(slot,"method",v) end)
    local quality=UI:CreateDropdown(f,190,y,100,function()
      local values={};for _,q in ipairs(L:Qualities()) do values[#values+1]={value=q.value,text=L:QualityText(q.value,q.title)} end;return values
    end,function() return L:Preset(slot).quality end,function(v) L:SavePresetField(slot,"quality",v) end)
    local apply=P:Button(f,"적용",68,function() L:ApplyPreset(slot) end,function() return not L.preview and not L.pending and L:Eligible(L.manualMode)~=nil end)
    apply:SetPoint("TOPLEFT",302,y)
    f.presets[slot]={method=method,quality=quality,apply=apply}
  end
end
function L:Refresh()
  local f=self.frame;if not f or not f:IsShown() then return end
  local m,master,q=self:Snapshot()
  f.current:SetText("현재 방식: "..(m and m.title or "확인 불가")..(m and m.legacy=="master" and "\n담당자: "..P:Literal(master or "확인 불가") or "").."\n품질 기준: "..(q and P:Text(_G["ITEM_QUALITY"..q.."_DESC"]) and self:QualityText(q,_G["ITEM_QUALITY"..q.."_DESC"]) or "확인 불가"))
  local options=self:Available()
  if self.preview then
    f.current:SetText("미리보기 예시 · 실제 설정 값이 아닙니다.\n버튼 배치와 표시를 확인하세요.")
    options={{method=methods[1],value="preview_free"},{method=methods[3],value="preview_master"},{method=methods[4],value="preview_group"}}
  end
  for i,b in ipairs(f.methods) do
    local e=options[i];b.value=nil;b:Hide()
    if e then b.value=e.value;b:SetText(e.method.title..(m==e.method and " (현재)" or ""));b.disabledReason=self.preview and "미리보기에서는 변경할 수 없습니다." or self.pending and "이전 요청 확인 대기" or nil;b:Refresh();b:Show() end
  end
  local qualities=self:Qualities()
  if self.preview then qualities={{value=2,title="고급"},{value=3,title="희귀"},{value=4,title="영웅"}} end
  for i,b in ipairs(f.qualities) do
    local e=qualities[i];b.value=nil;b:Hide()
    if e then b.value=e.value;b:SetText(self:QualityText(e.value,e.title..(q==e.value and " (현재)" or "")));b.disabledReason=self.preview and "미리보기에서는 변경할 수 없습니다." or self.pending and "이전 요청 확인 대기" or nil;b:Refresh();b:Show() end
  end
  if f.presets then
    for _,controls in ipairs(f.presets) do controls.method:Refresh();controls.quality:Refresh();controls.apply:Refresh() end
  end
  local selfName=P:FullName("player")
  f.status:SetText((self.preview and "미리보기 · 실제 전리품 설정은 변경하지 않습니다." or self.message or (#options==0 and "이 환경의 분배 방식 조회 미지원" or "각 버튼은 해당 값만 변경합니다.")).."\n담당자 선택 시: "..P:Literal(selfName or "이름 확인 불가").." (현재 파티장)")
end
function L:Open(manual,preview)
  if not preview and not P:DB().lootPrompt then return nil,"전리품 설정 표시 기능을 먼저 켜세요." end
  local env,why=self:Eligible(manual);if preview then env=-1 end;if env==nil or env==false then return nil,why end
  if env>0 and self.visit~=env then self.visit=env;self.shown=nil end
  if self.shown and not manual then return end
  if not self.frame then
    local f=P:Window("KHQOLPartyLootFrame","전리품 설정",function() return P:DB().lootWindow end,function() L:CancelPending() end)
    self.frame=f
    f.current=f:CreateFontString(nil,"OVERLAY","GameFontHighlight");f.current:SetPoint("TOPLEFT",14,-44);f.current:SetWidth(360);f.current:SetJustifyH("LEFT")
    f.methods={};f.qualities={}
    for i=1,6 do
      local b=P:Button(f,"",174,function(button) if button.value~=nil then L:Change("method",button.value) end end,function() return not L.preview and not L.pending and P:DB().lootPrompt and L:Eligible(L.manualMode)~=nil end)
      b:SetPoint("TOPLEFT",14+((i-1)%2)*184,-114-math.floor((i-1)/2)*29);f.methods[i]=b
    end
    for i=1,3 do
      local b=P:Button(f,"",112,function(button) if button.value~=nil then L:Change("quality",button.value) end end,function() return not L.preview and not L.pending and P:DB().lootPrompt and L:Eligible(L.manualMode)~=nil end)
      b:SetPoint("TOPLEFT",14+(i-1)*121,-220);f.qualities[i]=b
    end
    f.status=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");f.status:SetPoint("TOPLEFT",14,-263);f.status:SetWidth(360);f.status:SetHeight(68);f.status:SetJustifyH("LEFT")
    self:BuildPresets(f)
  end
  self:CancelPending();self.preview=preview==true;self.manualMode=manual==true;self.openEnvironment=env
  P:Place(self.frame,P:DB().lootWindow);self.frame:SetHeight(math.max(520,P:DB().lootWindow.height));self.frame:Show();if env>0 and not preview then self.shown=true end;self.message=nil;self:Refresh();return true
end
function L:Preview() return self:Open(true,true) end
function L:Check()
  if self.frame and self.frame:IsShown() and self.manualMode then
    if self.preview then return end
    local env=self:Eligible(true)
    if env~=nil and env~=false and env==self.openEnvironment then self:Refresh();return end
    self:Close();self.manualMode=nil
  end
  local env=self:Environment()
  if env==false then self:Reset();return end
  if env and env~=self.visit then self:Close();self.visit=env;self.shown=nil;self.entryAttempts=0 end
  if not self:Eligible() then self:Close()
  elseif P:DB().lootPrompt and not self.shown then self:Open(false) end
end
function L:EntryCheck()
  self:Check()
  if self.entryAttempts<3 and not self.shown and P:DB().lootPrompt then
    self.entryAttempts=self.entryAttempts+1
    P:Later(self,"entry",1,function() L:EntryCheck() end)
  end
end
function L:Configure()
  if not self.events then
    self.events=CreateFrame("Frame")
    self.events:SetScript("OnEvent",function(_,event)
      if K.profileApplying then return end
      if event=="PARTY_LOOT_METHOD_CHANGED" then L:Poll();L:Refresh()
      elseif event=="PLAYER_ENTERING_WORLD" then L.entryAttempts=0;L:EntryCheck()
      else L:Check() end
    end)
  end
  for _,event in ipairs({"PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE","PARTY_LEADER_CHANGED","PLAYER_REGEN_ENABLED","PARTY_LOOT_METHOD_CHANGED"}) do
    self.events:UnregisterEvent(event)
    if P:DB().lootPrompt then pcall(self.events.RegisterEvent,self.events,event) end
  end
  if not P:DB().lootPrompt then self:Reset() else self:Check() end
end

