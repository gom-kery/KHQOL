local K=_G.KHQOL
local FR=K.modules.range
local D={requested={}}
FR.Distance=D
local call,number=K.PublicCall,K.IsPublicNumber
local boolean=FR.Range.ReadBoolean
local field=FR.Range.PublicField
local metersPerYard=1 -- Native game-distance numbers are presented as metres.
D.metersPerYard=metersPerYard

function D:Invalidate(itemsOnly)
  self.items=nil;self.itemChecks=nil
  if not itemsOnly then self:InvalidateSpells() end
end

function D:InvalidateSpells()
  self.spells=nil;self.referenceReach=nil
end
function D:InvalidateItems(ids)
  self.items=nil
  if self.itemChecks then for id in pairs(ids) do self.itemChecks[id]=nil end end
end

function D:BuildItems()
  local perf,stamp=FR:BeginRangeWork("BuildItems")
  self.itemChecks=self.itemChecks or {}
  local item=C_Item
  self.items={friend={},harm={}}
  for relation,tiers in pairs(FR.distanceItems) do
    for yards,ids in pairs(tiers) do
      local probes={}
      for _,id in ipairs(ids) do
        local ready=self.itemChecks[id]
        local cached
        if ready==nil then
          cached=boolean(item and item.IsItemDataCachedByID,id)
          if cached==nil then cached=type(call(item and item.GetItemInfo or GetItemInfo,id))=="string" end
          if cached then
            ready=boolean(item and item.ItemHasRange or ItemHasRange,id)
            if ready~=nil then self.itemChecks[id]=ready end
          end
        else cached=true end
        if ready==true then
          probes[#probes+1]=id
          if #probes==2 then break end
        elseif not cached and not self.requested[id] then
          self.requested[id]=true
          call(item and item.RequestLoadItemDataByID,id)
        end
      end
      if #probes>0 then self.items[relation][#self.items[relation]+1]={yards=yards,ids=probes} end
    end
    table.sort(self.items[relation],function(a,b) return a.yards<b.yards end)
  end
  if perf then perf:EndRangeWork("BuildItems",stamp) end
end

function D:BuildSpells()
  local perf,stamp=FR:BeginRangeWork("BuildSpells")
  local spells={friend={},harm={}}
  for _,option in ipairs(FR:GetBookCandidates()) do
    local id=option.value
    local reach=self:ReadSpellReach(id,option.text)
    local minimum,maximum=reach and reach.lower,reach and reach.upper
    local selected=FR.db.rangedSpellID or FR.db.rangeSpellID
    if self:HybridEnabled() and id==selected then reach=nil;minimum=nil;maximum=nil end
    -- Zero-range/next-swing spells do not provide a numeric reach radius.
    if number(minimum) and number(maximum) and minimum>=0 and maximum>minimum and maximum<=200 then
      local relation
      if boolean(C_Spell and C_Spell.IsSpellHarmful or IsHarmfulSpell,id)==true then relation="harm"
      elseif boolean(C_Spell and C_Spell.IsSpellHelpful or IsHelpfulSpell,id)==true then relation="friend" end
      if relation then spells[relation][#spells[relation]+1]={id=reach.id,name=reach.name,lower=minimum,upper=maximum} end
    end
  end
  self.spells=spells
  if perf then perf:EndRangeWork("BuildSpells",stamp) end
end

function D:Actual(unit)
  local square,checked=call(UnitDistanceSquared,unit)
  if checked==true and number(square) and square>=0 then return math.sqrt(square),"UnitDistanceSquared" end
  local px,py,pz,map=call(UnitPosition,"player")
  local x,y,z,targetMap=call(UnitPosition,unit)
  if not number(px) or not number(py) or not number(pz) or not number(map) or map<0
    or not number(x) or not number(y) or not number(z) or not number(targetMap) or map~=targetMap
    or (px==0 and py==0 and pz==0) or (x==0 and y==0 and z==0) then return end
  local squareDistance=(x-px)^2+(y-py)^2+(z-pz)^2
  if number(squareDistance) then return math.sqrt(squareDistance),"UnitPosition" end
end

local function lower(result,value,open)
  if not result.lower or value>result.lower then result.lower,result.lowerOpen=value,open
  elseif value==result.lower then result.lowerOpen=result.lowerOpen or open end
end
local function upper(result,value,open)
  if not result.upper or value<result.upper then result.upper,result.upperOpen=value,open
  elseif value==result.upper then result.upperOpen=result.upperOpen or open end
end
local function coherent(result)
  return not result.lower or not result.upper or result.lower<result.upper
    or (result.lower==result.upper and not result.lowerOpen and not result.upperOpen)
end

function D:Bounds(unit,relation)
  local perf,stamp=FR:BeginRangeWork("Bounds")
  if not self.items then self:BuildItems() end
  if not self.spells then self:BuildSpells() end
  local result={kind="range",lower=0,lowerOpen=false,source="range checks"}
  local known=false
  for _,tier in ipairs(self.items[relation] or {}) do
    for _,id in ipairs(tier.ids) do
      local within=boolean(C_Item and C_Item.IsItemInRange,id,unit)
      if within==nil then within=boolean(IsItemInRange,id,unit) end
      if within~=nil then
        known=true
        if within then upper(result,tier.yards,false) else lower(result,tier.yards,true) end
        break
      end
    end
  end
  local minimumSpells={}
  for _,probe in ipairs(self.spells[relation] or {}) do
    local name=probe.name
    local within=FR.Range:IsSpellInRange(probe.id,name,unit)
    if within==true then
      known=true;lower(result,probe.lower,false);upper(result,probe.upper,false)
    elseif within==false then
      if probe.lower==0 then known=true;lower(result,probe.upper,true)
      else minimumSpells[#minimumSpells+1]=probe end
    end
  end
  -- A failed minimum-range spell alone cannot distinguish too close from too
  -- far. Only independent bounds can remove one side of that disjunction.
  for _,probe in ipairs(minimumSpells) do
    if result.lower and result.lower>=probe.lower then lower(result,probe.upper,true);known=true
    elseif result.upper and result.upper<=probe.upper then upper(result,probe.lower,true);known=true end
  end
  if self:ApplyReference(result,unit) then known=true end
  if not known or not coherent(result) then result={kind="unknown"} end
  if perf then perf:EndRangeWork("Bounds",stamp) end
  return result
end

function D:Measure(unit)
  unit=unit or "target"
  if boolean(UnitExists,unit)~=true then return end
  -- A corpse must not fall through to the unknown-distance glyph.
  local dead=boolean(UnitIsDeadOrGhost,unit)
  if dead~=false then return end
  if boolean(UnitIsUnit,unit,"player")==true then return {kind="exact",value=0,self=true,source="self"} end
  if boolean(UnitIsVisible,unit)==false then return {kind="unknown"} end
  local value,source=self:Actual(unit)
  if number(value) and value>=0 then return {kind="exact",value=value,source=source} end
  if FR.db.distance.measurement=="exact" then return {kind="unknown",reason="exact-unavailable",source="public exact distance unavailable"} end
  local relation
  if boolean(UnitCanAttack,"player",unit)==true then relation="harm"
  elseif boolean(UnitCanAssist,"player",unit)==true then relation="friend" end
  return relation and self:Bounds(unit,relation) or {kind="unknown"}
end

function D:IsBeyond(result)
  local limit=self:DisplayCap()/self:Multiplier()
  if result.kind=="exact" then return result.value>limit+1e-7 end
  return result.kind=="range" and result.lower and (result.lower>limit+1e-7 or math.abs(result.lower-limit)<1e-7 and result.lowerOpen==true) or false
end

function D:DisplayCap()
  return math.max(45,math.min(80,math.floor(FR.db.distance.maxMeters+.5)))
end

function D:Multiplier()
  return metersPerYard
end

function D:SpellReference(slot,unit)
  local db=FR.db
  local id
  if slot=="melee" then id=db.meleeSpellID or db.hunterMeleeSpellID else id=db.rangedSpellID or db.rangeSpellID end
  if not number(id) or id<=0 then return end
  local info=call(C_Spell and C_Spell.GetSpellInfo,id)
  local maximum=field(info,"maxRange")
  if not number(maximum) then
    local _,_,_,_,_,legacyMax=call(GetSpellInfo,id);maximum=legacyMax
    if not number(maximum) then
      self.referenceRequests=self.referenceRequests or {}
      if not self.referenceRequests[id] then self.referenceRequests[id]=true;call(C_Spell and C_Spell.RequestLoadSpellData,id) end
    end
  end
  local within=FR.Range:CheckReferenceSpell(id,db[slot.."SpellName"],unit or "target")
  if not K.IsPublicValue(within) or within~=true and within~=false or not number(maximum) or maximum<=0 then within=nil end
  return {id=id,maximum=number(maximum) and maximum>0 and maximum or nil,within=within,
    name=field(info,"name") or db[slot.."SpellName"]}
end

function D:SpellReferenceText(unit)
  local parts={}
  for _,entry in ipairs({{"melee","근접"},{"ranged","원거리"}}) do
    local info=self:SpellReference(entry[1],unit)
    if info then
      local maximum=info.maximum and (" 최대 "..string.format("%.0f",info.maximum*metersPerYard).."m") or " 최대 미확인"
      local state=info.within==true and "안" or info.within==false and "밖" or "미확인"
      local color=info.within==true and "4dff66" or info.within==false and "ff4545" or "cccccc"
      parts[#parts+1]="|cff"..color..entry[2]..maximum.." · "..state.."|r"
    end
  end
  return #parts>0 and table.concat(parts,"  /  ") or "기준 주문 미등록 · 스킬 유효 거리에서 등록"
end

function D:FrameHeight(size) return size+16 end

function D:ThresholdValue(key)
  return math.floor(self:EffectiveThresholds()[key]*self:Multiplier()+.5)
end

function D:ReferenceState(result)
  if not result or result.kind=="unknown" then return "unknown" end
  local maximum=self:EffectiveThresholds().rangedMax
  if result.kind=="exact" then return result.value<=maximum and "inside" or "outside" end
  if result.upper and result.upper<=maximum then return "inside" end
  if result.lower and (result.lower>maximum or result.lower==maximum and result.lowerOpen) then return "outside" end
  return "boundary"
end

function D:DisplayBounds(result)
  local cfg=FR.db.distance
  local multiplier=self:Multiplier()
  local lo,hi=result.lower,result.upper
  if result.kind=="exact" then lo,hi=result.value,result.value end
  local maximum=self:ThresholdValue("rangedMax")
  local step=cfg.bucketSize
  -- Expand to whole-number bins anchored at the configured ranged maximum.
  -- Never choose one small bin when the API spans two or more bins.
  local low=lo and math.max(0,maximum+1+math.floor((math.floor(lo*multiplier+1e-7)-(maximum+1))/step)*step)
  local high=hi and maximum+math.ceil((math.ceil(hi*multiplier-1e-7)-maximum)/step)*step
  if hi and hi<=self:EffectiveThresholds().nearMax then high=math.min(high,self:ThresholdValue("nearMax")) end
  return low,high
end

-- Read the existing editable boundaries. Never change measurement/color data.
function D:FixedDisplayBounds(result,unitToken)
  local cfg=FR.db.distance
  if not cfg.fixedBuckets or FR.db.displayMode~="distance" or cfg.measurement~="auto" or cfg.format~="range"
    or unitToken and unitToken~="target" then return end
  local lo,hi,open=result.lower,result.upper,result.lowerOpen
  if result.kind=="exact" then lo,hi,open=result.value,result.value,false
  elseif result.kind~="range" then return end
  lo=lo or 0
  if not number(lo) or lo<0 or hi~=nil and (not number(hi) or hi<lo or hi==lo and (open or result.upperOpen)) then return end
  local cap=self:DisplayCap()/self:Multiplier()
  local t=self:EffectiveThresholds()
  local boundaries={0}
  local function add(value)
    if number(value) and value>0 and value<=cap then boundaries[#boundaries+1]=value end
  end
  add(t.nearMax);add(t.rangedMin);add(t.rangedMax)
  if FR.db.deadZoneEnabled and FR.Range:UsesRangedWeapon()==true then add(t.deadMin);add(t.deadMax) end
  for _,row in ipairs(cfg.colorRanges or {}) do if row.enabled then local a,b=self:ColorEdges(row);add(a);add(b) end end
  add(cap);table.sort(boundaries)
  local unique={}
  for _,v in ipairs(boundaries) do if unique[#unique]~=v then unique[#unique+1]=v end end
  local lower,upper
  for i=2,#unique do
    local edge=unique[i]
    if not lower and (lo<edge or lo==edge and not open) then lower=unique[i-1] end
    if hi and not upper and hi<=edge then upper=edge end
  end
  lower=lower or cap
  -- A cross-boundary estimate uses the union of touched bins, not its midpoint.
  return lower*self:Multiplier(),upper and upper*self:Multiplier() or nil,not upper
end
local function fixedLabel(value) return string.format("%.0f",value) end
function D:Format(result,unitToken)
  if not result or result.kind=="unknown" then return "-" end
  if result.self then return "0" end
  local cfg=FR.db.distance
  local unit=cfg.showUnit and " m" or ""
  local cap=self:DisplayCap()
  if self:IsBeyond(result) then return tostring(cap).."+"..unit end
  local fixedLo,fixedHi,fixedBeyond=self:FixedDisplayBounds(result,unitToken)
  if fixedLo then
    if fixedHi then return fixedLabel(fixedLo).."~"..fixedLabel(fixedHi)..unit end
    return fixedLabel(fixedLo).."~"..fixedLabel(cap).."+"..unit
  end
  local text
  if result.kind=="exact" and cfg.format=="single" then
    local value=result.value*self:Multiplier()
    local step=cfg.singleStep or 1
    local rounded=math.floor(value/step+.5)*step
    local maximum=self:ThresholdValue("rangedMax")
    local state=self:ReferenceState(result)
    if state=="outside" and rounded<=maximum then rounded=(math.floor(maximum/step)+1)*step
    elseif state=="inside" and rounded>maximum then rounded=math.floor(maximum/step)*step end
    text=string.format("%.0f",math.min(cap,rounded))
  else
    local lo,hi=self:DisplayBounds(result)
    if cfg.format=="single" then
      local step=cfg.singleStep or 1;local factor=self:Multiplier()
      hi=result.upper and math.ceil(result.upper*factor/step-1e-7)*step
      lo=result.lower and math.max(0,math.floor(result.lower*factor/step+1e-7)*step)
      text=hi and ("~"..math.min(cap,hi)..(hi>cap and "+" or "")) or (string.format("%.0f",math.min(cap,lo or 0)).."+")
    elseif hi then text=string.format("%.0f~%.0f",math.min(cap,lo or 0),math.min(cap,hi))..(hi>cap and "+" or "")
    else text=string.format("%.0f",math.min(cap,lo or 0)).."+" end
  end
  if result.kind=="exact" and cfg.format=="single" then
    local value=result.value*self:Multiplier();text=string.format("%.0f",tonumber(text) or value)
  end
  text=text..unit
  return text
end

function D:ColorKey(result,unit)
  if not result or result.kind=="unknown" then return "neutral" end
  local lo,hi,loOpen,hiOpen
  if result.kind=="exact" then lo,hi=result.value,result.value
  else lo,hi,loOpen,hiOpen=result.lower,result.upper,result.lowerOpen,result.upperOpen end
  unit=unit or "target"
  local t=self:EffectiveThresholds()
  if hi and hi<=t.nearMax then return "near" end
  if self:IsBeyond(result) then return "far" end
  local weapon=FR.Range:UsesRangedWeapon()==true and boolean(UnitCanAttack,"player",unit)==true
  if weapon and FR.db.deadZoneEnabled then
    local aboveMin=lo and (lo>t.deadMin or lo==t.deadMin and loOpen)
    local belowMax=hi and (hi<t.deadMax or hi==t.deadMax and hiOpen)
    if aboveMin and belowMax and FR.Range:CheckWeaponMelee(unit)==false
      and FR.Range:CheckConfiguredSpell(unit)==false then return "dead" end
  end
  local threshold=weapon and FR.db.deadZoneEnabled and math.max(t.rangedMin,t.deadMax) or t.rangedMin
  if hi and hi<=t.rangedMax and lo and (lo>threshold or lo==threshold and (threshold>t.nearMax or loOpen)) then return "ranged" end
  return "neutral"
end

function FR:SetDisplayMode(mode)
  if mode~="distance" and mode~="skills" then return end
  K.PositionStore:FinishFrameDrag(self.Display.frame)
  self.db.displayMode=mode;self.testState=nil;D:Invalidate();self.Display:Hide()
  self:RefreshDisplay(true);self:UpdateSettings()
end

-- Thresholds use native game-distance numbers, presented as integer metres.
function D:SetThreshold(key,value)
  local n=tonumber(value)
  if not number(n) or n~=math.floor(n) or n<0 or n>200 then return false,"0~200 범위의 정수를 입력하세요." end
  local t=K.CopyProfileValue(FR.db.distance.thresholds)
  if t[key]==nil then return false end
  t[key]=n/self:Multiplier()
  if t.deadMin>t.deadMax or t.nearMax>t.rangedMin or t.rangedMin>t.rangedMax then
    return false,"근접 최대 ≤ 원거리 최소 ≤ 원거리 최대, 데드존 최소 ≤ 최대를 확인하세요."
  end
  FR.db.distance.thresholds=t
  FR:RefreshDisplay(true)
  return true
end

function D:BuildSettings(panel)
  local UI=K.UI
  local b=UI:CreateBuilder(panel,0)
  local function cfg() return FR.db.distance end
  local function changed() FR:RefreshDisplay(true) end
  local function set(key)
    return function(value)
      if key=="locked" then K.PositionStore:FinishFrameDrag(FR.Display.frame) end
      cfg()[key]=value;changed()
    end
  end
  local function get(key) return function() return cfg()[key] end end
  local function targetNumeric() return FR.db.displayMode=="distance" end
  b:Section("대상 거리")
  b:Dropdown("거리 측정 방식",{{value="auto",text="자동 · 추정 허용"},{value="exact",text="정확한 거리만 · 1단위"}},get("measurement"),function(v)
    cfg().measurement=v;if v=="exact" then cfg().format="single";cfg().singleStep=1 end
    changed();FR:UpdateSettings()
  end)
  b:Dropdown("거리 형식",{{value="range",text="범위"},{value="single",text="단일 값"}},get("format"),set("format"))
  local fixed=b:Checkbox("고정 구간 표시",get("fixedBuckets"),set("fixedBuckets"),function()
    return targetNumeric() and cfg().measurement=="auto" and cfg().format=="range"
  end)
  UI:AttachTooltip(fixed,"고정 구간 표시","대상 거리·자동·범위에서 아래 거리 색상의 기본/사용자 구간 경계를 정수로 표시합니다. 여러 구간에 걸친 추정은 해당 구간 전체를 포함해 표시합니다. 색상·공격 가능 판정은 바꾸지 않습니다.")
  local hybrid=b:Checkbox("등록 스킬로 거리 보정",function() return cfg().hybridSpell~=false end,function(v)
    cfg().hybridSpell=v;D:Invalidate();changed();FR:UpdateSettings()
  end,function() return cfg().measurement=="auto" end)
  UI:AttachTooltip(hybrid,"등록 스킬로 거리 보정","원거리 판정 주문의 사거리 안·밖과 기존 거리 추정을 함께 사용합니다. 특성 변경 시 스킬 최대 사거리와 연결된 표시 경계를 자동 갱신합니다. 판정 불가는 기존 추정을 유지합니다.")
  self.hybridLabel=b:Description(self:HybridText(),true)
  local meleeHint=b:Checkbox("근접 기본공격 거리 안내",get("meleeHint"),set("meleeHint"),targetNumeric)
  UI:AttachTooltip(meleeHint,"근접 기본공격 거리 안내","전투 중 공격 가능한 살아 있는 대상이 근접 기본공격 사거리 밖으로 확인되면 별도 안내 문구를 표시합니다. 기본공격의 사거리 판정을 얻지 못하면 표시하지 않습니다.")
  local dungeon=b:Checkbox("근접 안내를 던전에서만 표시",get("meleeHintDungeonOnly"),set("meleeHintDungeonOnly"),targetNumeric)
  UI:AttachTooltip(dungeon,"근접 안내를 던전에서만 표시","켜면 인스턴스 던전·공격대에서만 표시합니다. 전장·투기장·야외는 제외합니다. 기본 OFF입니다.")
  b:Description("도적·전사, 보호·징벌 성기사, 고양 주술사, 표범/곰으로 변신한 야성 드루이드만 실전 안내 대상입니다. 특성 미투자·동률·조회 실패 시 표시하지 않습니다. 미리보기는 직업·특성·장소와 별개입니다.")
  local preview=b:Checkbox("근접 안내 미리보기",function() return D:HintPreviewActive() end,function(v)
    D:SetHintPreview(v,panel);FR:UpdateSettings()
  end,targetNumeric)
  UI:AttachTooltip(preview,"근접 안내 미리보기","이 설정이 보이는 동안 전투·대상·사거리와 관계없이 현재 문구/위치/색상으로 안내를 보여줍니다. 설정을 닫거나 다른 화면/프로필로 바꾸면 종료합니다. 실전 안내 켜짐/꺼짐 설정은 바꾸지 않습니다.")
  panel:HookScript("OnHide",function() D:EndHintPreview(panel) end)
  local function hintEnabled() return targetNumeric() and (cfg().meleeHint or D:HintPreviewActive()) end
  b:Flush()
  b:Edit("근접 거리 안내 문구",get("meleeHintText"),function(v) D:SetMeleeHintText(v) end,hintEnabled)
  local cx,cy=b:Cell("field",2,UI.Theme.ColorRowHeight)
  local function hintColor() return unpack(cfg().meleeHintColor) end
  local function setHintColor(r,g,bl,a) cfg().meleeHintColor={r,g,bl,a or 1};changed() end
  local color=UI:CreateColorPicker(panel,"근접 안내 색상",cx,cy,hintColor,setHintColor,hintEnabled)
  UI.SettingsNavigation:Attach(panel,color,"근접 안내 색상",hintColor,setHintColor,hintEnabled)
  b:Flush()
  b:Slider("근접 안내 글자 크기",12,60,1,function() return D:HintFontSize() end,set("meleeHintSize"),function(v) return v.." px" end,hintEnabled)
  local anchor=b:Dropdown("근접 안내 위치 기준",{{value="distance",text="거리 표시 기준"},{value="screen",text="화면 중앙 기준"}},get("meleeHintAnchor"),set("meleeHintAnchor"),hintEnabled)
  UI:AttachTooltip(anchor,"근접 안내 위치 기준","거리 표시 기준은 숫자를 따라 이동합니다. 화면 중앙 기준은 거리 숫자 위치와 독립적으로 배치합니다. X·Y 값은 선택한 기준으로부터의 위치입니다.")
  b:Flush()
  b:Slider("근접 안내 X 위치",-3000,3000,1,get("meleeHintX"),set("meleeHintX"),nil,hintEnabled)
  b:Slider("근접 안내 Y 위치",-3000,3000,1,get("meleeHintY"),set("meleeHintY"),nil,hintEnabled)
  b:Flush()
  b:Button("근접 안내 위치 초기화",function()
    cfg().meleeHintAnchor="distance";cfg().meleeHintX=0;cfg().meleeHintY=-36;changed();FR:UpdateSettings()
  end,nil,hintEnabled)
  b:Dropdown("거리 단위",{{value="m",text="미터 (m)"}},function() return "m" end,function() end,function() return false end)
  b:Checkbox("거리 단위 글자 표시",get("showUnit"),set("showUnit"))
  b:Description("게임 거리 숫자를 그대로 미터로 표시합니다. 야드 환산은 하지 않으며, m 글자를 숨겨도 같은 미터 구간을 사용합니다.",true)
  b:Slider("거리 구간 간격",1,10,1,get("bucketSize"),set("bucketSize"),function(v) return tostring(v) end)
  b:Slider("단일 값 표시 간격",1,5,1,get("singleStep"),set("singleStep"),tostring,function() return cfg().format=="single" end)
  b:Description("1단위 측정은 '정확한 거리만'을 선택하세요. 게임이 정확한 거리를 공개하지 않는 대상은 -로 표시합니다. 자동 모드의 ~는 구간 추정이며 중간 거리를 임의로 만들지 않습니다.",true)
  self.measurementLabel=b:Description("현재 대상: 확인 중",true)
  b:Slider("최대 표시 거리 (45~80m)",45,80,5,get("maxMeters"),set("maxMeters"),function(v) return string.format("%.0f m",v) end)
  b.cells[#b.cells].visible=function() return cfg().unit=="m" end
  b:Flush()
  b:Slider("거리 글자 크기",20,40,1,get("size"),set("size"),function(v) return v.." px" end,targetNumeric)
  b:PositionLock("거리 위치 잠금",get("locked"),set("locked"),targetNumeric)
  b:Slider("거리 X 위치",-3000,3000,1,get("x"),set("x"),nil,targetNumeric)
  b:Slider("거리 Y 위치",-3000,3000,1,get("y"),set("y"),nil,targetNumeric)
  b:Button("거리 위치 초기화",function()
    K.PositionStore:FinishFrameDrag(FR.Display.frame)
    cfg().x,cfg().y=FR.defaults.distance.x,FR.defaults.distance.y;changed()
  end,nil,targetNumeric)
  b:Section("거리 색상")
  local colorHeader=b.disclosures[#b.disclosures]
  self.thresholdControls={}
  local feedback
  for _,entry in ipairs({{"near","근접","nearMax"},{"dead","원거리 무기 데드존","deadMin","deadMax"},
      {"ranged","원거리","rangedMin","rangedMax"},{"far","최대 거리"},{"neutral","중립·미확인"}}) do
    local key,title,first,second=unpack(entry)
    local row=CreateFrame("Frame",nil,panel);row:SetSize(panel:GetWidth(),44)
    local label=UI:CreateLabel(row,title,0,-6)
    local sep=UI:CreateLabel(row,key=="far" and "+" or "~",0,-6)
    if key=="neutral" then sep:Hide() end
    local inputs={}
    local enabled=key=="dead" and function() return FR.Range:UsesRangedWeapon()==true end or nil
    for _,fieldKey in ipairs({first,second}) do
      local function valueText()
        return tostring(math.floor(cfg().thresholds[fieldKey]*D:Multiplier()+.5))
      end
      local input=UI:CreateEditBox(row,0,0,70,valueText,function(value)
        if tonumber(value)==tonumber(valueText()) then return end
        local ok,message=D:SetThreshold(fieldKey,value)
        if feedback then feedback:SetText(ok and "" or message) end
        UI:Refresh(panel)
      end,enabled)
      input:SetMaxLetters(12)
      inputs[#inputs+1]=input
      UI.SettingsNavigation:Attach(row,input,title..(second and (#inputs==1 and " 최소" or " 최대") or " 최대"),nil,nil,enabled)
    end
    local cap
    if key=="far" then
      cap=UI:CreateLabel(row,"",0,-6)
      local refresh=CreateFrame("Frame",nil,row)
      refresh.Refresh=function() cap:SetText(tostring(D:DisplayCap())) end
      UI:RegisterControl(row,refresh);refresh:Refresh()
    end
    local picker=UI:CreateColorPicker(row,"",0,24,function() return unpack(cfg().colors[key]) end,function(r,g,bl,a)
      cfg().colors[key]={r,g,bl,a or 1};changed()
    end,enabled,nil,true)
    UI.SettingsNavigation:Attach(row,picker,title.." 구간",nil,nil,enabled)
    local function fit()
      local width=row:GetWidth()
      local start=math.min(180,math.max(138,width*.28))
      local inputWidth=math.max(46,math.min(76,(width-start-picker:GetWidth()-48)/2))
      local minX=start
      local separatorX=minX+inputWidth+6
      local maxX=separatorX+18
      local pickerX=maxX+inputWidth+12
      label:SetWidth(start-12)
      if #inputs==2 then
        inputs[1]:ClearAllPoints();inputs[1]:SetPoint("TOPLEFT",minX,0);inputs[1]:SetWidth(inputWidth)
      end
      if #inputs>0 then
        local last=inputs[#inputs];last:ClearAllPoints();last:SetPoint("TOPLEFT",maxX,0);last:SetWidth(inputWidth)
      end
      if cap then
        cap:ClearAllPoints();cap:SetPoint("TOPLEFT",maxX,-6);cap:SetWidth(inputWidth)
        sep:ClearAllPoints();sep:SetPoint("TOPLEFT",maxX+inputWidth-8,-6)
      else
        sep:ClearAllPoints();sep:SetPoint("TOPLEFT",separatorX,-6)
      end
      picker:ClearAllPoints();picker:SetPoint("TOPLEFT",pickerX,0)
      return 44
    end
    self.thresholdControls[key]={row=row,inputs=inputs,separator=sep,picker=picker,label=label,cap=cap,fit=fit}
    fit()
  end
  self:BuildColorRows(b,panel,colorHeader)
  feedback=b:Description("",true)
  b.cells[#b.cells].visible=function() return feedback and feedback:GetText()~="" end
  b:Flush();b:Reflow()
end

function D:UpdateMeasurementLabel(result)
  if self.hybridLabel and self.hybridLabel:IsVisible() then
    local message=self:HybridText()
    if self.hybridLabel:GetText()~=message then self.hybridLabel:SetText(message) end
  end
  local label=self.measurementLabel
  if not label or not label:IsVisible() then return end
  local text="현재 대상: 확인 불가"
  if result and result.kind=="exact" then text="현재 대상: 정확한 거리 · 설정한 표시 간격 적용"
  elseif result and result.reason=="exact-unavailable" then text="현재 대상: 1단위 측정 불가 · 정확한 거리 비공개/미지원"
  elseif result and result.kind=="range" then
    local unit=FR.db.distance.unit;local factor=self:Multiplier()
    local lo=result.lower and string.format("%.0f",math.floor(result.lower*factor)) or "0"
    local hi=result.upper and string.format("%.0f",math.ceil(result.upper*factor)) or "미확인"
    text="현재 대상: 범위 추정 ("..lo.." ~ "..hi.." "..unit..")"
  end
  if label:GetText()~=text then label:SetText(text) end
end
