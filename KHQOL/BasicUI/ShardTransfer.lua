-- Source-confirmed, narrow observer of the native scheduled-transfer dialog.
-- Automatic imminent-frame detection and countdown remain HOLD: the extracted
-- source does not establish that frame's state/lifetime on the target client.
local _,K=...
local A=K.modules.nativeAlerts
local S={state="idle"}
A.shardTransfer=S
local popupType="SHARD_TRANSFER_IMMINENT_EVENT"
local function enabled() return K.db and A:GetDB().shardTransfer.enabled==true end
function S:Clear()
  self.state="idle"
  if self.frame then self.frame:Hide() end
end
function S:ShowScheduled()
  if not enabled() then return end
  if self.state=="scheduled" then return end
  self.state="scheduled"
  if not self.frame then
    local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    f:Hide();f:SetSize(330,44);f:SetPoint("CENTER",UIParent,"CENTER",0,160)
    f:SetFrameStrata("HIGH");f:EnableMouse(false)
    K.HUDText.MakeBackdrop(f)
    local label=f:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    label:SetPoint("CENTER");label:SetWidth(310)
    K.HUDText:ApplyTextStyle(label,18,{color={1,1,1,1},effect="OUTLINE"})
    label:SetText("세계 새로고침 예정")
    f.label=label;self.frame=f
    K.AlertLayout:Register(f,55,function() return enabled() and S.state=="scheduled" end)
  end
  self.frame:Show()
end
function S:ObservePopup()
  if not enabled() then return end
  -- Query the single source-confirmed type. No StaticPopup1 assumptions, string
  -- parsing, frame traversal, native mutations or expiration-time guesses.
  local status,popup=K.ReadPublicAPI(StaticPopup_FindVisible,popupType)
  if status~="ok" or not popup then return end
  local kind=K.PublicCall(function() return popup.which end)
  if kind==popupType and K.PublicCall(function() return popup:IsShown() end)==true then self:ShowScheduled() end
end
function S:Configure(reset)
  if reset then self:Clear() end
  if not self.events then
    self.events=CreateFrame("Frame")
    self.events:SetScript("OnEvent",function(_,event)
      if not enabled() then S:Clear();return end
      if event=="SHARD_TRANSFER" or event=="SHARD_TRANSFER_CANCELLED" or event=="PLAYER_LEAVING_WORLD" then
        -- No success message, inferred completion or automatic button action.
        S:Clear()
      elseif event=="PLAYER_ENTERING_WORLD" then S:Clear();S:ObservePopup()
      elseif event=="ADDON_LOADED" and not S.hooked then S:Configure(false)
      else S:ObservePopup() end
    end)
  end
  self.events:UnregisterAllEvents()
  if not enabled() then self:Clear();return end
  for _,event in ipairs({"SHARD_TRANSFER_IMMINENT","SHARD_TRANSFER","SHARD_TRANSFER_CANCELLED",
    "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ADDON_LOADED"}) do
    pcall(self.events.RegisterEvent,self.events,event)
  end
  if not self.hooked and type(StaticPopup_Show)=="function" and type(hooksecurefunc)=="function" then
    local ok=pcall(hooksecurefunc,"StaticPopup_Show",function(which)
      if not enabled() or not K.IsPublicValue(which) or which~=popupType then return end
      S:ObservePopup()
    end)
    self.hooked=ok or nil
  end
  self:ObservePopup()
end
function A:BuildShardTransferSettings(layout)
  layout:Section("세계 새로고침 알림")
  layout.controlRoute={module="basicUI",section="세계 새로고침 알림",scope="계정 공용"}
  layout:Check("세계 새로고침 알림",function() return A:GetDB().shardTransfer.enabled end,
    function(v) A:GetDB().shardTransfer.enabled=v;S:Configure(true) end,nil,
    "현재는 기본 세계 새로고침 예정 확인창이 표시된 경우에만 추가 안내합니다. 예정 버튼만 나타나는 단계의 자동 감지와 남은 시간 표시는 지원 보류입니다.",true)
  layout:Description("기본 예정 확인창 표시 시 안내합니다. 예정 버튼 단계의 자동 감지와 카운트다운은 지원 보류이며, 세계 이동·새로고침 버튼은 자동으로 누르지 않습니다.")
  layout:EndSection();layout.controlRoute=nil
end
