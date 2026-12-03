local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local W=P.whispers
local UI,H=K.UI,K.UI.Theme
local function label(parent,text,x,y,width,size)
  local fs=UI:CreateLabel(parent,text,x,y,size or 17);fs:SetWidth(width);fs:SetWordWrap(false);fs:SetMaxLines(1);return fs
end
local function clearTooltip() GameTooltip:Hide();GameTooltip:ClearLines() end
function W:UpdateMinimap()
  local cfg=P:DB()
  local b=self.minimapButton
  if not b and not cfg.whisperEnabled then return end
  if not b then
    b=CreateFrame("Button","KHQOLRecruitmentMinimapButton",UIParent)
    b.khqolDirectMinimap=true -- Do not let the optional drawer capture this launcher.
    self.minimapButton=b;b:SetSize(32,32);b:SetFrameStrata("MEDIUM");b:SetClampedToScreen(true);b:SetMovable(true);b:RegisterForDrag("LeftButton")
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local icon=b:CreateTexture(nil,"ARTWORK");icon:SetAllPoints();icon:SetTexture("Interface\\Icons\\INV_Misc_GroupLooking")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b:SetScript("OnClick",function(_,mouse)
      if mouse=="RightButton" then UI.SettingsNavigation:Open({module="convenienceParty",section="귓속말 신청 관리"})
      elseif W.frame and W.frame:IsShown() then W.frame:Hide() else W:Open() end
    end)
    b:SetScript("OnDragStart",function()
      if P:Read(InCombatLockdown)~=false then return end
      b.moving=true;b:StartMoving()
    end)
    b:SetScript("OnDragStop",function()
      if not b.moving then return end
      b:StopMovingOrSizing();b.moving=nil
      local cfg=P:DB().recruitmentMinimap
      cfg.position=cfg.position or {point="CENTER",relativePoint="CENTER",x=0,y=0}
      K.PositionStore:Point(b,cfg.position)
      W:UpdateMinimap();K.PositionStore:Committed()
    end)
    b:SetScript("OnEnter",function()
      GameTooltip:SetOwner(b,"ANCHOR_LEFT");GameTooltip:SetText("파티 신청 관리")
      GameTooltip:AddLine("좌클릭: 열기/닫기 · 우클릭: 설정\n드래그: 이동",1,1,1,true);GameTooltip:Show()
    end);b:SetScript("OnLeave",clearTooltip)
  end
  local canMove=P:Read(InCombatLockdown)==false
  if canMove then
    local mini=cfg.recruitmentMinimap
    if not mini.position then
      local mx,my=P:Read(Minimap.GetCenter,Minimap);local ms=P:Read(Minimap.GetEffectiveScale,Minimap)
      local us=P:Read(UIParent.GetEffectiveScale,UIParent)
      local angle=math.rad(mini.angle or 165)
      if K.IsPublicNumber(mx) and K.IsPublicNumber(my) and P:Number(ms) and P:Number(us) and us>0 then
        mini.position={point="CENTER",relativePoint="BOTTOMLEFT",x=(mx+math.cos(angle)*108)*ms/us,y=(my+math.sin(angle)*108)*ms/us}
      else mini.position={point="CENTER",relativePoint="CENTER",x=160,y=0} end
    end
    local pos=mini.position
    b:ClearAllPoints();b:SetPoint(pos.point,UIParent,pos.relativePoint,pos.x,pos.y)
  end
  b:SetShown(cfg.whisperEnabled and cfg.recruitmentMinimap.show~=false)
