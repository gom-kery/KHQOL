local K=_G.KHQOL
-- Mixed v1: one supplied straight-alpha material, independent particle lives.
local S={texture="Interface\\AddOns\\KHQOL_Labs\\Media\\HerbSparkle\\HerbSparkle_Gold_128.tga"}
K.GatheringSparkle=S
local function uniform(a,b) return a+(b-a)*math.random() end
local function smooth(x) x=math.max(0,math.min(1,x));return x*x*(3-2*x) end
local function paint(layer,p)
  local u=math.max(0,math.min(1,p.age/p.life));local scale=layer.designScale
  p.texture:ClearAllPoints();p.texture:SetPoint("CENTER",layer,"CENTER",(p.x+p.dx*u)*scale,(p.y+p.rise*u)*scale)
  p.texture:SetAlpha(p.peak*smooth(u/.23)*(1-smooth((u-.30)/.70))*layer.opacity)
end
function S:Birth(layer,prewarm)
  local p,large
  for _,v in ipairs(layer.particles) do if v.alive and v.class=="large" then large=true end;if not v.alive and not p then p=v end end
  if not p then return end
  local choice=math.random(1,26);local low,high
  if choice<=16 then p.class="small";low,high=1.5,1.9
  elseif choice<=23 or large then p.class="medium";low,high=2,2.4
  else p.class="large";low,high=2.7,3 end
  p.quad=16*uniform(low,high)*uniform(1.1,1.7)/1.4
  p.life=uniform(1.05,1.4);p.peak=uniform(.48,.78)
  local theta,radius=uniform(0,2*math.pi),math.sqrt(uniform(.15,1))
  p.x=29*radius*math.cos(theta);p.y=16*radius*math.sin(theta)
  p.dx=uniform(-1.4,1.4);p.rise=uniform(3,6);p.age=prewarm and uniform(.05,.85)*p.life or 0
  p.alive=true;p.texture:SetSize(p.quad*layer.designScale,p.quad*layer.designScale)
  p.texture:SetAlpha(0);paint(layer,p);p.texture:Show()
end
function S:Tick(layer,elapsed)
  if not layer:IsVisible() then self:Stop(layer);return end
  if not K.IsPublicNumber(elapsed) or elapsed<=0 then return end
  layer.elapsed=layer.elapsed+elapsed
  if layer.elapsed<1/30 then return end
  local delta=layer.elapsed;layer.elapsed=0
  for _,p in ipairs(layer.particles) do
    if p.alive then
      p.age=p.age+delta
      if p.age>=p.life then p.alive=false;p.texture:Hide() else paint(layer,p) end
    end
  end
  layer.untilBirth=layer.untilBirth-delta
  -- Never catch up a stalled frame by emitting a burst of missed births.
  if layer.untilBirth<=0 then self:Birth(layer);layer.untilBirth=uniform(.23,.41) end
end
function S:Stop(layer)
  if not layer then return end
  layer:SetScript("OnUpdate",nil);layer.running=nil;layer.ownerGUID=nil;layer.profile=nil;layer.elapsed=0
  for _,p in ipairs(layer.particles or {}) do p.alive=false;p.texture:Hide() end
  layer:Hide()
end
function S:Render(owner,guid,plate,cfg,opacity)
  local layer=owner.particleLayer
  if not layer then
    layer=CreateFrame("Frame",nil,owner);owner.particleLayer=layer;layer:SetSize(1,1);layer:EnableMouse(false)
    layer.particles={}
    layer:SetScript("OnHide",function() S:Stop(layer) end)
    for i=1,8 do
      local texture=layer:CreateTexture(nil,"OVERLAY")
      local loaded=texture:SetTexture(self.texture);if loaded==false then layer.loadFailed=true;self:Stop(layer);error("금빛 반짝임 소재 로드 실패") end
      texture:SetBlendMode("BLEND");texture:Hide();layer.particles[i]={texture=texture}
    end
  end
  if layer.loadFailed then return false end
  local scale=cfg.sparkleScale;local alpha=cfg.sparkleAlpha;local color=cfg.sparkleColor
  layer.designScale=K.IsPublicNumber(scale) and math.max(.5,math.min(3,scale)) or 1
  layer.opacity=(K.IsPublicNumber(alpha) and math.max(.1,math.min(1,alpha)) or 1)*opacity
  local red,green,blue=1,1,1
  if type(color)=="table" then
    if K.IsPublicNumber(color[1]) then red=math.max(0,math.min(1,color[1])) end
    if K.IsPublicNumber(color[2]) then green=math.max(0,math.min(1,color[2])) end
    if K.IsPublicNumber(color[3]) then blue=math.max(0,math.min(1,color[3])) end
  end
  layer:ClearAllPoints();layer:SetPoint("CENTER",plate,"CENTER",cfg.sparkleOffsetX,cfg.sparkleOffsetY)
  local fresh=not layer.running or layer.ownerGUID~=guid or layer.profile~=K.profileGeneration
  if fresh then self:Stop(layer);layer.ownerGUID=guid;layer.profile=K.profileGeneration;layer.elapsed=0;layer.untilBirth=uniform(.23,.41) end
  for _,p in ipairs(layer.particles) do
    p.texture:SetVertexColor(red,green,blue,1)
    if p.alive then p.texture:SetSize(p.quad*layer.designScale,p.quad*layer.designScale);paint(layer,p) end
  end
  layer:Show();layer.running=true
  if fresh then
    for i=1,math.random(2,3) do self:Birth(layer,true) end
    layer:SetScript("OnUpdate",function(_,elapsed) S:Tick(layer,elapsed) end)
  end
  return true
end
