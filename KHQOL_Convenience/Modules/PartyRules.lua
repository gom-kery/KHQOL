local K=_G.KHQOL
local A=K.modules.chatAutomation
local P={};A.partyRules=P
local call=K.PublicCall
function P:Data(create)
  local owner=A:GetCharacterData()
  if not owner then return end
  if owner.rollRules==nil and create then owner.rollRules={nextID=1,entries={},instant=false} end
  local data=owner.rollRules
  if type(data)=="table" and type(data.entries)=="table" then return data end
end
function P:Find(id)
  local data=self:Data()
  for index,entry in ipairs(data and data.entries or {}) do
    if type(entry)=="table" and entry.id==id then return entry,index end
  end
end
function P:CharacterCount(value)
  local count=0;for _ in value:gmatch("[%z\1-\127\194-\244][\128-\191]*") do count=count+1 end;return count
end
function P:ValidateBody(value,legacy)
  if not K.IsPublicValue(value) or type(value)~="string" or #value>4096 then return nil,"문구는 최대 4096바이트입니다." end
  value=value:gsub("\r\n","\n"):gsub("\r","\n")
  local lines={}
  for line in (value.."\n"):gmatch("(.-)\n") do
    line=line:gsub("^[ \t]+",""):gsub("[ \t]+$","")
    if line~="" then
      if line:find("[%z\1-\31\127]") or line:sub(1,1)=="/" then
        return nil,"/ 명령·제어 문자를 제외하고 본문만 입력하세요."
      end
      if line:find("|T",1,true) or line:find("|A",1,true) or A:ClipMessage(line,#line)~=line then
        return nil,"한글·링크 문법을 확인하세요. 링크는 한 줄 안에 완성해야 합니다."
      end
      lines[#lines+1]=line
      if #lines>10 then return nil,"한 프리셋은 최대 10줄입니다." end
    end
  end
  if #lines==0 then return nil,"안내 문구를 입력하세요." end
  local normalized=table.concat(lines,"\n")
  if not legacy and self:CharacterCount(normalized)>250 then return nil,"본문 전체는 줄바꿈을 포함해 최대 250자입니다." end
  return normalized,lines
end
function P:Save(id,name,body,channel)
  local title,err=A:ValidateText(name,5,20)
  if not title or title=="" then return nil,err or "프리셋 이름을 입력하세요." end
  local value;value,err=self:ValidateBody(body)
  if not value then return nil,err end
  local data=self:Data(true)
  if not data then return nil,"문구 저장소를 확인할 수 없습니다." end
  local entry=id and self:Find(id)
  if id and not entry then return nil,"삭제된 프리셋입니다. 다시 선택하세요." end
  channel=channel or entry and entry.channel or "PARTY"
  if channel~="PARTY" and channel~="RAID" and channel~="GUILD" then return nil,"파티·공격대·길드 채널을 선택하세요." end
  if not entry then
    if #data.entries>=5 then return nil,"프리셋은 최대 5개까지 저장할 수 있습니다." end
    local nextID=K.IsPublicNumber(data.nextID) and math.max(1,math.floor(data.nextID)) or 1
    while self:Find("rule-"..nextID) do nextID=nextID+1 end
    entry={id="rule-"..nextID};data.nextID=nextID+1
    data.entries[#data.entries+1]=entry
  end
  if self.outputBatch and self.outputBatch.id==entry.id then self:CancelOutput("edited") end
  entry.name,entry.body,entry.channel=title,value,channel;data.selected=entry.id
  if self.RefreshBar then self:RefreshBar() end
  return entry.id
end
function P:Delete(id)
  local _,index=self:Find(id);local data=self:Data()
  if not index or not data then return false end
  if self.outputBatch and self.outputBatch.id==id then self:CancelOutput("deleted") end
  table.remove(data.entries,index)
  if data.selected==id then data.selected=nil end
  if self.RefreshBar then self:RefreshBar() end
  return true
end
function P:Select(id)
  local data=self:Data()
  if data and (id==nil or id=="") then data.selected=nil;return true end
  if data and self:Find(id) then data.selected=id;return true end
end
function P:OpenDraft(body)
  local util=ChatFrameUtil
  local status,box=K.ReadPublicAPI(util and util.GetActiveWindow)
  -- An empty focused editor may still own an IME composition. Leave it alone.
  if status~="ok" or box and (call(box.IsShown,box)~=false or call(box.HasFocus,box)~=false) then return false end
  return A:OpenGroupDraft(body,"PARTY")
end
function P:CanSend(channel)
  if channel=="GUILD" then
    if call(IsInGuild)~=true then return false,"길드에 가입한 캐릭터만 길드 채널로 보낼 수 있습니다.","guild" end
    if self:BarConfig().outsideGroup==true then return true end
    local group=A:ReadGroup()
    if group~="party" and group~="raid" then
      return false,"파티·공격대 밖에서도 프리셋 아이콘 표시를 켜세요.","group"
    end
    return true
  end
  local group=A:ReadGroup()
  if group~="party" and group~="raid" then return false,"파티 또는 공격대에서 사용하세요.","group" end
  if channel=="RAID" and group~="raid" then return false,"공격대 채널은 공격대에서만 사용할 수 있습니다.","group" end
  if call(UnitIsGroupLeader,"player",LE_PARTY_CATEGORY_HOME or 1)~=true then return false,"파티장 또는 공격대장만 전송할 수 있습니다.","leader" end
  return true
end
function P:SendLines(lines,channel)
  local result={}
  for _,line in ipairs(lines) do
    local prefix=A:GetDB().chatPrefixes and A:GetPrefix(channel) or ""
    local budget=255
    if prefix~="" then budget=255-#prefix-1 end
    if #line>budget and line:find("|",1,true) then
      local prepared=A:PrepareMessage(line,channel)
      if #line<=255 and #prepared<=255 and (prepared==line or prepared:sub(-#line)==line) then result[#result+1]=line
      else return nil,"긴 링크·색상 문구는 줄을 나누어 입력하세요." end
    else
      while line~="" do
        local chunk=A:ClipMessage(line,budget)
        if not chunk or chunk=="" or line:sub(1,#chunk)~=chunk then return nil,"채팅 길이 제한에 맞게 문구를 나누어 주세요." end
        result[#result+1]=chunk;line=line:sub(#chunk+1)
      end
    end
  end
  return result
end
function P:Output(id)
  if self.outputBusy then A:Message("이전 프리셋의 수신 확인 중입니다. 완료 또는 중단 뒤 다시 눌러주세요.");return "busy" end
  local data=self:Data();local entry=data and self:Find(id or data.selected)
  if not entry then A:Message("저장한 프리셋을 먼저 선택하세요.");return "empty" end
  local channel=entry.channel or "PARTY"
  if channel~="PARTY" and channel~="RAID" and channel~="GUILD" then return "invalid" end
  local can,why,reason=self:CanSend(channel)
  if not can then A:Message(why);return reason end
  local body,lines=self:ValidateBody(entry.body,true)
  if not body then A:Message(lines);return "invalid" end
  local chunks,error_=self:SendLines(lines,channel)
  if not chunks then A:Message(error_);return "invalid" end
  return self:StartOutput(entry,channel,chunks)
end
