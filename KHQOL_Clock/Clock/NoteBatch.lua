local K=assert(_G.KHQOL)
local FC,N=K.modules.clock,K.Navigation
FC.DEFAULTS.todo.coordinateWindow={point="CENTER",relativePoint="CENTER",x=0,y=0,width=580,height=420}
local function decimal(v) return (string.format("%.5f",v*100):gsub("0+$",""):gsub("%.$","")) end
local function key(m,x,y,label) return m..":"..decimal(x)..":"..decimal(y)..":"..label end
local function visit(todo,fn)
  for _,p in ipairs(todo.pages or {}) do
    for _,t in ipairs(p.individualTasks or p.tasks or {}) do if type(t)=="table" then fn(t) end end
    for _,g in ipairs(p.groups or {}) do for _,t in ipairs(g.tasks or {}) do if type(t)=="table" then fn(t) end end end
  end
end
function FC:PrepareNoteCoordinates(points)
  local index,adds,reused={},{},0
  visit(self.db.todo,function(t)
    local p=t.waypoint
    if N.IsTable(p) and N.ValidPoint(p.mapID,p.x,p.y) and N.IsText(p.label) then index[key(p.mapID,p.x,p.y,p.label)]=t end
  end)
  for i,p in ipairs(points) do
    if not N.IsTable(p) or not N.ValidPoint(p.mapID,p.x,p.y) or not self:GetTodoMapInfo(p.mapID) then return nil,i..": 지역 또는 좌표 확인 불가" end
    if not N.IsText(p.label) or #p.label>512 or p.label:find("[\r\n]") then return nil,i..": 메모는 줄바꿈 없이 512바이트 이내" end
    local label=p.label:match("^%s*(.-)%s*$");if label=="" then label="노트 위치" end
    local id=key(p.mapID,p.x,p.y,label)
    if index[id] then reused=reused+1
    else
      local item={text="/way #"..p.mapID.." "..decimal(p.x).." "..decimal(p.y).." "..label,done=false,
        waypoint={mapID=p.mapID,x=p.x,y=p.y,label=label,mapSelector="#"..p.mapID}}
      index[id]=item;adds[#adds+1]=item
    end
  end
  return {adds=adds,reused=reused,index=index}
end
function FC:StoreNoteCoordinates(plan,raw,generation)
  if not self:IsTodoCoordinateEnabled() then return nil,"포에버노트 활성화가 필요합니다." end
  if generation~=K.profileGeneration then return nil,"프로필이 변경되었습니다. 입력을 확인하고 창을 다시 여세요." end
  local todo=self.db.todo
  local saved,saveError=pcall(self.SaveTodoPage,self)
  if not saved then return nil,"현재 노트 저장 실패: 입력은 유지됩니다." end
  local pages=todo.pages;local page
  for _,p in ipairs(pages) do if p.coordinatePage==true and p.mode=="checklist" then page=p;break end end
  local pageCount=#pages;local list=page and (page.individualTasks or page.tasks)
  local oldList=page and page.individualTasks
  local oldCount=list and #list or 0
  local ok=pcall(function()
    if #plan.adds>0 then
      if not page then page={title="좌표",mode="checklist",coordinatePage=true,individualTasks={},groups={},text=""};pages[#pages+1]=page end
      page.individualTasks=list or {};list=page.individualTasks
      for _,item in ipairs(plan.adds) do list[#list+1]=item end
    end
    if raw then pages[#pages+1]={title=date("%m/%d %H:%M").." 좌표 기록",mode="text",text=raw,coordinateRecord=true} end
  end)
  if not ok then
    if list then for i=#list,oldCount+1,-1 do list[i]=nil end end
    if page then page.individualTasks=oldList end
    for i=#pages,pageCount+1,-1 do pages[i]=nil end
    return nil,"저장 실패: 이번 추가분을 복구했습니다."
  end
  -- Rendering is deliberately outside the data transaction.
  local rendered=pcall(self.CommitTodoCoordinateChange,self)
  return true,rendered and nil or "저장 완료 · 지도/목록 갱신 확인 필요"
end
function FC:AddTodoCoordinate(mapID,x,y,label)
  if not self:IsTodoCoordinateEnabled() then return nil,"포에버노트 활성화가 필요합니다." end
  local plan,why=self:PrepareNoteCoordinates({{mapID=mapID,x=x,y=y,label=label}})
  if not plan then return nil,why end
  if #plan.adds==0 then
    local normalized=label:match("^%s*(.-)%s*$");if normalized=="" then normalized="노트 위치" end
    return plan.index[key(mapID,x,y,normalized)],"duplicate"
  end
  local ok,msg=self:StoreNoteCoordinates(plan,nil,K.profileGeneration)
  return ok and plan.adds[1] or nil,msg
end
function FC:SubmitNoteBatch(raw,generation)
  if self.noteBatchBusy then return nil,"처리 중입니다." end
  if not self:IsTodoCoordinateEnabled() then return nil,"포에버노트 활성화가 필요합니다." end
  if generation~=K.profileGeneration then return nil,"프로필 변경: 초안을 확인하고 창을 다시 여세요." end
  if not N.IsText(raw) or #raw>65536 then return nil,"전체 입력은 64KiB 이내여야 합니다." end
  if self.noteBatchLast and self.noteBatchLast.raw==raw and self.noteBatchLast.pages==self.db.todo.pages and self.noteBatchLast.generation==generation then return nil,"이미 등록한 제출입니다." end
  local base=N.Call(C_Map and C_Map.GetBestMapForUnit,"player")
  local points,errors,lineNo={},{},0
  for line in (raw:gsub("\r\n","\n"):gsub("\r","\n").."\n"):gmatch("(.-)\n") do
    lineNo=lineNo+1
    if line:find("%S") then
      local text=line:match("^%s*(.-)%s*$")
      if text:match("^[%d%.]") then text="/way "..text end
      local x,y,label,map=self:ParseTodoWaypoint(text)
      map=map or base
      if #line>2048 or not N.ValidPoint(map,x,y) or not self:GetTodoMapInfo(map) or not N.IsText(label) or #label>512 then
        local reason=#line>2048 and "행 길이 2048바이트 초과" or N.IsText(label) and #label>512 and "메모 512바이트 초과" or x~=nil and not self:GetTodoMapInfo(map) and "지역 확인 불가 · #mapID 확인" or "좌표/지역 형식 확인 · /nt way #mapID X Y 메모"
        errors[#errors+1]=lineNo.."행: "..reason
      else points[#points+1]={mapID=map,x=x,y=y,label=label} end
    end
  end
  if #points+#errors>200 then return nil,"좌표 행은 최대 200개입니다. 입력을 줄여 주세요." end
  if #errors>0 then return nil,table.concat(errors,"\n") end
  if #points==0 then return nil,"좌표를 한 줄 이상 입력하세요." end
  local plan,why=self:PrepareNoteCoordinates(points);if not plan then return nil,why end
  self.noteBatchBusy=true
  local ok,msg=self:StoreNoteCoordinates(plan,raw,generation)
  self.noteBatchBusy=nil
  if not ok then return nil,msg end
  self.noteBatchLast={raw=raw,pages=self.db.todo.pages,generation=generation}
  self.noteBatchDraft=nil
  return true,("신규 %d개 · 재사용 %d개 · 원문 기록 1개"):format(#plan.adds,plan.reused)..(msg and " · "..msg or ""),#plan.adds
end
function FC:SaveNoteBatchRaw(raw,generation)
  if not N.IsText(raw) or #raw>65536 or not raw:find("%S") then return nil,"원문은 빈칸이 아닌 64KiB 이내 입력이어야 합니다." end
  if self.noteBatchLast and self.noteBatchLast.raw==raw and self.noteBatchLast.pages==self.db.todo.pages and self.noteBatchLast.generation==generation then return nil,"이미 저장한 제출입니다." end
  local ok,msg=self:StoreNoteCoordinates({adds={}},raw,generation)
  if ok then self.noteBatchLast={raw=raw,pages=self.db.todo.pages,generation=generation};return true,"원문 기록 1개 저장 · 핀 등록 없음"..(msg and " · "..msg or "") end
  return nil,msg
end
function FC:CloseNoteBatch()
  local f=self.noteBatchFrame
  if f then
    self.noteBatchDraft=f.edit:GetText();self.noteBatchDraftGeneration=f.generation;self.noteBatchLast=nil
    f:StopMovingOrSizing();f:Hide()
  end
end
function FC:OpenNoteBatch()
  if not self:IsTodoCoordinateEnabled() then self:NoteCoordinateMessage("포에버노트 활성화가 필요합니다.");return end
  local f=self.noteBatchFrame
  if not f then
    f=CreateFrame("Frame","KHQOLNoteBatchFrame",UIParent,"BackdropTemplate");self.noteBatchFrame=f
    f:SetFrameStrata("DIALOG");f:SetToplevel(true);f:SetMovable(true);f:SetClampedToScreen(true);f:EnableMouse(true)
    K.UI:Surface(f);K.WindowLayers:RegisterWindow(f)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() f:StartMoving() end)
    f:SetScript("OnDragStop",function()
      f:StopMovingOrSizing();K.PositionStore:Point(f,FC.db.todo.coordinateWindow,true);K.PositionStore:Committed()
    end)
    local title=f:CreateFontString(nil,"OVERLAY","GameFontNormal");title:SetPoint("TOPLEFT",14,-12);title:SetText("좌표 일괄 등록")
    local border=CreateFrame("Frame",nil,f,"BackdropTemplate");K.UI:Surface(border)
    border:SetPoint("TOPLEFT",12,-42);border:SetPoint("BOTTOMRIGHT",-12,105)
    local scroll=CreateFrame("ScrollFrame",nil,border,"UIPanelScrollFrameTemplate");f.scroll=scroll
    scroll:SetPoint("TOPLEFT",border,"TOPLEFT",6,-6);scroll:SetPoint("BOTTOMRIGHT",border,"BOTTOMRIGHT",-26,6)
    local edit=CreateFrame("EditBox",nil,scroll);f.edit=edit
    edit:SetMultiLine(true);edit:SetAutoFocus(false);edit:EnableMouse(true);edit:SetTextColor(1,1,1,1);edit:SetMaxLetters(0);edit:SetFont(FC.FONT_PATH,14,"");edit:SetJustifyH("LEFT");edit:SetJustifyV("TOP");edit:SetWidth(510);edit:SetHeight(220)
    local measure=scroll:CreateFontString(nil,"BACKGROUND");measure:SetFont(FC.FONT_PATH,14,"");measure:SetWordWrap(true);measure:Hide();f.measure=measure
    local function layoutEditor()
      local width=math.max(40,scroll:GetWidth());edit:SetWidth(width);measure:SetWidth(math.max(32,width-8));measure:SetHeight(0)
      measure:SetText((edit:GetText():gsub("|","||")))
      edit:SetHeight(math.max(scroll:GetHeight(),measure:GetStringHeight()+8));scroll:UpdateScrollChildRect()
    end
    f.LayoutEditor=layoutEditor;scroll:SetScript("OnSizeChanged",layoutEditor)
    edit:SetPoint("TOPLEFT",scroll,"TOPLEFT",0,0);edit:SetTextInsets(4,4,3,3)
    edit:SetScript("OnTextChanged",function()
      FC.noteBatchDraft=edit:GetText()
      layoutEditor()
    end)
    local caret=edit:CreateTexture(nil,"OVERLAY",nil,7);f.caret=caret
    caret:SetColorTexture(1,1,1,1);caret:SetSize(1.5,14);caret:SetPoint("TOPLEFT",edit,"TOPLEFT",4,-3);caret:Hide()
    local function cursorVisible() if edit:HasFocus() then caret:Show() else caret:Hide() end end
    edit:SetScript("OnEditFocusGained",cursorVisible);edit:SetScript("OnEditFocusLost",cursorVisible)
    edit:SetScript("OnCursorChanged",function(_,x,y,w,h)
      if not K.IsPublicNumber(x) or not K.IsPublicNumber(y) or not K.IsPublicNumber(h) then caret:Hide();return end
      caret:ClearAllPoints();caret:SetPoint("TOPLEFT",edit,"TOPLEFT",x,y);caret:SetHeight(math.max(14,h));cursorVisible()
      local offset=scroll:GetVerticalScroll();local top=-y
      if top<offset then scroll:SetVerticalScroll(math.max(0,top))
      elseif top+h>offset+scroll:GetHeight() then scroll:SetVerticalScroll(top+h-scroll:GetHeight()) end
    end)
    border:EnableMouse(true);border:SetScript("OnMouseDown",function() edit:SetFocus() end)
    edit:SetScript("OnEscapePressed",function() FC:CloseNoteBatch() end);scroll:SetScrollChild(edit)
    f.status=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");f.status:SetPoint("BOTTOMLEFT",14,43);f.status:SetPoint("RIGHT",-14,0);f.status:SetHeight(52);f.status:SetJustifyH("LEFT")
    local previous
    local function button(text,x,fn)
      local b=K.UI:CreateButton(f,text,0,0,110,fn);b:ClearAllPoints()
      if previous then b:SetPoint("LEFT",previous,"RIGHT",8,0) else b:SetPoint("BOTTOMLEFT",14,12) end
      previous=b;return b
    end
    button("좌표 등록",14,function()
      local ok,msg,added=FC:SubmitNoteBatch(edit:GetText(),f.generation)
      if ok then edit:SetText("");FC.noteBatchDraft=nil;FC:NoteCoordinateMessage(("좌표 %d개 등록 완료"):format(added));f:Hide() else f.status:SetText(msg) end
    end)
    button("초기화",144,function() edit:SetText("");FC.noteBatchLast=nil;FC.noteBatchDraftGeneration=nil;f.status:SetText("입력을 초기화했습니다.");edit:SetFocus() end)
    local close=K.UI:CreateButton(f,"X",0,0,24,function() FC:CloseNoteBatch() end)
    close:ClearAllPoints();close:SetSize(24,24);close:SetPoint("TOPRIGHT",-8,-8);close.navigationOnly=true;f.close=close
    button("저장",404,function()
      local ok,msg=FC:SaveNoteBatchRaw(edit:GetText(),f.generation)
      if ok then edit:SetText("");FC.noteBatchDraft=nil;f:Hide() else f.status:SetText(msg) end
    end)
    f:SetScript("OnHide",function() edit:ClearFocus();caret:Hide() end)
    UISpecialFrames[#UISpecialFrames+1]="KHQOLNoteBatchFrame"
  end
  local p=self.db.todo.coordinateWindow or self.DEFAULTS.todo.coordinateWindow
  self.db.todo.coordinateWindow=K.MergeDefaults(p,self.DEFAULTS.todo.coordinateWindow,"types")
  f:ClearAllPoints();f:SetPoint(p.point,UIParent,p.relativePoint,p.x,p.y);f:SetSize(p.width,p.height)
  f.generation=K.profileGeneration;f.edit:SetText(self.noteBatchDraft or "")
  f.status:SetText(self.noteBatchDraftGeneration and self.noteBatchDraftGeneration~=K.profileGeneration and "이전 프로필에서 보존한 초안입니다. 현재 프로필에 등록할 내용을 확인하세요." or "")
  f:Show();f:LayoutEditor();f.edit:SetCursorPosition(0);f.scroll:SetVerticalScroll(0);f.edit:SetFocus()
end

