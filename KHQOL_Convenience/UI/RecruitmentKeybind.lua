local K=assert(_G.KHQOL)
local P=K.modules.generalConvenience.partyTools
local W=P.whispers
local UI=K.UI
local E={action="KHQOL_SEND_RECRUITMENT_MESSAGE"};W.keybinding=E
local function read(fn,...) return P:Read(fn,...) end
local function key(value) return P:Text(value) and value~="" and #value<=96 and not value:find("[%z\1-\31\127|]") end
function E:State()
  if type(GetBindingKey)~="function" or type(GetBindingAction)~="function" then return nil,"단축키 조회 미지원" end
  local context
  if C_KeyBindings and type(C_KeyBindings.GetBindingContextForAction)=="function" then
    context=read(C_KeyBindings.GetBindingContextForAction,self.action)
    if not P:Number(context) or context%1~=0 then return nil,"단축키 컨텍스트 확인 불가" end
  end
  local ok,a,b=pcall(GetBindingKey,self.action,nil,context)
  if not ok or not K.IsPublicValue(a) or not K.IsPublicValue(b) or a~=nil and not key(a) or b~=nil and not key(b) then return nil,"단축키 정보 확인 불가" end
  local keys={};if a then keys[#keys+1]=a end;if b and b~=a then keys[#keys+1]=b end
  return {context=context,keys=keys}
end
function E:Writable()
  if read(InCombatLockdown)~=false then return nil,"전투 중에는 단축키를 바꿀 수 없습니다." end
  for _,name in ipairs({"SettingsPanel","KeyBindingFrame","QuickKeybindFrame"}) do
    local frame=_G[name]
    if frame and read(frame.IsVisible or frame.IsShown,frame)~=false then return nil,"기본 게임 설정/빠른 단축키 편집을 닫고 변경하세요." end
  end
  if type(SetBinding)~="function" or type(SaveBindings)~="function" then return nil,"단축키 변경/저장 미지원" end
  local state,why=self:State();if not state then return nil,why end
  state.scope=read(GetCurrentBindingSet)
  if not P:Number(state.scope) or state.scope<1 or state.scope%1~=0 then return nil,"현재 단축키 저장 범위 확인 불가" end
  return state
end
function E:Action(k,context)
  local action=read(GetBindingAction,k,nil,context)
  if P:Text(action) and #action<=256 and not action:find("[%z\1-\31\127|]") then return action end
end
function E:Display(k)
  local label=read(GetBindingText,k)
  return P:Literal(P:Text(label) and label or k)
end
function E:Refresh()
  if not self.button then return end
  local state,why=self:State();local labels={}
  if state then for _,k in ipairs(state.keys) do labels[#labels+1]=self:Display(k) end end
  self.current=state and (#labels>0 and table.concat(labels," / ") or "미지정") or why
  self.button:SetText("단축키: "..self.current)
end
function E:Cancel()
  self.candidate=nil;self.expected=nil;self.scope=nil;self.context=nil;self.generation=nil
  if self.popup and self.popup:IsShown() then self.popup:Hide() end
end
function E:Fail(why)
  self.status=why
  if self.popup and self.popup:IsShown() then self.popup.info:SetText(why) end
  self:Refresh()
end
function E:Rollback(changes,context,scope)
  if read(InCombatLockdown)~=false or read(GetCurrentBindingSet)~=scope then return false end
  local restored=true
  for i=#changes,1,-1 do
    local item=changes[i]
    local current=self:Action(item.key,context)
    if current==item.before then
      -- A rejected native call may have made no change.
    elseif current==item.after then
      local ok,value=pcall(SetBinding,item.key,item.before~="" and item.before or nil,context)
      if not ok or not K.IsPublicValue(value) or value~=true or self:Action(item.key,context)~=item.before then restored=false end
    else restored=false end -- Do not overwrite an external intervening change.
  end
  return restored
end
function E:Apply(candidate,expected)
  local state,why=self:Writable();if not state then self:Fail(why);return false end
  if candidate then
    if not key(candidate) then return false end
    if self.generation~=K.profileGeneration or self.scope~=state.scope or self.context~=state.context then self:Cancel();self:Fail("편집 상태가 바뀌었습니다. 다시 지정하세요.");return false end
    local current=self:Action(candidate,state.context)
    if current==nil then self:Fail("기존 키 동작 확인 불가");return false end
    if current~=expected then self:CaptureChord(candidate,state);return false end
    for _,k in ipairs(state.keys) do if k==candidate then self:Cancel();self.status="이미 지정된 단축키입니다.";self:Refresh();return true end end
  end
  local changes={}
  local function plan(k,after,expectedBefore)
    local before=self:Action(k,state.context)
    if before==nil or expectedBefore~=nil and before~=expectedBefore then return false end
    changes[#changes+1]={key=k,before=before,after=after};return true
  end
  if candidate then
    -- Replace the primary only. A second native binding remains intact.
    if state.keys[1] and not plan(state.keys[1],"",self.action) then self:Fail("기존 키가 변경되었습니다. 다시 확인하세요.");return false end
    if not plan(candidate,self.action,expected) then self:Fail("선택 키가 변경되었습니다. 다시 확인하세요.");return false end
  else
    for _,k in ipairs(state.keys) do
      if not plan(k,"",self.action) then self:Fail("단축키가 변경되었습니다. 다시 확인하세요.");return false end
    end
  end
  if #changes==0 then self.status="지정된 단축키가 없습니다.";self:Refresh();return true end
  self.applying=true
  local applied={};local success=true
  for _,item in ipairs(changes) do
    if read(InCombatLockdown)~=false or read(GetCurrentBindingSet)~=state.scope or self:Action(item.key,state.context)~=item.before then success=false;break end
    -- Reserve rollback before calling: native callbacks may run synchronously.
    applied[#applied+1]=item
    local ok,result=pcall(SetBinding,item.key,item.after~="" and item.after or nil,state.context)
    if not ok or not K.IsPublicValue(result) or result~=true or self:Action(item.key,state.context)~=item.after then success=false;break end
  end
  if success and read(GetCurrentBindingSet)==state.scope then
    local ok,result=pcall(SaveBindings,state.scope)
    success=ok and K.IsPublicValue(result) and result~=false and read(GetCurrentBindingSet)==state.scope
    if success then for _,item in ipairs(changes) do if self:Action(item.key,state.context)~=item.after then success=false end end end
  else success=false end
  if not success then
    local restored=self:Rollback(applied,state.context,state.scope)
    self.applying=nil;self:Fail(restored and "반영/저장 확인 실패 · 현재 키 복원됨" or "반영/복원 확인 실패 · 게임 단축키 설정을 확인하세요.");return false
  end
  self.applying=nil;self:Cancel();self.status="단축키 반영 · 게임 저장 요청됨";self:Refresh();return true
end
function E:CaptureChord(chord,state)
  local action=self:Action(chord,state.context)
  if action==nil then self:Fail("현재 키 동작 확인 불가");return end
  self.candidate=chord;self.expected=action
  self.popup.chosen:SetText(self:Display(chord))
  local conflict=action~="" and action~=self.action
  local label=read(GetBindingName,action)
  self.popup.info:SetText(conflict and "현재 사용: "..P:Literal(P:Text(label) and label or action).."\n교체 적용을 누르면 이 키의 기존 동작을 바꿉니다." or "적용을 누르면 모집글 발송 단축키로 지정합니다.")
  self.popup.apply:SetText(conflict and "교체 적용" or "적용");self.popup.apply:Refresh()
end
function E:Capture(input)
  if not self.popup or not self.popup:IsShown() or not P:Text(input) then return end
  if input=="ESCAPE" then self:Cancel();return end
  local state,why=self:Writable();if not state then self:Cancel();self:Fail(why);return end
  if self.generation~=K.profileGeneration or self.scope~=state.scope or self.context~=state.context then self:Cancel();return end
  self.candidate=nil;self.expected=nil;self.popup.apply:Refresh()
  self.popup.apply:SetText("적용")
  self.popup.chosen:SetText("지정할 키를 누르세요. (ESC: 취소)")
  self.popup.info:SetText("키 조합을 누른 뒤 적용하세요.")
  local converted=read(GetConvertedKeyOrButton,input)
  if not key(converted) then self:Fail("키 변환 API 확인 불가");return end
  if type(IsKeyPressIgnoredForBinding)~="function" then self:Fail("키 입력 검증 API 미지원");return end
  local ignored=read(IsKeyPressIgnoredForBinding,converted)
  if type(ignored)~="boolean" then self:Fail("키 입력 정보 확인 불가");return end
  if ignored then return end
  local chord=read(CreateKeyChordStringUsingMetaKeyState,converted)
  if not key(chord) then self:Fail("키 조합 확인 불가");return end
  self:CaptureChord(chord,state)
end
function E:Open()
  local state,why=self:Writable();if not state then self:Fail(why);K.modules.generalConvenience:Message(why);return end
  if not self.popup then
    local f=CreateFrame("Frame","KHQOLRecruitmentKeybindFrame",W.frame,"BackdropTemplate");self.popup=f
    UI:Surface(f);K.WindowLayers:RegisterWindow(f);f:SetFrameStrata("DIALOG");f:SetFrameLevel(W.frame:GetFrameLevel()+20)
    f:SetSize(440,210);f:SetPoint("CENTER",W.frame,"CENTER",0,0);f:SetClampedToScreen(true);f:SetToplevel(true);f:EnableMouse(true)
    UI:CreateLabel(f,"모집글 발송 단축키 · 키보드 조합",14,-14,17)
    f.chosen=UI:CreateLabel(f,"",14,-48,17)
    f.info=UI:CreateLabel(f,"",14,-83,14);f.info:SetWidth(410);f.info:SetWordWrap(true)
    f.apply=P:Button(f,"적용",110,function() if E.candidate then E:Apply(E.candidate,E.expected) end end,function() return E.candidate~=nil end);f.apply:SetPoint("BOTTOMLEFT",14,14)
    f.apply.disabledReason="지정할 키를 먼저 누르세요."
    local cancel=P:Button(f,"취소",110,function() E:Cancel() end);cancel:SetPoint("LEFT",f.apply,"RIGHT",8,0)
    f:SetScript("OnKeyDown",function(_,key) E:Capture(key) end)
    f:SetScript("OnHide",function()
      f:EnableKeyboard(false);f:SetPropagateKeyboardInput(true)
      E.candidate=nil;E.expected=nil;E.scope=nil;E.context=nil;E.generation=nil
    end)
    UISpecialFrames[#UISpecialFrames+1]="KHQOLRecruitmentKeybindFrame";f:Hide()
  end
  self:Cancel();self.scope=state.scope;self.context=state.context;self.generation=K.profileGeneration
  W.frame.adEdit:ClearFocus()
  self.popup.chosen:SetText("지정할 키를 누르세요. (ESC: 취소)")
  self.popup.info:SetText("Ctrl/Shift/Alt 조합 지원 · 적용 전에는 변경하지 않습니다.")
  self.popup.apply:SetText("적용");self.popup.apply:Refresh()
  self.popup:EnableKeyboard(true);self.popup:SetPropagateKeyboardInput(false);self.popup:Show()
end
function E:Tooltip(button)
  self:Refresh();GameTooltip:SetOwner(button,"ANCHOR_TOP");GameTooltip:SetText("모집글 발송 단축키")
  GameTooltip:AddLine("현재 단축키: "..self.current,1,1,1,true)
  GameTooltip:AddLine("모집 중 · 사용자 입력 한 번에 메시지 한 번 발송",1,1,1,true)
  GameTooltip:AddLine("왼쪽 클릭: 단축키 지정/변경",.3,1,.3,true)
  GameTooltip:AddLine("오른쪽 클릭: 단축키 해제",1,.3,.3,true)
  if self.status then GameTooltip:AddLine(self.status,1,.8,.3,true) end
  GameTooltip:Show()
end
function W:CreateRecruitmentKeybind(body)
  local button=P:Button(body,"단축키: 미지정",190,function(_,mouse)
    if mouse=="RightButton" then E:Cancel();E:Apply(nil) else E:Open() end
  end);E.button=button;self.frame.adKeybind=button
  button:GetFontString():SetFont(UI:Font(),13,"");button:GetFontString():SetWidth(174);button:GetFontString():SetWordWrap(false);button:GetFontString():SetMaxLines(1)
  button:SetPoint("TOPRIGHT",body,"TOPRIGHT",-14,-80);button:RegisterForClicks("LeftButtonUp","RightButtonUp")
  button:HookScript("OnEnter",function(b) E:Tooltip(b) end)
  button:HookScript("OnLeave",function() GameTooltip:Hide();GameTooltip:ClearLines() end)
  E.events=CreateFrame("Frame")
  E.events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_DISABLED" then E:Cancel();E.status="전투 중에는 단축키를 바꿀 수 없습니다."
    elseif not E.applying then E:Cancel();E.status="게임 단축키 설정이 갱신되었습니다." end
    E:Refresh()
  end)
  self.frame:HookScript("OnShow",function() E.events:RegisterEvent("UPDATE_BINDINGS");E.events:RegisterEvent("PLAYER_REGEN_DISABLED");E:Refresh() end)
  self.frame:HookScript("OnHide",function() E:Cancel();E.events:UnregisterEvent("UPDATE_BINDINGS");E.events:UnregisterEvent("PLAYER_REGEN_DISABLED") end)
  E:Refresh()
end
