local K=_G.KHQOL
local FR=K.modules.range
local D=FR.Distance
local call,number=K.PublicCall,K.IsPublicNumber
local field=FR.Range.PublicField
local function reachValues(info)
  local minimum,maximum=field(info,"minRange"),field(info,"maxRange")
  if number(minimum) and number(maximum) and minimum>=0 and maximum>minimum and maximum<=200 then
    return minimum,maximum
  end
end

-- Read the learned spell's current public reach, never a configured colour
-- threshold or cast/usable result. Names also resolve client spell overrides.
function D:ReadSpellReach(id,savedName)
  if not number(id) or id<=0 then return end
  local info=call(C_Spell and C_Spell.GetSpellInfo,id)
  local name=field(info,"name") or savedName
  if type(name)~="string" then name=FR.Range:GetSpellInfo(id) end
  local _,learned=FR.Range:FindSpellBookIndex(id,name)
  if number(learned) and learned>0 and learned~=id then
    id=learned;info=call(C_Spell and C_Spell.GetSpellInfo,id)
  end
  if type(name)=="string" then
    local current=call(C_Spell and C_Spell.GetSpellInfo,name)
    -- A name lookup can return a passive/zero-range row even when the ID
    -- lookup has a valid reach. Only a usable public interval can replace it.
    if reachValues(current) then info=current end
  end
  local minimum,maximum=reachValues(info)
  if not number(minimum) or not number(maximum) then
    local _,_,_,_,lo,hi=call(GetSpellInfo,name or id)
    minimum,maximum=lo,hi
  end
  if not number(minimum) or not number(maximum) or minimum<0 or maximum<=minimum or maximum>200 then return end
  return {id=id,name=field(info,"name") or name,lower=minimum,upper=maximum}
end

function D:HybridEnabled()
  local cfg=FR.db and FR.db.distance
  return cfg and cfg.measurement=="auto" and cfg.hybridSpell~=false
end

function D:ReferenceReach()
  if not self:HybridEnabled() then return end
  local db=FR.db
  local id=db.rangedSpellID or db.rangeSpellID
  if not number(id) or id<=0 then return end
  local name=db.rangedSpellName or db.rangeSpellName
  local cached=self.referenceReach
  if not cached or cached.owner~=db or cached.selected~=id or cached.savedName~=name then
    local reach=FR.Range:IsKnownSpell(id) and self:ReadSpellReach(id,name) or nil
    cached={owner=db,selected=id,savedName=name,reach=reach}
    self.referenceReach=cached
    if not reach then
      self.referenceRequests=self.referenceRequests or {}
      if not self.referenceRequests[id] then
        self.referenceRequests[id]=true;call(C_Spell and C_Spell.RequestLoadSpellData,id)
      end
    end
  end
  return cached.reach
end

-- Runtime display boundaries follow the selected spell. Saved profile rows,
-- colours and manual fallback thresholds are never rewritten by a talent event.
function D:EffectiveThresholds()
  local t=FR.db.distance.thresholds
  local reach=self:ReferenceReach()
  if not reach or reach.upper<t.rangedMin then return t end
  local out={}
  for k,v in pairs(t) do out[k]=v end
  out.rangedMax=reach.upper
  return out
end

function D:ColorEdges(row)
  local old=FR.db.distance.thresholds.rangedMax
  local current=self:EffectiveThresholds().rangedMax
  local lo=row.min==old and current or row.min
  local hi=row.max==old and current or row.max
  if lo<=hi then return lo,hi end
end

function D:ApplyReference(result,unit)
  local reach=self:ReferenceReach()
  if not reach then return false end
  local within=FR.Range:CheckReferenceSpell(reach.id,reach.name,unit)
  result.referenceID=reach.id;result.referenceMaximum=reach.upper
  if within~=true and within~=false then return false end
  result.referenceWithin=within
  local function lower(value,open)
    if not result.lower or value>result.lower then result.lower,result.lowerOpen=value,open
    elseif value==result.lower then result.lowerOpen=result.lowerOpen or open end
  end
  local function upper(value,open)
    if not result.upper or value<result.upper then result.upper,result.upperOpen=value,open
    elseif value==result.upper then result.upperOpen=result.upperOpen or open end
  end
  if within then lower(reach.lower,false);upper(reach.upper,false)
  elseif reach.lower==0 or result.lower and result.lower>=reach.lower then lower(reach.upper,true)
  elseif result.upper and result.upper<=reach.upper then upper(reach.lower,true)
  else return false end -- a minimum-range failure can mean too close OR too far
  result.source="items/spells + reference spell"
  return true
end

function D:HybridText()
  if not self:HybridEnabled() then return "스킬 혼합 측정: 사용 안 함" end
  local reach=self:ReferenceReach()
  if not reach then return "스킬 혼합 측정: 원거리 판정 주문을 등록하세요. 사거리 정보를 읽지 못하면 기존 거리 추정을 유지합니다." end
  local text=string.format("기준 스킬: %s · 최대 %.0fm · 특성 변경 시 다시 확인",reach.name or tostring(reach.id),reach.upper)
  if reach.upper<FR.db.distance.thresholds.rangedMin then return text.." · 원거리 최소값보다 짧아 표시 경계 자동 적용 안 함" end
  return text.."\n원거리 최대와 같은 숫자의 사용자 구간 경계도 함께 적용합니다. 아래 입력값은 저장된 수동 기준입니다."
end

-- Talent/spell events may precede publication of the new spell data. Coalesce
-- their short follow-up read; do not add an idle poll or keep a profile alive.
function D:CancelReachRefresh()
  local pending=self.reachRefresh;self.reachRefresh=nil
  if pending and pending.timer and type(pending.timer.Cancel)=="function" then pcall(pending.timer.Cancel,pending.timer) end
