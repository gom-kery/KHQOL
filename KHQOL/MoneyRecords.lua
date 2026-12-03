local _,K=...
local call=K.PublicCall
local function copper(value)
  return K.IsPublicNumber(value) and value>=0 and value%1==0
end
local function text(value) return K.IsPublicValue(value) and type(value)=="string" and value~="" end
local function identityField(fn,...)
  if type(fn)~="function" then return nil,"missing" end
  local status,value=K.ReadPublicAPI(function(...) return (fn(...)) end,...)
  if status~="ok" then return nil,status end
  if not text(value) then return nil,value==nil and "empty" or "type" end
  return value,"ok"
end
local function realmKey(realm)
  if text(realm) then return realm:gsub("%s",""):lower() end
end
local function sameRealm(a,b) return realmKey(a)~=nil and realmKey(a)==realmKey(b) end
local function nameKey(realm,name)
  if not text(name) or not realmKey(realm) then return end
  local r=realmKey(realm)
  return "moneyname:"..#r..":"..r..":"..#name..":"..name
end
local function recordsFor(self)
  local global=self.db and self.db.globalData
  return type(global)=="table" and global.characterMoney or nil
end
local function aliasTarget(records,row)
  return type(row)=="table" and text(row.aliasOf) and type(records[row.aliasOf])=="table" and row.aliasOf or nil
end

function K:GetCharacterRecordName()
  -- The native full-name helper preserves regional first/surname identities.
  if call(RegionalUniqueNamesEnabled)==true then
    local full=call(NameUtil and NameUtil.GetUnmodifiedUnitFullName,"player")
    if text(full) then return full end
    local first=call(function() return (UnitName("player")) end)
    local surname=call(function() return select(2,UnitName("player")) end)
    if text(first) then return text(surname) and first.." "..surname or first end
    return
  end
  return call(function() return (UnitName("player")) end)
end

local function publicBoolean(fn,arg)
  local status,value=K.ReadPublicAPI(fn,arg)
  if status=="ok" and type(value)=="boolean" then return value end
end
local function validMoneyRealm(row,identity)
  return not identity.regional or row.realmSchema==2
end
local function moneyRealmMatch(row,realm,identity)
  return type(row)=="table" and validMoneyRealm(row,identity) and sameRealm(row.realm,realm)
end

function K:GetCharacterMoneyServer()
  local regional=call(RegionalUniqueNamesEnabled)
  if regional==true then
    local regions={[1]="US",[2]="KR",[3]="EU",[4]="TW",[5]="CN"}
    local regionID=call(GetCurrentRegion)
    local region=K.IsPublicNumber(regionID) and regions[regionID] or nil
    if not region then region=identityField(GetCurrentRegionName) end
    local rules=Enum and Enum.GameRule
    local function active(name)
      local id=call(function() return rules and rules[name] end)
      if not K.IsPublicNumber(id) then return end
      return publicBoolean(C_GameRules and C_GameRules.IsGameRuleActive,id)
    end
    local hardcore=active("HardcoreRuleset")
    local roleplay,pvp=active("RPRuleset"),active("PvPRuleset")
    local serverType
    if hardcore==true then serverType="Hardcore"
    elseif hardcore==false and roleplay~=nil and pvp~=nil then
      if roleplay and pvp then serverType="RP-PvP"
      elseif roleplay then serverType="RP"
      elseif pvp then serverType="PvP"
      else serverType="PvE" end
    end
    local meta={regional=true,region=region,serverType=serverType}
    if not text(region) or not serverType then return nil,"regional-unavailable",meta end
    return "regional:"..region:upper()..":"..serverType,"regional-rules",meta
  elseif regional~=false and type(RegionalUniqueNamesEnabled)=="function" then
    return nil,"regional-unavailable",{regional=true}
  end
  -- Only legacy clients use the second UnitFullName result as a realm.
  -- On Forever this result is a surname and must never partition money.
  local realm,state=identityField(GetRealmName)
  if not realm then
    local normalized=identityField(GetNormalizedRealmName)
    if normalized then realm=normalized;state="normalized-realm" end
  end
  if not realm and type(UnitFullName)=="function" then
    local candidate=call(function() return select(2,UnitFullName("player")) end)
    if text(candidate) then realm=candidate;state="unit-realm" end
  end
  return realm,state,{regional=false}
end

