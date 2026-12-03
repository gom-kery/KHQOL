local K=assert(_G.KHQOL)
local M=K.modules.generalConvenience
local P={};M.partyTools=P
M.defaults.partyTools={lootPrompt=false,whisperEnabled=true,fontSize=17,displayLimit=20,backgroundAlpha=.8,wordFilter="",classes={},includeUnknown=true,
  rejectMessage="죄송합니다. 구인 대상이 아닙니다.",lootPresets={},broadcast={message="",interval=0,channels={}},
  recruitmentMinimap={show=true,angle=165},
  lootWindow={point="CENTER",relativePoint="CENTER",x=0,y=40,width=390,height=370},
  whisperWindow={point="CENTER",relativePoint="CENTER",x=0,y=0,width=720,height=330,layoutRevision=0}}
local public=K.IsPublicValue
function P:Text(v) return public(v) and type(v)=="string" end
function P:Number(v) return public(v) and type(v)=="number" and v==v and v>=0 and v<math.huge end
function P:Table(v) return public(v) and type(v)=="table" end
function P:Read(fn,...)
  if type(fn)~="function" then return nil end
  local ok,a,b,c,d,e,f,g,h,i=pcall(fn,...)
  if not ok or not public(a) then return nil end
  return a,public(b) and b or nil,public(c) and c or nil,public(d) and d or nil,
    public(e) and e or nil,public(f) and f or nil,public(g) and g or nil,public(h) and h or nil,public(i) and i or nil
end
function P:DB() return M:GetDB().partyTools end
function P:Cancel(owner,slot)
  local t=owner[slot];if t and t.Cancel then t:Cancel() end
  owner[slot]=nil;owner[slot.."Token"]=nil
end
function P:Later(owner,slot,delay,fn)
  self:Cancel(owner,slot)
  local token={};local generation=K.profileGeneration
  owner[slot.."Token"]=token
  if C_Timer and type(C_Timer.NewTimer)=="function" then
    owner[slot]=C_Timer.NewTimer(delay,function()
      if owner[slot.."Token"]~=token or generation~=K.profileGeneration then return end
      owner[slot]=nil;owner[slot.."Token"]=nil;fn()
    end)
  else owner[slot.."Token"]=nil end
end
function P:FullName(unit)
  if type(UnitFullName)~="function" then return nil end
  local ok,name,realm=pcall(UnitFullName,unit)
  if not ok or not public(name) or not public(realm) then return nil end
  if not self:Text(name) or name=="" then return nil end
  if realm==nil or realm=="" then realm=self:Read(GetNormalizedRealmName) end
  if not self:Text(realm) or realm=="" then return nil end
  return name.."-"..realm
end
function P:Roster()
  local n=self:Read(GetNumGroupMembers)
  local raid=self:Read(IsInRaid);local grouped=self:Read(IsInGroup)
  if not self:Number(n) or type(raid)~="boolean" or type(grouped)~="boolean" then return nil end
  local names,guids={},{}
  local function add(unit)
    local name=self:FullName(unit);local guid=self:Read(UnitGUID,unit)
    if name then names[name]=true end
    if self:Text(guid) and guid~="" then guids[guid]=true end
  end
  add("player")
  for i=1,n do add(raid and "raid"..i or "party"..i) end
  return names,guids,n,raid,grouped
end
function P:InvitePermission()
  local _,_,n,raid,grouped=self:Roster()
  if not n then return nil,"그룹 정보 확인 불가" end
  if grouped then
    local allowed
    if C_PartyInfo and type(C_PartyInfo.CanInvite)=="function" then allowed=self:Read(C_PartyInfo.CanInvite)
    else allowed=self:Read(CanGroupInvite) end
    if allowed~=true then return nil,"초대 권한 확인 불가" end
  end
  local full=C_PartyInfo and self:Read(C_PartyInfo.IsPartyFull)
  if full==true then return nil,"그룹 정원 초과" end
  if full==nil then
    local cap=self:Read(raid and function() return MAX_RAID_MEMBERS end or function() return MAX_PARTY_MEMBERS end)
    if not self:Number(cap) then return nil,"정원 확인 불가" end
    if n>=(raid and cap or cap+1) then return nil,"그룹 정원 초과" end
  end
  -- Forever's documented InviteUnit has no HasRestrictions combat marker.
  -- A hardware click may attempt that API once; rejection stays on this row.
  -- Do not assume the older fallback has the same combat contract.
  local combat=self:Read(InCombatLockdown)
  if type(combat)~="boolean" then return nil,"전투 상태 확인 불가" end
  if combat and not (C_PartyInfo and type(C_PartyInfo.InviteUnit)=="function") then return nil,"구형 초대 API · 전투 종료 후 직접 클릭" end
  return true
end
function P:Literal(text)
  -- Plain display only: deactivate hyperlinks/textures/control escapes.
  return (text:gsub("|","||"):gsub("[%z\1-\8\11\12\14-\31]"," "))
end
function P:Button(parent,text,w,click,enabled)
  local b=K.UI:CreateButton(parent,text,0,0,w or 120,click,enabled)
  b:ClearAllPoints();b:SetSize(w or 120,K.UI.Theme.ButtonHeight or 26)
  b.ignoreModuleEnabled=true
  b.navigationOnly=true -- Runtime actions must not cause profile/UI-wide refreshes.
  b:Refresh()
  return b
