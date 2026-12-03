local Dev=_G.KHQOL_DevTools
local P={};Dev.Performance=P
local function public(v)
  if type(issecretvalue)~="function" then return true end
  local ok,hidden=pcall(issecretvalue,v);return ok and hidden==false
end
local function number(v) return public(v) and type(v)=="number" and v==v and v>-math.huge and v<math.huge end
local function call(fn,...)
  if type(fn)~="function" then return end
  local ok,a,b=pcall(fn,...)
  if ok and public(a) and public(b) then return a,b end
end
local function text(v) return public(v) and type(v)=="string" and #v<=160 end
local function now() local n=call(GetTime);return number(n) and n or nil end
local function emit(s) if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffKHQOL 성능 진단:|r "..s) end end
local events={"BAG_UPDATE_DELAYED","BAG_UPDATE_COOLDOWN","ITEM_LOCK_CHANGED","ITEM_DATA_LOAD_RESULT",
  "GET_ITEM_INFO_RECEIVED","SKILL_LINES_CHANGED","TRADE_SKILL_LIST_UPDATE","UNIT_SPELLCAST_SUCCEEDED",
  "SPELLS_CHANGED","SPELL_DATA_LOAD_RESULT","PLAYER_EQUIPMENT_CHANGED","PLAYER_TALENT_UPDATE"}
local counters={"CountTimeOver50Ms","CountTimeOver100Ms","CountTimeOver500Ms"}
local function metric(name,key)
  local e=Enum and Enum.AddOnProfilerMetric;local id=e and e[key]
  if not number(id) then return end
  local value=call(C_AddOnProfiler and C_AddOnProfiler.GetAddOnMetric,name,id)
  return number(value) and value>=0 and value or nil
end
-- Only fixed phase IDs and public elapsed milliseconds, in this session.
-- Inclusive nested durations must never be summed into total addon CPU.
local rangePhases={BookCandidates=true,ProfessionInfo=true,BuildItems=true,BuildSpells=true,Bounds=true}
function P:BeginRangeWork(label)
  if not self.active or not self.session or not rangePhases[label] then return end
  local s=self.session;s.rangeWork=s.rangeWork or {}
  local row=s.rangeWork[label] or {count=0,timed=0,total=0,max=0};s.rangeWork[label]=row
  row.count=row.count+1
  return {session=s,at=call(debugprofilestop)}
end
function P:EndRangeWork(label,ticket)
  if not self.active or not ticket or ticket.session~=self.session or not rangePhases[label] then return end
  local row=self.session.rangeWork and self.session.rangeWork[label]
  local ending=call(debugprofilestop)
  if row and number(ticket.at) and number(ending) and ending>=ticket.at then
    local elapsed=ending-ticket.at
    row.timed=row.timed+1;row.total=row.total+elapsed;row.max=math.max(row.max,elapsed)
  end
