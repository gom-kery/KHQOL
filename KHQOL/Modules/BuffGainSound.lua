local _,K=...
local S={states={}};K.BuffGainSound=S
S.file="Interface\\AddOns\\KHQOL\\Media\\bbyong.mp3"
function S:Reset(owner)
  self.states[owner]=nil
end
function S:Play(preview)
  local now=K.PublicCall(GetTime)
  if not K.IsPublicNumber(now) then return nil,"시간 조회 불가" end
  if not preview and self.lastPlay and now-self.lastPlay<.05 then return true end
  local state,accepted=K.ReadPublicAPI(PlaySoundFile,self.file,"Master")
  if state~="ok" or accepted~=true then self.status="획득 알림음 재생 확인 불가";return nil,self.status end
  self.lastPlay=now;self.status="획득 알림음 재생 요청";return true
end
function S:Observe(owner,slot,row,enabled)
  if self.generation~=K.profileGeneration then self.generation=K.profileGeneration;self.states={};self.lastPlay=nil end
  local group=self.states[owner] or {};self.states[owner]=group
  if not enabled then group[slot]=nil;return end
  if not K.IsPublicValue(row) or type(row)~="table" then group[slot]=nil;return end
  local status,state,expiration,count=K.ReadPublicAPI(function() return row.state,row.expirationTime,row.applications end)
  if status~="ok" or state~="ACTIVE" and state~="MISSING" then group[slot]=nil;return end
  if expiration~=nil and not K.IsPublicNumber(expiration) or count~=nil and not K.IsPublicNumber(count) then group[slot]=nil;return end
  local old=group[slot];local active=state=="ACTIVE"
  group[slot]={active=active,expiration=expiration,count=count}
  if active and old and (not old.active or expiration and old.expiration and expiration>old.expiration+30 or count and old.count and count>old.count) then self:Play() end
end
