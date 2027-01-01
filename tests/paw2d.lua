-- simulated WoW API; unknown widget methods raise errors
local known = {}
for m in ([[SetSize SetPoint SetHeight SetClampedToScreen SetMovable EnableMouse RegisterForDrag StartMoving
 StopMovingOrSizing SetAllPoints ClearAllPoints SetScale SetFrameStrata SetAlpha SetTexture SetColorTexture
 SetStatusBarTexture SetStatusBarColor SetMinMaxValues SetValue ClearModel SetDisplayInfo SetCreature SetAnimation
 SetFacing SetKeepModelOnHide RegisterEvent SetOwner SetTextColor SetToplevel SetID SetScrollChild SetDesaturated SetThickness SetStartPoint SetEndPoint SetSpacing SetPosition SetCamDistanceScale SetGradient SetWidth SetTexCoord SetJustifyH SetFrameLevel SetBlendMode SetVertexColor AddLine AddDoubleLine]]):gmatch("%S+") do known[m]=true end
local log = {}
local M = {}
local function new(template)
  local o = {scripts={}, vis=true, template=template}
  return setmetatable(o,{__index=function(t,k)
    if M[k] then return M[k] end
    if known[k] then return function(self,...) log[#log+1]=k; self["_"..k]={...} end end
    if (k=="SetBackdrop" or k=="SetBackdropColor" or k=="SetBackdropBorderColor") and template=="BackdropTemplate" then return function() end end
    if type(k)=="string" and k:match("^[A-Z]") then error("unknown method "..k,2) end
  end})
end
function M:HasAnimation() return HASFLY end
function M:GetFrameLevel() return 1 end
function M:HookScript(n,f) local o=self.scripts[n] self.scripts[n]=function(...) if o then o(...) end f(...) end end
function M:GetStringHeight() return 14 end
function M:SetScript(n,f) self.scripts[n]=f end
function M:SetText(t) self.txt=t end
function M:CreateLine() return new() end
function M:CreateTexture() return new() end
function M:CreateFontString() return new() end
function M:Show() local w=self.vis self.vis=true if not w and self.scripts.OnShow then self.scripts.OnShow(self) end end
function M:Hide() self.vis=false end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self.vis end
function M:GetPoint() return "CENTER",nil,"CENTER",5,6 end
frames={}
function CreateFrame(_,name,_,tpl) local f=new(tpl) if tpl=="ButtonFrameTemplate" then f.Inset=new() f.SetTitle=function(s,t) s.title=t end f.SetPortraitToAsset=function(s,a) PAW=a end end frames[#frames+1]=f if name then _G[name]=f end return f end
CreateColor=function(r,g,b,a) assert(r and g and b and a) return {r,g,b,a} end
ButtonFrameTemplate_HideButtonBar=function(f) assert(f.Inset) end PanelTemplates_SetNumTabs=function(f,n) assert(#f.Tabs==n) f.numTabs=n end PanelTemplates_SetTab=function(f,i) assert(f.numTabs) f.selectedTab=i end
UIParent=new() GameTooltip=new() UISpecialFrames={} SlashCmdList={} tinsert=table.insert
UNKNOWNOBJECT="Unknown" RETRIEVING_DATA="..."
C_TooltipInfo={GetHyperlink=function() return {lines={{leftText="Creature"}}} end}
PlaySound=function() end
clock=1000 GetTime=function() return clock end
C_Spell={GetSpellName=function(id) return ({[2575]="Mining",[2366]="Herbalism",[99]="Fireball",[5000]="Mining"})[id] end}
LOOT=0 FISHING=false GUID=nil
date=os.date time=os.time HOUR=12 GetGameTime=function() return HOUR,0 end IsInGroup=function() return GROUP or false end InCombatLockdown=function() return COMBAT or false end IsIndoors=function() return INDOORS or false end IsResting=function() return RESTING or false end
GetNumLootItems=function() return LOOT end IsFishingLoot=function() return FISHING end GetLootSourceInfo=function() return GUID,1 end
PawgressDB={pets={boar={level=3,rolls=40,yards=5000}},last="turtle"}
-- "secret" value: any use in math/comparison errors
local SECRET=setmetatable({},{__lt=function() error("secret compare") end,__le=function() error("secret compare") end,__mul=function() error("secret math") end})
issecretvalue=function(v) return v==SECRET end
W={speed=0,x=0,y=0,map=1}
GetUnitSpeed=function() if W.secret then return SECRET end return W.speed end
IsPlayerMoving=function() return W.speed>0 end
UnitPosition=function() if W.inst then return nil end return W.x,W.y,0,W.map end
IsFalling=function() return W.fall or false end
IsSwimming=function() return W.swim or false end
IsSubmerged=function() return W.under or false end
IsMounted=function() return W.mount or false end
UnitOnTaxi=function() return W.taxi or false end
UnitInVehicle=function() return false end
UnitIsGhost=function() return W.ghost or false end
UnitIsDeadOrGhost=function() return W.ghost or W.dead or false end
local ns={}
for _,f in ipairs(FILES) do assert(load(f.src,"@"..f.name))("Pawgress",ns) end
local main=frames[1]
main.scripts.OnEvent(main,"PLAYER_LOGIN")
local function go(sec,o)
  for k in pairs(W) do if k~="x" and k~="y" and k~="map" then W[k]=nil end end
  W.speed=0 for k,v in pairs(o) do W[k]=v end
  for i=1,math.floor(sec*20+.5) do if not o.wall then W.x=W.x+(o.real or W.speed)*.05 end clock=clock+.05 main.scripts.OnUpdate(main,.05) end
end
local function delta(key,sec,o) local a=ns.db.pets[key].total go(sec,o) return ns.db.pets[key].total-a end
local n=0
local function near(name,got,want,tol) n=n+1 print((math.abs(got-want)<=tol and "ok   " or "FAIL ")..name.."  got "..got.." want "..want) end

local w=PawgressWindow
near("welcomed",ns.db.welcomed and 1 or 0,1,0)
-- swimming with jumps
local function both(o,s) local b,t=ns.db.pets.boar.total,ns.db.pets.turtle.total go(s,o) return ns.db.pets.boar.total-b,ns.db.pets.turtle.total-t end
go(5,{speed=7}) go(5,{speed=4.7,swim=true}) local B,T=0,0
for i=1,10 do local b,t=both({speed=4.7,fall=true},1) B=B+b T=T+t b,t=both({speed=4.7,swim=true},2) B=B+b T=T+t end
near("jumping while swimming: boar gets nothing",B,0,0) near("turtle gets all of it",T,30*4.7,2)
local b,t=both({speed=7},10) near("walking ashore counts for boar",b,68,2) near("turtle stops after a moment",t,2,1.5)
b,t=both({speed=7,fall=true},2) near("jumping on land is boar",b,14,1.5) near("not turtle",t,0,0)
go(2,{speed=4.7,swim=true}) b,t=both({speed=7,fall=true},10) near("long fall is not swimming",b,49,3)
go(2,{speed=4.7,swim=true}) local hz=ns.db.pets.horse.total go(2,{speed=11.2,mount=true,fall=true}) near("mounted jump is horse",ns.db.pets.horse.total-hz,22,1.5)
-- window
w:Show() near("title",w.title=="Pawgress" and 1 or 0,1,0) near("pets tab",(w.selectedTab==1 and w.grid.vis and not w.info.vis) and 1 or 0,1,0)
for _,k in ipairs(ns.ORDER) do print(w.cards[k].action.txt) end
w.Tabs[4].scripts.OnClick() near("info tab",(w.selectedTab==4 and w.info.vis and not w.grid.vis and not w.tree.vis) and 1 or 0,1,0)
w.Tabs[1].scripts.OnClick() ns.OpenTree("mole") near("tree hides info",(w.tree.vis and not w.info.vis and not w.grid.vis) and 1 or 0,1,0) print(w.tree.stats.txt)
w.Tabs[4].scripts.OnClick() near("info over tree",(w.info.vis and not w.tree.vis) and 1 or 0,1,0) w.Tabs[1].scripts.OnClick() near("back to pets",(w.grid.vis and not w.tree.vis) and 1 or 0,1,0)
w:Hide() SlashCmdList.PAWGRESS("info") near("/paw info",(w.vis and w.info.vis) and 1 or 0,1,0) w:Hide() w:Show() near("reopens on pets",(w.grid.vis and not w.info.vis) and 1 or 0,1,0) go(2,{})

near("own paw",PAW=="Interface\\AddOns\\Pawgress\\Paw" and 1 or 0,1,0)
