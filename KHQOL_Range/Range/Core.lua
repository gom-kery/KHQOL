local ADDON, KHQOL = ...
KHQOL = assert(_G.KHQOL, "Install and enable the KHQOL core addon.")
local FR = KHQOL.modules.range

FR.name = ADDON
FR.testState, FR.testUntil = nil, 0

function FR:Print(message)
  DEFAULT_CHAT_FRAME:AddMessage("|cff4dff66[FRange]|r " .. tostring(message))
end

local function read(fn,...) return KHQOL.PublicCall(fn,...) end
local function validID(id) return KHQOL.IsPublicValue(id) and type(id)=="number" and id>0 and id<2147483648 and id==math.floor(id) end
-- Enumerating the same profession metadata per candidate can repeatedly enter
-- native trade-skill code. Share it only within a single book enumeration.
function FR:ReadProfessionSpellRanges()
  local perf,stamp=self:BeginRangeWork("ProfessionInfo")
  local ranges={}
  if type(GetProfessions)=="function" and type(GetProfessionInfo)=="function" then
    local a,b,c,d,e=read(GetProfessions)
    for _,profession in pairs({a,b,c,d,e}) do
      if validID(profession) then
        local _,_,_,_,count,offset=read(GetProfessionInfo,profession)
        if KHQOL.IsPublicNumber(count) and KHQOL.IsPublicNumber(offset) and count>=0 and offset>=0
          and count==math.floor(count) and offset==math.floor(offset) and offset+count<=1024 then
          ranges[#ranges+1]={offset=offset,count=count}
        end
      end
    end
  end
  if perf then perf:EndRangeWork("ProfessionInfo",stamp) end
  return ranges
end
local function professionSpell(index,ranges)
  if not index then return false end
  for _,row in ipairs(ranges) do
    if index>row.offset and index<=row.offset+row.count then return true end
  end
  return false
end
-- Optional in-memory performance collection; no DevTools dependency or hook.
function FR:BeginRangeWork(label)
  local dev=_G.KHQOL_DevTools;local perf=dev and dev.Performance
  if perf and perf.active and perf.BeginRangeWork then return perf,perf:BeginRangeWork(label) end
end
function FR:ParseSpell(input)
  if not KHQOL.IsPublicValue(input) then return end
  input=tostring(input or ""):gsub("^%s+", ""):gsub("%s+$", "")
  local id=tonumber(input) or tonumber(input:match("spell:(%d+)"))
  if not id and input~="" then
    local info=read(C_Spell and C_Spell.GetSpellInfo,input)
    id=self.Range.PublicField(info,"spellID")
    if not id then local _,_,_,_,_,_,legacyID=read(GetSpellInfo,input);id=legacyID end
  end
  if not validID(id) and input~="" and self.GetBookCandidates and not self.resolvingBookName then
    self.resolvingBookName=true
    local options=self:GetBookCandidates()
    self.resolvingBookName=false
    for _,option in ipairs(options) do
      local name=self.Range:GetSpellInfo(option.value)
      if name==input then id=option.value;break end
    end
  end
  if not validID(id) then return end
  local name,resolved=self.Range:GetSpellInfo(id)
  if not validID(resolved) then resolved=id end
  return resolved,name
end
function FR:ValidateReferenceSpell(input,professionRanges)
  local id,name=self:ParseSpell(input)
  if not id or not name then return nil,"주문 정보를 확인할 수 없습니다. SpellID를 확인하세요." end
  local index=self.Range:FindSpellBookIndex(id,name)
  local known=read(IsPlayerSpell,id)==true or read(IsSpellKnown,id)==true
  if not known and not index then return nil,"이 캐릭터의 학습한 주문을 확인할 수 없습니다." end
  local bank=Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
  local info=index and read(C_SpellBook and C_SpellBook.GetSpellBookItemInfo,index,bank)
  local passive=self.Range.PublicField(info,"isPassive")
  if passive==nil and index then passive=read(C_SpellBook and C_SpellBook.IsSpellBookItemPassive,index,bank) end
  if passive==nil then passive=read(IsPassiveSpell,id) end
  if passive==true then return nil,"지속효과 주문은 사거리 기준으로 등록할 수 없습니다." end
  if validID(read(C_MountJournal and C_MountJournal.GetMountFromSpell,id)) then return nil,"탈것 주문은 등록할 수 없습니다." end
  if index and professionSpell(index,professionRanges or self:ReadProfessionSpellRanges()) then return nil,"전문기술 주문은 등록할 수 없습니다." end
  local hasRange=read((C_Spell and C_Spell.SpellHasRange) or SpellHasRange,id)
  if hasRange==false then return nil,"사거리 판정이 없는 주문입니다. 전문기술·탈것 등은 제외합니다." end
  if self.Range.PublicField(info,"isOffSpec")==true then return nil,"현재 활성화되지 않은 전문화의 주문입니다." end
  local spellInfo=read(C_Spell and C_Spell.GetSpellInfo,id)
  local icon=self.Range.PublicField(spellInfo,"iconID") or self.Range.PublicField(info,"iconID")
  if not icon then local _,_,legacyIcon=read(GetSpellInfo,id);icon=legacyIcon end
  -- No target/range nil is not a rejection; don't run a unit range query here.
  return {id=id,name=name,icon=icon or "Interface\\Icons\\INV_Misc_QuestionMark"},
    hasRange==nil and "등록 가능. 사거리 지원 여부는 대상 선택 후 확인하세요." or "등록 가능."
end
function FR:CanRegisterReference()
  return self.db and (self.db.displayMode=="skills" or self.Distance:HybridEnabled())
end
function FR:SetReferenceSpell(slot,input)
  if slot~="melee" and slot~="ranged" then return false end
  if not self:CanRegisterReference() then return false,"스킬 유효 거리 또는 자동 거리 보정 모드에서 기준 주문을 등록하세요." end
  if not KHQOL.db or not KHQOL:GetEnabled("range") then return false,"사거리 모듈을 먼저 켜세요." end
  local empty=KHQOL.IsPublicValue(input) and tostring(input or ""):match("^%s*$")
  local item,message
  if not empty then
    item,message=self:ValidateReferenceSpell(input)
    if not item then self:Print(message);self.registrationMessage=message;self:UpdateSettings();return false,message end
  end
  self.db[slot.."SpellID"]=item and item.id or nil
  self.db[slot.."SpellName"]=item and item.name or nil
  if slot=="ranged" then self.db.rangeSpellID,self.db.rangeSpellName=self.db.rangedSpellID,self.db.rangedSpellName
  elseif select(2,UnitClass("player"))=="HUNTER" then self.db.hunterMeleeSpellID,self.db.hunterMeleeSpellName=self.db.meleeSpellID,self.db.meleeSpellName end
  self.Range:ClearActionSlotCache();self.Distance:Invalidate()
  self.registrationMessage=item and ((slot=="melee" and "근거리" or "원거리").." 등록: "..item.name.." ("..item.id..")") or "등록 해제."
  if KHQOL.SaveCurrentProfile then KHQOL:SaveCurrentProfile() end
  self:RefreshDisplay(true);self:UpdateSettings()
  if self.RefreshSpellBookPanel then self:RefreshSpellBookPanel() end
  return true,self.registrationMessage
end
function FR:SetRangeSpell(input) return self:SetReferenceSpell("ranged",input) end
function FR:SetMeleeSpell(input) return self:SetReferenceSpell("melee",input) end
function FR:ReceiveBookSpell(slot)
  local status,combat=KHQOL.ReadPublicAPI(InCombatLockdown)
  if status~="ok" or combat~=false then
    self.registrationMessage="전투 종료 후 스킬을 등록하세요.";self:RefreshSpellBookPanel();return false
  end
  local ok=self:CaptureCursorSpell(slot)
  if not ok and not self.registrationMessage then self.registrationMessage="마법책의 학습한 스킬을 끌어 놓으세요." end
  self:RefreshSpellBookPanel();return ok
end
function FR:CaptureCursorSpell(slot)
  -- The fourth return is a SpellID on the referenced client. The second is a
  -- spellbook index and is never guessed to be a SpellID on unknown clients.
  local kind,_,_,id=read(GetCursorInfo)
  if kind~="spell" or not validID(id) then self.registrationMessage="지원되는 스킬 커서가 아닙니다. 스킬명 입력 또는 목록을 사용하세요.";self:RefreshSpellBookPanel();self:Print("지원되는 주문 커서 정보가 없습니다. KHQOL 주문 목록 또는 SpellID 입력을 사용하세요.");return false end
  local ok=self:SetReferenceSpell(slot or "ranged",id)
  if ok then self.bookSelected=id end
  if ok and type(ClearCursor)=="function" then ClearCursor() end
  if self.RefreshSpellBookPanel then self:RefreshSpellBookPanel() end
  return ok
end


function FR:SetNumber(key, value, minValue, maxValue)
  value = tonumber(value)
  if not value then return end
  self.db[key] = math.max(minValue, math.min(maxValue, math.floor(value + 0.5)))
  self:RefreshDisplay(true); self:UpdateSettings()
end

local function parseRGB(text)
  local r, g, b = tostring(text):match("^%s*([%d%.]+)%s*,%s*([%d%.]+)%s*,%s*([%d%.]+)%s*$")
  r, g, b = tonumber(r), tonumber(g), tonumber(b)
  if not r or not g or not b then return nil end
  return math.max(0, math.min(1, r)), math.max(0, math.min(1, g)), math.max(0, math.min(1, b))
end

function FR:SetColorText(state, text)
  local r, g, b = parseRGB(text)
  if not r then self:Print("Use color format: 0.00, 0.00, 0.00"); return end
  self:SetColor(state, r, g, b, 1); self:UpdateSettings()
end

function FR:SetOutlineColor(text)
  local r, g, b = parseRGB(text)
  if not r then self:Print("Use color format: 0.00, 0.00, 0.00"); return end
  local c = self.db.outline.color; c[1], c[2], c[3], c[4] = r, g, b, 1
  self:RefreshDisplay(true); self:UpdateSettings()
end

function FR:SetOutlineThickness(value)
  self.db.outline.thickness = math.max(0, math.min(4, math.floor((tonumber(value) or 1) + 0.5)))
  self:RefreshDisplay(true); self:UpdateSettings()
end

function FR:ToggleLock(force)
  local cfg=self.db.displayMode=="distance" and self.db.distance or self.db
  if force==nil then cfg.locked=not cfg.locked else cfg.locked=force end
  self:RefreshDisplay(true); self:UpdateSettings()
  self:Print(cfg.locked and "Indicator locked." or "Indicator unlocked. Drag it to move.")
end

function FR:CycleTest()
  local states = { "GREEN", "RED", "ORANGE" }
  local index = 0
  for i, state in ipairs(states) do if state == self.testState then index = i end end
  self.testState = states[index % #states + 1]
  self.testUntil = GetTime() + 3
  self:RefreshDisplay(true)
end

function FR:RefreshDisplay(force)
  if self.Mouseover then self.Mouseover:Update() end
  if _G.KHQOL and _G.KHQOL.db and not _G.KHQOL:GetEnabled("range") then if self.Display.frame then self.Display:Hide() end; return end
  if not self.Display.frame then return end
  if self.db.displayMode=="distance" then
    self.testState=nil
    self.distanceState=self.Distance:Measure()
    self.Display:ShowDistance(self.distanceState,force)
    if self.SyncUpdates then self:SyncUpdates() end
    return
  end
  if self.testState and GetTime() < self.testUntil then self.Display:ShowState(self.testState, force); return end
  self.testState = nil
  local state = self.Range:GetTargetState()
  if state then self.Display:ShowState(state, force) else self.Display:Hide() end
end

local reachEvents={SPELLS_CHANGED=true,PLAYER_TALENT_UPDATE=true,PLAYER_EQUIPMENT_CHANGED=true,
  SPELL_DATA_LOAD_RESULT=true,ACTIVE_TALENT_GROUP_CHANGED=true,PLAYER_SPECIALIZATION_CHANGED=true,
  TRAIT_CONFIG_UPDATED=true,UPDATE_SHAPESHIFT_FORM=true,PLAYER_ENTERING_WORLD=true}
function FR:OnEvent(event, ...)
  if event == "PLAYER_LOGIN" then
    self:InitializeDB(); self.Display:Create(); self.Mouseover:Initialize()
    if select(2,UnitClass("player"))=="HUNTER" then self.Range:PrepareHunterRangeItems() end
    self:RefreshDisplay(true)
    if self.TryAttachSpellBook then self:TryAttachSpellBook() end
  else
    if event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then self:QueueRangeItemEvent(...);return end
    local bookChanged=event=="SPELLS_CHANGED" or event=="PLAYER_TALENT_UPDATE" or event=="PLAYER_EQUIPMENT_CHANGED"
    local actionsChanged=event=="ACTIONBAR_SLOT_CHANGED" or event=="ACTIONBAR_PAGE_CHANGED" or event=="UPDATE_BONUS_ACTIONBAR"
    if reachEvents[event] then
      self.Range:ClearActionSlotCache();self.Distance:InvalidateSpells();self.Distance:InvalidateMeleeEligibility();self.Distance:QueueReachRefresh()
    elseif actionsChanged then self.Range:ClearActionSlotCache(true) end
    if (bookChanged or actionsChanged) and self.RefreshSpellBookPanel then self:RefreshSpellBookPanel(bookChanged) end
    if event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
      self.distanceState=nil;self.Display:Hide()
    end
    if event=="ADDON_LOADED" or event=="PLAYER_REGEN_ENABLED" then
      if self.TryAttachSpellBook then self:TryAttachSpellBook() end
    end
    self:RefreshDisplay()
    if event=="PLAYER_EQUIPMENT_CHANGED" then self:UpdateSettings() end
  end
  self:SyncUpdates()
end

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
eventFrame:RegisterEvent("UNIT_TARGET")
eventFrame:RegisterEvent("SPELLS_CHANGED")
eventFrame:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
eventFrame:RegisterEvent("ACTIONBAR_SLOT_CHANGED")
eventFrame:RegisterEvent("ACTIONBAR_PAGE_CHANGED")
eventFrame:RegisterEvent("UPDATE_BONUS_ACTIONBAR")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
for _,name in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_TALENT_UPDATE","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT","SPELL_DATA_LOAD_RESULT","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","TRAIT_CONFIG_UPDATED","UPDATE_SHAPESHIFT_FORM","PLAYER_ENTERING_WORLD"}) do
  pcall(eventFrame.RegisterEvent,eventFrame,name)
end
eventFrame:SetScript("OnEvent", function(_, event, ...) FR:OnEvent(event, ...) end)

local elapsed = 0
local function updateRange(_, delta)
  if FR.Mouseover then FR.Mouseover:FollowCursor() end
  elapsed = elapsed + delta
  if elapsed < 0.08 then return end
  elapsed = 0
  if FR.db then
    FR:RefreshDisplay()
    -- Numeric refresh already synchronizes polling, including preview expiry.
    if FR.db.displayMode=="distance" then return end
  end
  FR:SyncUpdates()
end

function FR:SyncUpdates()
  if not self.db then return end
  local enabled=KHQOL.db and KHQOL:GetEnabled("range")
  local target=KHQOL.PublicCall(UnitExists,"target")==true
  local hover=self.db.mouseover.enabled and KHQOL.PublicCall(UnitExists,"mouseover")==true
  local testing=self.testState and GetTime()<self.testUntil
  local updating=enabled and (target or hover or testing or self.Distance:HintPreviewActive())
  local callback=updating and updateRange or nil
  if eventFrame:GetScript("OnUpdate")~=callback then elapsed=0;eventFrame:SetScript("OnUpdate",callback) end
end
FR.updateFrame=eventFrame

function FR:SetEnabled(enabled)
  if not enabled then self.Distance.hintPreview=nil;self.Distance:CancelReachRefresh() end
  if enabled and self.TryAttachSpellBook then self:TryAttachSpellBook() end
  if self.SyncSpellBook then self:SyncSpellBook(enabled) end
  if not enabled and self.Mouseover then self.Mouseover:Hide() end
  -- Retain cache-invalidation events while disabled, so re-enabling uses the
  -- current action bar. Only the idle polling callback is detached.
  self:SyncUpdates()
  if self.Display and self.Display.frame then
    self.Display.frame:SetShown(enabled)
    if enabled and self.RefreshDisplay then self:RefreshDisplay(true) end
  end
end

SLASH_FRANGE1 = "/frange"
SlashCmdList.FRANGE = function(message)
  local command = (message or ""):lower():match("^%s*(%S*)")
  if command == "" then if _G.KHQOL and _G.KHQOL.OpenModule then _G.KHQOL:OpenModule("range") else FR:OpenSettings() end
  elseif command == "test" then FR:CycleTest()
  elseif command == "lock" then FR:ToggleLock(true)
  elseif command == "unlock" then FR:ToggleLock(false)
  elseif command == "reset" then FR:ResetDB(); FR:Print("Character settings reset.")
  elseif command == "api" then FR.Range:DescribeAPI()
  elseif command == "melee" then FR.Distance:DescribeMeleeHint()
  else FR:Print("/frange, /frange test, /frange lock, /frange unlock, /frange reset, /frange api") end
end