end
function P:Window(name,title,geometry,onHide,resizable)
  local f=CreateFrame("Frame",name,UIParent,"BackdropTemplate")
  f:SetFrameStrata("DIALOG");f:SetToplevel(true);f:SetClampedToScreen(true);f:SetMovable(true);f:EnableMouse(true)
  K.UI:Surface(f)
  K.WindowLayers:RegisterWindow(f)
  local heading=K.UI:CreateLabel(f,title,14,-12,K.UI.Theme.SectionFontSize)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",function() f:StartMoving() end)
  local function save()
    f:StopMovingOrSizing()
    if not K.profileClosingEditors then
      local db=geometry();K.PositionStore:Point(f,db,true)
      if f.layoutExpansion then db.width=f:GetWidth()-f.layoutExpansion end
      K.PositionStore:Committed()
    end
  end
  f:SetScript("OnDragStop",save)
  local close=self:Button(f,"X",24,function() f:Hide() end);close:SetPoint("TOPRIGHT",-8,-8);f.close=close;f.title=heading
  heading:SetPoint("RIGHT",close,"LEFT",-10,0)
  f:SetScript("OnHide",function() f:StopMovingOrSizing();if K.UI.CancelInputs then K.UI:CancelInputs(f) end;if onHide then onHide() end end)
  if resizable then
    f:SetResizable(true);if f.SetResizeBounds then f:SetResizeBounds(620,260,1100,800) end
    local grip=CreateFrame("Button",nil,f);grip:SetSize(20,20);grip:SetPoint("BOTTOMRIGHT",-3,3)
    local t=grip:CreateTexture(nil,"ARTWORK");t:SetAllPoints();t:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetScript("OnMouseDown",function() f:StartSizing("BOTTOMRIGHT") end);grip:SetScript("OnMouseUp",save)
  end
  UISpecialFrames[#UISpecialFrames+1]=name;f:Hide();return f
end
function P:Place(f,p)
  f:ClearAllPoints();f:SetPoint(p.point,UIParent,p.relativePoint,p.x,p.y);f:SetSize(p.width,p.height)
end
function P:Configure(reset)
  if reset then
    self.loot:Reset();self.whispers:Reset()
  end
  self.loot:Configure();self.whispers:Configure()
end
function P:Changed()
  self.whispers:QueueRefresh()
  if (K.UI.settingDepth or 0)==0 and K.UI.Changed then K.UI:Changed(self.whispers.frame or UIParent) end
end
function P:SetWordFilter(value)
  if self:Text(value) and #value<=512 and not value:find("[%z\1-\31\127]") then self:DB().wordFilter=value;self:Changed();return true end
  return nil,"단어 필터는 제어 문자 없이 512바이트 이내로 입력하세요."
end
function P:SetRejectMessage(value)
  local clean,why=K.modules.chatAutomation:ValidateText(value,255,255)
  if not clean or clean=="" then return nil,why or "거절 메시지를 입력하세요." end
  self:DB().rejectMessage=clean;self:Changed();return true
end
function P:BuildSettings(b,section)
  local function enabled() return P:DB().whisperEnabled end
  if section=="전리품 설정" then
    b:Checkbox("던전 입장 시 전리품 설정 표시",function() return P:DB().lootPrompt end,function(v) P:DB().lootPrompt=v;P.loot:Configure() end)
    b:Button("전리품 설정 열기",function() local ok,why=P.loot:Open(true);if not ok then M:Message(why) end end)
    b:Button("전리품 설정 미리보기",function() P.loot:Preview() end)
    b:Description("던전 밖 일반 파티장도 수동으로 설정할 수 있습니다. 미리보기는 실제 값을 변경하지 않습니다.",true)
    return
  end
  b:Checkbox("귓속말 신청 관리",enabled,function(v) P:DB().whisperEnabled=v;P.whispers:Configure() end)
  b:Button("파티 신청 관리 열기",function() P.whispers:Open() end,nil,enabled)
  b:Slider("신청자 표시 인원",10,80,1,function() return P.whispers:GetDisplayLimit() end,function(v) P.whispers:SetDisplayLimit(v) end,function(v) return v.."명" end,enabled)
  b:Slider("목록 글씨 크기",14,20,1,function() return P:DB().fontSize end,function(v) P:DB().fontSize=v;P:Changed() end,function(v) return v.." pt" end,enabled)
  b:Edit("단어 필터 (쉼표로 구분)",function() return P:DB().wordFilter end,function(v)
    local ok,why=P:SetWordFilter(v);if not ok then M:Message(why) end
  end,enabled)
  b:Description("개인별 최근 5개 중 한 단어라도 일치하고 선택한 직업도 일치하면 표시합니다. 빈 필터는 제한하지 않습니다.",true)
  for _,class in ipairs(P.whispers:ClassOptions()) do
    local id=class.value
    b:Checkbox(class.text,function() return P:DB().classes[id]==true end,function(v) P:DB().classes[id]=v;P:Changed() end,enabled)
  end
  local message=b:Edit("거절 메시지",function() return P:DB().rejectMessage end,function(v)
    local ok,why=P:SetRejectMessage(v);if not ok then M:Message(why) end
  end,enabled);message:SetMaxLetters(1024)
  b:Checkbox("신청 관리 미니맵 버튼 표시",function() return P:DB().recruitmentMinimap.show end,function(v) P:DB().recruitmentMinimap.show=v;P.whispers:Configure() end,enabled)
  b:Description("신청 수집 시작 후 일반 귓속말 전체를 수집합니다. 개인별 최근 5개만 보관하며 필터·표시 인원 변경으로 원문을 지우지 않습니다.",true)
end