end
-- One measuring region, numeric geometry only; at most the filtered 100 rows.
-- Never retain evicted message objects or create frames per incoming message.
function W:MeasureRows(rows,width,size)
  local f=self.frame;local measure=f.measure
  local tops,heights=f.rowTops,f.rowHeights
  measure:SetFont(UI:Font(),size,"");measure:SetWidth(width)
  local total=0
  for i,entry in ipairs(rows) do
    local recent=entry.messages[#entry.messages]
    measure:SetHeight(0);measure:SetText(P:Literal(recent and recent.text or ""))
    local h=measure:GetStringHeight();if not K.IsPublicNumber(h) then h=size end
    local height=math.max(size+28,math.ceil(h)+12)
    tops[i]=total;heights[i]=height;total=total+height
  end
  for i=#rows+1,#tops do tops[i]=nil;heights[i]=nil end
  measure:SetText("")
  return total
end

function W:RefreshStatus(filtering)
  local f=self.frame
  local prefix=filtering and "[필터링 적용] " or ""
  local state=self.collecting and "귓속말 수집 중" or "귓속말 수집 중단"
  local count=" - "..#self.rows.."명으로 귓속말 수신"
  f.statusSummary=prefix..state..count
  f.statusPrefix:SetText(prefix);f.statusPrefix:SetWidth(140)
  f.status:ClearAllPoints();f.status:SetPoint("TOPLEFT",f.statusRow,"TOPLEFT",filtering and 158 or 0,0)
  f.status:SetWidth(150);f.status:SetText(state)
  f.statusCount:ClearAllPoints();f.statusCount:SetPoint("LEFT",f.status,"RIGHT",18,0)
  f.statusCount:SetWidth(math.max(200,f.statusRow:GetWidth()-(filtering and 326 or 168)));f.statusCount:SetText(count)
  K.HUDText:SyncStyledText(f.status)
end

function W:Refresh()
  local f=self.frame;if not f or not f:IsShown() then return end
  self:LayoutWindow()
  local cfg=P:DB();local size=17
  local rows,total,filtering=self:FilteredRows();self.viewRows=rows
  self:RefreshStatus(filtering)
  self:RefreshBroadcast()
  f.clear.disabledReason=self.collecting and "신청 수집을 중지한 뒤 초기화하세요." or nil;f.clear:Refresh()
  f.tab:SetText(self.showRejected and "신청 목록" or "거절 목록")
  if f.side and f.side:IsShown() then UI:Refresh(f.side) end
  local permission,why=P:InvitePermission()
  local names,guids=P:Roster()
  local rowHeight=size+28;f.rowHeight=rowHeight
  local width=f.scroll:GetWidth()
  local timeWidth,nameWidth,actions=98,160,156
  local bodyWidth=math.max(80,width-timeWidth-nameWidth-actions-26)
  local widths={timeWidth,nameWidth,bodyWidth,actions}
  f.columnWidths=widths
  local totalHeight=self:MeasureRows(rows,bodyWidth,size)
  local maximum=math.max(0,totalHeight-f.scroll:GetHeight())
  local value=math.min(maximum,f.scroll:GetVerticalScroll())
  if f.scroll:GetVerticalScroll()~=value then f.scroll:SetVerticalScroll(value) end
  f.child:SetHeight(math.max(1,totalHeight));f.child:SetWidth(width)
  local first=1
  while first<#rows and f.rowTops[first]+f.rowHeights[first]<=value do first=first+1 end
  f.firstVisible=first
  local x=7
  for i,fs in ipairs(f.headers) do
    fs:ClearAllPoints();fs:SetPoint("TOPLEFT",f.header,"TOPLEFT",x,-7);fs:SetWidth(widths[i]);fs:SetFont(UI:Font(),size,"");x=x+widths[i]+6
  end
  for i,row in ipairs(f.pool) do
    row.entry=nil;row:Hide()
    for _,fs in ipairs(row.labels) do fs:SetText("") end
    local index=first+i-1;local e=rows[index]
    if e and f.rowTops[index]<value+f.scroll:GetHeight() then
      local height=f.rowHeights[index]
      row.entry=e;row:SetHeight(height);row:SetWidth(width)
      row:ClearAllPoints();row:SetPoint("TOPLEFT",f.child,"TOPLEFT",0,-f.rowTops[index])
      row.background:SetColorTexture(1,1,1,index%2==0 and .055 or .015)
      local recent=e.messages[#e.messages]
      local values={e.time or "",P:Literal(e.sender),P:Literal(recent and recent.text or "")}
      local left=7
      for n,fs in ipairs(row.labels) do
        fs:ClearAllPoints();fs:SetPoint("TOPLEFT",row,"TOPLEFT",left,-6);fs:SetWidth(widths[n]);fs:SetFont(UI:Font(),size,"");fs:SetText(values[n]);fs:SetTextColor(1,1,1);left=left+widths[n]+6
      end
      row.text:SetHeight(math.max(size,height-12))
      local color=e.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[e.class]
      if P:Table(color) and P:Number(color.r) and P:Number(color.g) and P:Number(color.b) then row.labels[2]:SetTextColor(color.r,color.g,color.b) end
      row.name:ClearAllPoints();row.name:SetPoint("TOPLEFT",row,"TOPLEFT",timeWidth+13,0);row.name:SetSize(nameWidth,height)
      local actionX=7+timeWidth+6+nameWidth+6+bodyWidth+6
      row.invite:ClearAllPoints();row.invite:SetPoint("TOPLEFT",row,"TOPLEFT",actionX+6,-2)
      row.state:ClearAllPoints();row.state:SetPoint("TOPLEFT",row,"TOPLEFT",actionX+6,-29);row.state:SetWidth(widths[4]-12);row.state:SetJustifyH("LEFT")
      row.invite:SetText(e.state=="참여" and "참여" or "초대")
      row.invite.disabledReason=W:ActionReason(e,"invite",permission,why,names,guids)
      row.invite:Refresh()
      row.reject:SetText(e.rejected and "복원" or "거절");row.reject.disabledReason=W:ActionReason(e,"reject",permission,why,names,guids);row.reject:Refresh()
      row.state:SetText(P:Literal(e.state~="초대" and e.state or row.invite.disabledReason or row.reject.disabledReason or ""))
      row:Show()
    end
  end
end
function W:Open()
  if not P:DB().whisperEnabled then K.modules.generalConvenience:Message("귓속말 신청 관리를 먼저 켜세요.");return end
  self:Configure()
  local cfg=P:DB();self:CompactWindowGeometry(cfg)
  if not self.frame then
    local f=P:Window("KHQOLWhisperRequestsFrame","파티 신청 관리",function() return P:DB().whisperWindow end,function() W:Close() end,true)
    self.frame=f
    local body=CreateFrame("Frame",nil,f);f.body=body;body:SetPoint("TOPLEFT",f,"TOPLEFT",0,0);body:SetSize(self:CompactDesignWidth(1),468)
    if f.SetResizeBounds then f:SetResizeBounds(500,300,1250,850) end
    self:CreateBroadcastBar(body)
    local clear=P:Button(body,"초기화",110,function() W:Clear() end,function() return not W.collecting end);f.clear=clear
    clear:ClearAllPoints();clear:SetPoint("TOPLEFT",14,-130)
    f.tab=P:Button(body,"거절 목록",110,function() W.showRejected=not W.showRejected;f.scroll:SetVerticalScroll(0);clearTooltip();W:Refresh() end);f.tab:ClearAllPoints();f.tab:SetPoint("LEFT",clear,"RIGHT",8,0)
    local settings=P:Button(body,"필터 설정",100,function() W:ToggleInlineSettings() end);f.settings=settings
    settings:SetPoint("TOPRIGHT",-14,-130)
    local statusRow=CreateFrame("Frame",nil,body);f.statusRow=statusRow
    statusRow:SetPoint("TOPLEFT",14,-165);statusRow:SetSize(650,20);statusRow:EnableMouse(true)
    f.statusPrefix=label(statusRow,"",0,0,1,14)
    f.status=label(statusRow,"",0,0,200,14);f.status:ClearAllPoints();f.status:SetPoint("LEFT",f.statusPrefix,"RIGHT",0,0)
    f.statusCount=label(statusRow,"",0,0,400,14);f.statusCount:ClearAllPoints();f.statusCount:SetPoint("LEFT",f.status,"RIGHT",0,0)
    K.HUDText:ApplyTextStyle(f.status,14,{bold=true,effect="NONE",color={1,1,1,1}})
    statusRow:SetScript("OnEnter",function(r)
      GameTooltip:SetOwner(r,"ANCHOR_BOTTOM");GameTooltip:SetText(P:Text(f.statusSummary) and f.statusSummary or "귓속말 수집 중단")
      local reason=W.status
      if P:Text(reason) and reason~="수집 중 · 일반 귓속말 전체" and reason~="수집 중지" and reason~="목록 비움 · 수집 중지" then
        GameTooltip:AddLine(P:Literal(reason),1,1,1,true)
      end
      GameTooltip:Show()
    end);statusRow:SetScript("OnLeave",clearTooltip)
    f.header=CreateFrame("Frame",nil,body,"BackdropTemplate");UI:Surface(f.header)
    f.header:SetPoint("TOPLEFT",14,-191);f.header:SetPoint("TOPRIGHT",-34,-191);f.header:SetHeight(34)
    f.headers={}
    for i,title in ipairs({"받은시간","닉네임","귓말 내용","상태"}) do
      f.headers[i]=label(f.header,title,0,-7,100);f.headers[i]:SetTextColor(unpack(H.FocusAccent))
    end
    local scroll=CreateFrame("ScrollFrame",nil,body,"UIPanelScrollFrameTemplate");f.scroll=scroll
    scroll:SetPoint("TOPLEFT",f.header,"BOTTOMLEFT",0,-3);scroll:SetPoint("BOTTOMRIGHT",-34,55)
    local child=CreateFrame("Frame",nil,scroll);f.child=child;child:SetSize(800,1);scroll:SetScrollChild(child)
    f.rowTops={};f.rowHeights={}
    f.measure=child:CreateFontString(nil,"BACKGROUND");f.measure:SetWordWrap(true);f.measure:SetMaxLines(0);f.measure:SetNonSpaceWrap(true);f.measure:Hide()
    f.pool={}
    for i=1,32 do
      local row=CreateFrame("Frame",nil,child);row:EnableMouse(true)
      row.background=row:CreateTexture(nil,"BACKGROUND");row.background:SetAllPoints()
      row.labels={};for n=1,3 do row.labels[n]=label(row,"",0,0,100) end
      row.text=row.labels[3];row.text:SetWordWrap(true);row.text:SetMaxLines(0);row.text:SetNonSpaceWrap(true);row.text:SetJustifyV("TOP")
      row.name=CreateFrame("Button",nil,row);row.name:SetScript("OnClick",function(button) W:OpenWhisper(button:GetParent().entry) end)
      row.invite=P:Button(row,"초대",68,function(button) W:Invite(button:GetParent().entry) end,function() return row.entry~=nil and row.invite.disabledReason==nil end);row.invite:ClearAllPoints();row.invite:SetPoint("TOPRIGHT",-100,-2)
      row.reject=P:Button(row,"거절",68,function(button) W:Reject(button:GetParent().entry) end,function() return row.entry~=nil and row.reject.disabledReason==nil end);row.reject:ClearAllPoints();row.reject:SetPoint("LEFT",row.invite,"RIGHT",6,0)
      row.state=label(row,"",0,0,198,11);row.state:ClearAllPoints();row.state:SetPoint("BOTTOMRIGHT",-3,0);row.state:SetJustifyH("RIGHT")
      row:SetScript("OnEnter",function(r)
        local e=r.entry;if not e then return end
        GameTooltip:SetOwner(r,"ANCHOR_TOP");GameTooltip:SetText(P:Literal(e.sender))
        for _,msg in ipairs(e.messages) do GameTooltip:AddLine(P:Literal(msg.time.." | "..msg.text),1,1,1,true) end
        GameTooltip:AddLine(P:Literal(e.state),.7,.8,.8,true);GameTooltip:Show()
      end);row:SetScript("OnLeave",clearTooltip)
      for _,button in ipairs({row.name,row.invite,row.reject}) do
        button:SetScript("OnEnter",function(b) local r=b:GetParent();r:GetScript("OnEnter")(r) end);button:SetScript("OnLeave",clearTooltip)
      end
      f.pool[i]=row;row:Hide()
    end
    local hint=label(body,"최근 5개 메세지 보관. 마우스 오버 시 표시\n닉네임 클릭 시, 귓속말 입력 가능",14,-1,800,12)
    hint:SetMaxLines(2);hint:SetHeight(30)
    f.hint=hint
    hint:ClearAllPoints();hint:SetPoint("BOTTOMLEFT",14,10)
    scroll:SetScript("OnVerticalScroll",function(s,v) s:SetVerticalScroll(v);clearTooltip();W:QueueRefresh() end)
    f:SetScript("OnSizeChanged",function() W:QueueRefresh() end)
  end
  local cfg=P:DB()
  P:Place(self.frame,cfg.whisperWindow);self.frame:SetSize(math.max(500,cfg.whisperWindow.width),math.max(300,cfg.whisperWindow.height));self.frame:Show()
  self.events:RegisterEvent("GROUP_ROSTER_UPDATE");self:LayoutWindow();self:UpdateRoster();self:Refresh()
end