end
function P:ReadAddOns()
  local api=C_AddOns or {};local result={}
  local count=call(api.GetNumAddOns or GetNumAddOns)
  if not number(count) or count<0 then return result end
  for i=1,math.min(512,math.floor(count)) do
    local name=call(api.GetAddOnInfo or GetAddOnInfo,i)
    if text(name) and call(api.IsAddOnLoaded or IsAddOnLoaded,name)==true then result[#result+1]=name end
  end
  return result
end
function P:Snapshot(names)
  local out={}
  for _,name in ipairs(names) do
    local row={peak=metric(name,"PeakTime")}
    for _,key in ipairs(counters) do row[key]=metric(name,key) end
    out[name]=row
  end
  return out
end
function P:Top(key)
  local e=Enum and Enum.AddOnProfilerMetric;local id=e and e[key]
  if not number(id) then return {} end
  local rows=call(C_AddOnProfiler and C_AddOnProfiler.GetTopKAddOnsForMetric,id,5)
  if type(rows)~="table" then return {} end
  local out={}
  for i=1,5 do
    local row=call(function() return rows[i] end)
    if row then
      local name,value=call(function() return row.addOnName,row.metricValue end)
      if text(name) and number(value) and value>=0 then out[#out+1]={name=name,value=value} end
    end
  end
  return out
end
function P:EnsureFrame()
  if self.frame then return end
  self.frame=CreateFrame("Frame")
  self.frame:SetScript("OnEvent",function(_,event,unit)
    if not P.active then return end
    if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then P:Stop("세계 이동/로그아웃");return end
    if event=="UNIT_SPELLCAST_SUCCEEDED" and (not public(unit) or unit~="player") then return end
    local t=now();if not t then return end
    local s=P.session;s.events[event]=(s.events[event] or 0)+1
    s.recent[#s.recent+1]={event=event,at=t-s.start}
    if #s.recent>16 then table.remove(s.recent,1) end
  end)
end
function P:Start(seconds)
  if self.active then return false,"이미 측정 중입니다." end
  local t=now();if not t then return false,"공개 시간 API를 읽을 수 없습니다." end
  self:EnsureFrame()
  seconds=number(seconds) and math.max(10,math.min(300,math.floor(seconds))) or 120
  local names=self:ReadAddOns()
  local e=Enum and Enum.AddOnProfilerMetric
  local native=call(C_AddOnProfiler and C_AddOnProfiler.IsEnabled)==true
    and type(C_AddOnProfiler.GetAddOnMetric)=="function" and e~=nil
    and number(e.CountTimeOver50Ms) and number(e.CountTimeOver100Ms) and number(e.CountTimeOver500Ms)
  local s={native=native,names=names,before=native and self:Snapshot(names) or {},events={},recent={},hitches={},total=0,max=0,
    threshold=.1,limit=seconds,start=now() or t,sampleElapsed=0,unsupportedEvents={},sampleMS=0}
  self.session=s;self.active=true
  for _,event in ipairs(events) do
    local ok=pcall(self.frame.RegisterEvent,self.frame,event)
    if not ok then s.unsupportedEvents[#s.unsupportedEvents+1]=event end
  end
  self.frame:RegisterEvent("PLAYER_LEAVING_WORLD");self.frame:RegisterEvent("PLAYER_LOGOUT")
  self.frame:SetScript("OnUpdate",function(_,elapsed) P:Tick(elapsed) end)
  self:Refresh()
  return true,native and "120초 기본 측정 시작. 창을 닫아도 측정하며 제한 시간에 자동 중지합니다."
    or "네이티브 애드온 성능 API 미지원/OFF: 프레임 지연·이벤트만 기록합니다."
end
function P:Tick(elapsed)
  if not self.active or not number(elapsed) or elapsed<0 then return end
  local s=self.session;local t=now();if not t then self:Stop("시간 API 읽기 실패");return end
  if elapsed>=s.threshold then
    s.total=s.total+1;s.max=math.max(s.max,elapsed*1000)
    if #s.hitches<40 then
      local recent={}
      for _,e in ipairs(s.recent) do if t-s.start-e.at<=2 then recent[e.event]=(recent[e.event] or 0)+1 end end
      local h={at=t-s.start,ms=elapsed*1000,events=recent};s.hitches[#s.hitches+1]=h
      -- Do not run expensive queries once per stalled frame. One bounded query
      -- per second at most; its data is adjacent evidence, never attribution.
      if s.native and (not s.lastSample or t-s.lastSample>=1) then
        local a=call(debugprofilestop)
        h.last=self:Top("LastTime");h.recent=self:Top("RecentAverageTime");s.lastSample=t
        local b=call(debugprofilestop)
        if number(a) and number(b) and b>=a then s.sampleMS=s.sampleMS+b-a end
      end
    end
  end
  if t-s.start>=s.limit then self:Stop("시간 제한") end
end
function P:Stop(reason)
  if not self.active then return false end
  self.active=false
  self.frame:SetScript("OnUpdate",nil);self.frame:UnregisterAllEvents()
  local s=self.session;local t=now();s.duration=t and math.max(0,t-s.start) or nil;s.reason=reason or "수동 중지"
  if s.native then s.after=self:Snapshot(s.names) end
  s.loadedAfter=self:ReadAddOns()
  self:Refresh();return true
end
function P:Clear()
  if self.active then self:Stop("초기화") end
  self.session=nil;self:Refresh()
end
local function fmt(n) return number(n) and string.format("%.2f",n) or "UNKNOWN" end
local function delta(before,after)
  if number(before) and number(after) and after>=before then return after-before end
end
local function pairsText(values)
  local out={};for key,v in pairs(values or {}) do out[#out+1]=key.."="..v end;table.sort(out);return table.concat(out,", ")
end
function P:Report()
  local s=self.session
  if not s then return "성능 진단 기록 없음. /khqoldev perf start 로 측정하세요." end
  -- Read the client header without relying on KHQOL or storing a character name.
  local client=call(function()
    local v,b,_,i=GetBuildInfo()
    if text(v) and (text(b) or number(b)) and number(i) then return v.." / "..b.." / "..i end
  end)
  local lines={"[KHQOL DevTools 성능 진단 v0.4.2]", "Client: "..(text(client) and client or "UNKNOWN"),
    "상태: "..(self.active and "측정 중 (최종 비교 전)" or s.reason or "중지"),
    "측정 구간: "..fmt(s.duration or ((now() or s.start)-s.start)).."초 / 임계 100ms",
    "네이티브 성능 API: "..(s.native and "지원 확인" or "미지원/OFF · 애드온별 원인 판정 불가"),
    "프레임 간격 지연: "..s.total.."회 / 최대 "..fmt(s.max).."ms / 상세 최대40건",
    "순위 조회 자체 실행 시간 합계: "..fmt(s.sampleMS).."ms (계측 가능한 경우)",
    "이벤트 합계: "..pairsText(s.events),
    "주의: 프레임 간격에는 GPU/OS/로딩/비애드온 작업도 포함됩니다. 동시 이벤트·인접 순위는 원인 확정이 아닙니다.",
    "PeakTime은 앱 시작 이후 누적 최대입니다. 두 최대값의 차이를 이번 측정 최대라고 해석하지 않습니다.",
    "Count 증가값은 측정 구간의 애드온 틱 수이며 시간(ms)이 아닙니다. 한 틱의 여러 애드온은 함께 증가할 수 있습니다.",""}
  if s.rangeWork then
    lines[#lines+1]="Range 구간 계측 (중첩 포함, 합산 금지 / 구간 사이 대기 포함 가능):"
    for _,label in ipairs({"ProfessionInfo","BookCandidates","BuildSpells","BuildItems","Bounds"}) do
      local row=s.rangeWork[label]
      if row then lines[#lines+1]=string.format("  %s / 호출=%d / 계측=%d / 합계=%sms / 최대=%sms",
        label,row.count,row.timed,row.timed>0 and fmt(row.total) or "UNKNOWN",row.timed>0 and fmt(row.max) or "UNKNOWN") end
    end
    lines[#lines+1]="이 계측은 native 애드온 CPU 집계와 다릅니다. 호출 수와 구간 경과 시간이며 원인 확정이 아닙니다."
  end
  if s.native and s.after then
    local ranking={}
    for _,name in ipairs(s.names) do
      local a,b=s.before[name],s.after[name];local row={name=name,a=a,b=b}
      row.over50=delta(a.CountTimeOver50Ms,b.CountTimeOver50Ms)
      row.over100=delta(a.CountTimeOver100Ms,b.CountTimeOver100Ms)
      row.over500=delta(a.CountTimeOver500Ms,b.CountTimeOver500Ms)
      if (row.over50 or 0)>0 or (row.over100 or 0)>0 or (row.over500 or 0)>0 then ranking[#ranking+1]=row end
    end
    table.sort(ranking,function(a,b)
      if (a.over500 or 0)~=(b.over500 or 0) then return (a.over500 or 0)>(b.over500 or 0) end
      if (a.over100 or 0)~=(b.over100 or 0) then return (a.over100 or 0)>(b.over100 or 0) end
      if (a.over50 or 0)~=(b.over50 or 0) then return (a.over50 or 0)>(b.over50 or 0) end
      return a.name<b.name
    end)
    lines[#lines+1]="애드온별 임계 초과 증가 (최대30개):"
    for i=1,math.min(30,#ranking) do
      local r=ranking[i];lines[#lines+1]=r.name.." / >50ms="..fmt(r.over50).."회 / >100ms="..fmt(r.over100).."회 / >500ms="..fmt(r.over500)
        .."회 / 앱 누적 peak "..fmt(r.a.peak).."→"..fmt(r.b.peak).."ms"
    end
    if #ranking==0 then lines[#lines+1]="관측 가능한 카운터 증가 자료 없음 (API 실패·미확인도 포함). 애드온 원인으로 확정하지 않습니다." end
    local old={};for _,n in ipairs(s.names) do old[n]=true end
    for _,n in ipairs(s.loadedAfter or {}) do if not old[n] then lines[#lines+1]="측정 도중 로드됨 (기준값 없음): "..n end end
  end
  for i,h in ipairs(s.hitches) do
    lines[#lines+1]=string.format("지연#%d +%.2fs / %.2fms / 최근2초 이벤트 (최근16건 중): %s",i,h.at,h.ms,pairsText(h.events))
    for _,group in ipairs({{"인접 LastTime",h.last},{"인접 RecentAverageTime",h.recent}}) do
      for _,row in ipairs(group[2] or {}) do lines[#lines+1]="  "..group[1].." / "..row.name.." / "..fmt(row.value).."ms" end
    end
  end
  if #s.unsupportedEvents>0 then lines[#lines+1]="등록 미지원 이벤트: "..table.concat(s.unsupportedEvents,", ") end
  lines[#lines+1]="수집은 이번 세션 메모리만 사용합니다. /reload·로그아웃 전 Copy로 복사하세요. 채팅/아이템/대상 이름·이벤트 인자는 저장하지 않습니다."
  return table.concat(lines,"\n")
end
function P:Refresh()
  if not self.panel or not self.panel:IsShown() then return end
  self.output:SetText(self:Report())
  local session=self.session
  self.startButton:SetEnabled(not self.active);self.stopButton:SetEnabled(self.active==true)
end
function Dev:BuildPerformancePanel(main,button,scrollText,showCopy,style)
  if main.performancePanel then return end
  local panel=CreateFrame("Frame",nil,main,"BackdropTemplate")
  panel:SetPoint("TOPLEFT",10,-62);panel:SetPoint("BOTTOMRIGHT",-10,10);style(panel,.96)
  main.performancePanel=panel;P.panel=panel
  P.startButton=button(panel,"Start 120s",110,22,function() local ok,message=P:Start();emit(message) end)
  P.startButton:SetPoint("TOPLEFT",4,-2)
  P.stopButton=button(panel,"Stop",70,22,function() P:Stop() end);P.stopButton:SetPoint("LEFT",P.startButton,"RIGHT",5,0)
  local copy=button(panel,"Stop & Copy",120,22,function() P:Stop();showCopy(P:Report()) end);copy:SetPoint("LEFT",P.stopButton,"RIGHT",5,0)
  local clear=button(panel,"Clear",70,22,function() P:Clear() end);clear:SetPoint("LEFT",copy,"RIGHT",5,0)
  local refresh=button(panel,"Refresh",80,22,function() P:Refresh() end);refresh:SetPoint("LEFT",clear,"RIGHT",5,0)
  P.output=scrollText(panel,2,-30,610,350)
  panel:SetScript("OnShow",function() P:Refresh() end)
  P:Refresh()
end
function P:Command(msg,showCopy)
  local action=msg:match("^perf%s+(%S+)")
  if action=="start" then local ok,message=self:Start();emit(message)
  elseif action=="stop" then self:Stop();emit("측정 중지. /khqoldev perf report 로 복사하세요.")
  elseif action=="clear" then self:Clear()
  elseif action=="report" then self:Stop();showCopy(self:Report())
  else return false end
  return true
end