end
function D:QueueReachRefresh()
  if not K:GetEnabled("range") then self:CancelReachRefresh();return end
  local now=call(GetTime)
  local due=number(now) and now+.2 or nil
  local pending=self.reachRefresh
  if pending and pending.owner==FR.db and pending.profile==K.profileGeneration then pending.due=due;return end
  self:CancelReachRefresh()
  local ticket={owner=FR.db,profile=K.profileGeneration,due=due};self.reachRefresh=ticket
  local run
  local function arm(delay)
    if type(C_Timer.NewTimer)=="function" then ticket.timer=C_Timer.NewTimer(delay,run)
    else C_Timer.After(delay,run) end
  end
  run=function()
    if D.reachRefresh~=ticket then return end
    ticket.timer=nil
    if FR.db~=ticket.owner or K.profileGeneration~=ticket.profile or not K:GetEnabled("range") then D.reachRefresh=nil;return end
    local current=call(GetTime)
    if ticket.due and number(current) and current+.0001<ticket.due then arm(ticket.due-current);return end
    D.reachRefresh=nil
    -- Retain this delayed publication check for ranks/talents. The shared book
    -- index makes the rebuild linear; do not replace UNKNOWN with stale data.
    FR.Range:ClearActionSlotCache();D:InvalidateSpells();D:InvalidateMeleeEligibility();FR:RefreshDisplay(true)
    if FR.RefreshSpellBookPanel then FR:RefreshSpellBookPanel(true) end
    if FR.Settings and FR.Settings.panel and FR.Settings.panel:IsVisible() then FR:UpdateSettings() end
  end
  arm(.2)
end

-- Attack (6603) is the melee autoattack, not Shoot/Auto Shot or a registered
-- class ability. Its native range answer is independent of mana/cooldowns.
function D:MeleeHint(unit)
  local cfg=FR.db.distance
  if not cfg.meleeHint then return nil,"OPTION_OFF" end
  if not self:MeleeClassEligible() then return nil,"CLASS_SPEC_OR_FORM_EXCLUDED" end
  if not self:MeleeLocationEligible() then return nil,"OUTSIDE_DUNGEON" end
  unit=unit or "target"
  local boolean=FR.Range.ReadBoolean
  if boolean(UnitAffectingCombat,"player")~=true and boolean(InCombatLockdown)~=true then return nil,"NOT_IN_COMBAT" end
  if boolean(UnitExists,unit)~=true or boolean(UnitIsDeadOrGhost,unit)~=false
    or boolean(UnitCanAttack,"player",unit)~=true or boolean(UnitIsVisible,unit)==false then return nil,"INVALID_OR_UNREADABLE_TARGET" end
  local inside=FR.Range:IsActionInRangeFallback(6603,unit)
  -- SpellHasRange describes numeric min/max metadata. Attack can have no such
  -- metadata; ask the actual range API and preserve nil as unknown instead.
  if inside==nil then
    inside=FR.Range:IsSpellInRange(6603,FR.Range:GetSpellInfo(6603),unit)
  end
  if inside==false then return cfg.meleeHintText,"OUT_OF_RANGE" end
  return nil,inside==true and "IN_RANGE" or "RANGE_UNAVAILABLE"
end

-- Explicit diagnostic command only. No names, distances, GUIDs or telemetry.
function D:DescribeMeleeHint()
  local _,reason=self:MeleeHint("target")
  local messages={CLASS_SPEC_OR_FORM_EXCLUDED="직업·특성·변신 조건 미충족/미확인",OUTSIDE_DUNGEON="던전·공격대 밖이거나 위치 미확인",OPTION_OFF="근접 기본공격 거리 안내 옵션 OFF",NOT_IN_COMBAT="전투 아님",
    INVALID_OR_UNREADABLE_TARGET="대상 없음·생사/공격 가능 상태 미확인",OUT_OF_RANGE="기본공격 사거리 밖으로 판정",
    IN_RANGE="기본공격 사거리 안으로 판정",RANGE_UNAVAILABLE="기본공격 사거리 API 판정 불가"}
  FR:Print("근접 안내: "..(FR.db.displayMode=="distance" and "대상 거리 모드" or "다른 표시 모드").." · "..(messages[reason] or "미확인"))
end

function D:SetMeleeHintText(value)
  if type(value)~="string" or value:find("[%z\1-\31\127|]") then return end
  value=FR:LimitMouseoverText(value:gsub("^%s+",""):gsub("%s+$",""))
  FR.db.distance.meleeHintText=value~="" and value or "붙어"
  FR:RefreshDisplay(true)
end

function D:HintFontSize()
  local cfg=FR.db.distance
  -- Zero preserves the previous inherited size until explicitly customized.
  return cfg.meleeHintSize>0 and cfg.meleeHintSize or cfg.size
end

-- Settings-only state. Never serialize preview, and never let an old panel or
-- profile own the display after navigation or disable/re-enable.
function D:HintPreviewActive()
  local ticket=self.hintPreview
  if not ticket then return false end
  if ticket.db~=FR.db or ticket.profile~=K.profileGeneration or not K:GetEnabled("range")
    or FR.db.displayMode~="distance" or not ticket.owner:IsVisible() then
    self.hintPreview=nil;return false
  end
  return true
end

function D:SetHintPreview(enabled,owner)
  if enabled and owner then
    self.hintPreview={owner=owner,db=FR.db,profile=K.profileGeneration}
    self:HintPreviewActive()
  else self.hintPreview=nil end
  FR:RefreshDisplay(true);FR:SyncUpdates()
end

function D:EndHintPreview(owner)
  local ticket=self.hintPreview
  if ticket and ticket.owner==owner then self:SetHintPreview(false) end
end