function K:GetCharacterRecordIdentity()
  local guid,gs=identityField(UnitGUID,"player")
  local realm,rs,server=self:GetCharacterMoneyServer()
  local faction,fs=identityField(UnitFactionGroup,"player")
  local display=self:GetCharacterRecordName()
  local detail={guid=gs,realm=rs,faction=fs,name=text(display) and "ok" or "empty",display=display,regional=server.regional,region=server.region,serverType=server.serverType}
  local previous=self.moneySessionIdentity
  if not guid and previous and previous.guid and sameRealm(realm,previous.realm)
    and (not text(display) or display==previous.name) then guid=previous.guid;detail.guid="session-cache" end
  local key=guid
  if key then detail.key="guid"
  elseif realm and text(display) then
    -- Reuse a single previously public identity matching this complete name.
    -- Never interpret a protected GUID, guess an ID, or merge two GUID rows.
    local records=recordsFor(self);local found,count=nil,0
    if type(records)=="table" then for id,row in pairs(records) do
      if text(id) and type(row)=="table" and not aliasTarget(records,row)
        and moneyRealmMatch(row,realm,detail) and row.name==display then found=id;count=count+1 end
    end end
    if count==1 then key=found;detail.key="saved-name-match"
    elseif count==0 then key=nameKey(realm,display);detail.key="name-realm"
    else detail.key="ambiguous" end
  end
  if not key or not realm then return nil,nil,nil,detail end
  self.moneySessionIdentity={guid=guid,key=key,realm=realm,faction=faction,name=display}
  return key,realm,faction,detail
end

local stateNames={ok="정상",missing="API 없음",empty="빈 값",type="형식 불일치",error="조회 오류",unreadable="비공개",
  ["regional-rules"]="지역·서버유형 사용",["regional-unavailable"]="지역·서버유형 확인 불가",["unit-realm"]="캐릭터 서버 사용",["session-cache"]="이전 공개 식별 사용",guid="GUID",
  ["normalized-realm"]="정규 서버 이름 사용",["name-realm"]="이름+서버",["saved-name-match"]="기존 이름 기록 연결",ambiguous="중복 이름 기록"}
function K:CharacterMoneyIdentityText(detail)
  detail=detail or {}
  return "GUID: "..(stateNames[detail.guid] or "확인 불가").." / 서버: "..(stateNames[detail.realm] or "확인 불가")..
    " / 진영: "..(stateNames[detail.faction] or "확인 불가").." / 이름: "..(stateNames[detail.name] or "확인 불가")..
    " / 기록 기준: "..(stateNames[detail.key] or "확인 불가")..
    (detail.regional and (" / 지역·유형: "..(detail.region or "미확인").."·"..(detail.serverType or "미확인")) or "")
end

function K:RecordCharacterMoney(source)
  if self.moneyWritesSuspended then self.moneySampleState="suspended";return end
  if not self.db then self.moneySampleState="db-not-ready";return end
  local key,realm,faction,identity=self:GetCharacterRecordIdentity()
  local amount=call(GetMoney)
  if not key then self.moneySampleState="identity";return end
  if not copper(amount) then self.moneySampleState="amount-unavailable";return end
  local global=self.db.globalData
  if global~=nil and type(global)~="table" then return end
  local records=global and global.characterMoney
  if records~=nil and type(records)~="table" then return end
  local old=records and records[key]
  local fallbackKey=nameKey(realm,identity.display)
  local previous=old or (records and fallbackKey and records[fallbackKey])
  -- A passive zero at load/unload must not erase a known positive balance.
  -- A real PLAYER_MONEY change to zero remains a valid balance.
  if amount==0 and source~="PLAYER_MONEY" and type(previous)=="table"
    and (sameRealm(previous.realm,realm) or identity.key=="guid" and previous==old) and copper(previous.copper) and previous.copper>0 then
    self.moneySampleState="zero-held";return
  end
  local display=identity.display
  if not text(display) and type(old)=="table" and (sameRealm(old.realm,realm) or identity.key=="guid") then display=old.name end
  if not text(display) then self.moneySampleState="name-unavailable";return end
  local class=call(function() return select(2,UnitClass("player")) end)
  if not text(class) then class=type(old)=="table" and old.class or nil end
  self.db.globalData=self.db.globalData or {};global=self.db.globalData
  global.characterMoney=global.characterMoney or {};records=global.characterMoney
  local oldNameKey=nameKey(realm,display)
  -- Preserve a fallback record as an alias once a public GUID becomes available.
  if identity.key=="guid" and oldNameKey~=key and type(records[oldNameKey])=="table" then
    records[oldNameKey].aliasOf=key
  end
  local legacyRealm=type(old)=="table" and (old.legacyRealm or old.realmSchema~=2 and old.realm) or nil
  records[key]={realm=realm,realmSchema=identity.regional and 2 or nil,region=identity.region,serverType=identity.serverType,
    legacyRealm=legacyRealm,faction=faction or type(old)=="table" and old.faction or nil,name=display,class=class,copper=amount,source=source or "sample"}
  self.moneyRetry=nil;self.moneySampleState="written"
  return true
end

function K:GetCharacterMoneySummary()
  local key,realm,faction,identity=self:GetCharacterRecordIdentity()
  local records=recordsFor(self)
  local amount=not self.moneyWritesSuspended and call(GetMoney) or nil
  local status=copper(amount) and "current" or "unavailable"
  if not key then return nil,{},"identity",nil,identity end
  local ownNameKey=nameKey(realm,identity.display)
  if amount==0 and self.moneySampleState=="zero-held" then
    local old=type(records)=="table" and (records[key] or ownNameKey and records[ownNameKey])
    if type(old)=="table" and (moneyRealmMatch(old,realm,identity) or identity.key=="guid" and records[key]==old) and copper(old.copper) and old.copper>0 then
      amount=old.copper;status="zero-held"
    end
  end
  if not copper(amount) then
    local old=type(records)=="table" and records[key]
    if not (type(old)=="table" and (moneyRealmMatch(old,realm,identity) or identity.key=="guid" and records[key]==old) and copper(old.copper)) then
      old=type(records)=="table" and ownNameKey and records[ownNameKey]
    end
    if type(old)=="table" and (moneyRealmMatch(old,realm,identity) or identity.key=="guid" and records[key]==old) and copper(old.copper) then amount=old.copper;status="cached"
    else amount=nil end
  end
  local total,rows,invalid=amount,{},records~=nil and type(records)~="table"
  local pendingRealms=0
  if type(records)=="table" then for id,row in pairs(records) do
    if text(id) and id~=key and not (identity.key=="guid" and id==ownNameKey)
      and type(row)=="table" and not aliasTarget(records,row) then
      if not text(row.name) or not copper(row.copper) then invalid=true
      elseif not validMoneyRealm(row,identity) then pendingRealms=pendingRealms+1
      elseif moneyRealmMatch(row,realm,identity) then
        rows[#rows+1]=row;if total then total=total+row.copper end
      end
    end
  end end
  table.sort(rows,function(a,b) return a.name<b.name end)
  return total,rows,status,invalid,identity,{pendingRealms=pendingRealms}
end

function K:ScheduleCharacterMoneyRetry()
  if self.moneyRetry or not C_Timer or type(C_Timer.After)~="function" then return end
  local ticket={};self.moneyRetry=ticket
  local delays={.5,1.5,3};local attempt=0
  local function nextAttempt()
    attempt=attempt+1
    if attempt>#delays then if K.moneyRetry==ticket then K.moneyRetry=nil end;return end
    C_Timer.After(delays[attempt],function()
      if K.moneyRetry~=ticket then return end
      if not K:RecordCharacterMoney("retry") then nextAttempt() end
    end)
  end
  nextAttempt()
end

function K:ShowCharacterMoney(frame)
  self:RecordCharacterMoney("tooltip")
  local total,rows,_,_,identity=self:GetCharacterMoneySummary()
  -- Summary already includes the player once. Add only a display row here.
  if copper(total) and identity and text(identity.display) then
    local ownAmount=total
    for _,row in ipairs(rows) do ownAmount=ownAmount-row.copper end
    if copper(ownAmount) then
      local class=call(function() return select(2,UnitClass("player")) end)
      rows[#rows+1]={name=identity.display,copper=ownAmount,class=text(class) and class or nil}
    end
  end
  -- UTF-8 Hangul syllables retain 가나다 order under lexical comparison.
  table.sort(rows,function(a,b) return a.name<b.name end)
  local measure=self.moneyColumnMeasure
  if not measure then
    measure=UIParent:CreateFontString(nil,"ARTWORK","GameTooltipText")
    measure:Hide();self.moneyColumnMeasure=measure
  end
  local widths,display={0,0,0},{}
  for i,row in ipairs(rows) do
    local parts={self.HUDText.MoneyParts(row.copper)}
    display[i]={parts=parts,widths={}}
    for j,part in ipairs(parts) do
      measure:SetText(part)
      local width=measure:GetStringWidth()
      display[i].widths[j]=width;widths[j]=math.max(widths[j],width)
    end
  end
  GameTooltip:SetOwner(frame,"ANCHOR_BOTTOM")
  GameTooltip:SetText(total and ("서버 합계 소지금 : "..self.HUDText.FormatMoney(total)) or "서버 합계 소지금 : 확인 불가")
  for i,row in ipairs(rows) do
    local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.class]
    local cell=display[i]
    for j,part in ipairs(cell.parts) do
      local padding=math.floor(widths[j]-cell.widths[j]+.5)
      if padding>0 then cell.parts[j]="|TInterface\\AddOns\\KHQOL\\Media\\MoneyColumnSpacer.tga:1:"..padding.."|t"..part end
    end
    GameTooltip:AddDoubleLine(row.name,table.concat(cell.parts,"  "),
      color and color.r or 1,color and color.g or 1,color and color.b or 1,1,1,1)
  end
  GameTooltip:Show()
end

local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_MONEY","PLAYER_FACTION_CHANGED","UNIT_NAME_UPDATE","PLAYER_LOGOUT"}) do
  pcall(events.RegisterEvent,events,event)
end
events:SetScript("OnEvent",function(_,event,unit)
  if event=="PLAYER_LOGOUT" or event=="PLAYER_LEAVING_WORLD" then
    -- Read no money during teardown. Keep the last ordinary-world sample.
    K.moneyWritesSuspended=true;K.moneyRetry=nil;K.moneySampleState="suspended";return
  end
  if event=="PLAYER_LOGIN" then
    K.moneySessionIdentity=nil;K.moneyWritesSuspended=true;K.moneyRetry=nil;return
  end
  if event=="PLAYER_ENTERING_WORLD" then K.moneyWritesSuspended=nil end
  if event=="PLAYER_FACTION_CHANGED" then K.moneySessionIdentity=nil end
  if event~="UNIT_NAME_UPDATE" or unit=="player" then
    local stored=K:RecordCharacterMoney(event)
    if not stored and (event=="PLAYER_ENTERING_WORLD" or event=="UNIT_NAME_UPDATE") and not K.moneyWritesSuspended then K:ScheduleCharacterMoneyRetry() end
  end
end)
SLASH_KHQOLMONEYDIAG1="/khqolmoneydiag"
SlashCmdList.KHQOLMONEYDIAG=function()
  K:RecordCharacterMoney("diagnostic")
  local key,realm,_,detail=K:GetCharacterRecordIdentity()
  local status,value=K.ReadPublicAPI(GetMoney)
  if status=="ok" and not copper(value) then status="empty" end
  local records=recordsFor(K);local all,same,other,aliases,invalid,pending=0,0,0,0,0,0
  if type(records)=="table" then for _,row in pairs(records) do
    all=all+1
    if type(row)~="table" or not text(row.name) or not copper(row.copper) then invalid=invalid+1
    elseif aliasTarget(records,row) then aliases=aliases+1
    elseif not validMoneyRealm(row,detail) then pending=pending+1
    elseif moneyRealmMatch(row,realm,detail) then same=same+1
    else other=other+1 end
  end end
  local own=key and type(records)=="table" and type(records[key])=="table"
  if DEFAULT_CHAT_FRAME then
    DEFAULT_CHAT_FRAME:AddMessage("[KHQOL 소지금 R9] "..K:CharacterMoneyIdentityText(detail).." / 금액 조회: "..(stateNames[status] or "확인 불가"))
    DEFAULT_CHAT_FRAME:AddMessage(string.format("[KHQOL 소지금 R9] 기록 전체 %d / 같은 서버 %d / 다른 서버 %d / 서버 재확인 %d / 별칭 %d / 잘못된 기록 %d / 현재 저장 %s",all,same,other,pending,aliases,invalid,own and "있음" or "없음").." / 기록 상태: "..(K.moneySampleState or "미수집"))
  end
end
