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
function CreateFrame(_,name,_,tpl) local f=new(tpl) if tpl=="ButtonFrameTemplate" then f.Inset=new() f.SetTitle=function(s,t) s.title=t end f.SetPortraitToAsset=function() end end frames[#frames+1]=f if name then _G[name]=f end return f end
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
GetMinimapZoneText=function() return AREA end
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
SEC=SECRET

local f=frames[#frames]
local function ev(...) f.scripts.OnEvent(f,...) end
local function T(k) return ns.db.pets[k].total end
local function loot(n,fish,guid) LOOT,FISHING,GUID=n,fish,guid ev("LOOT_READY") ev("LOOT_OPENED") ev("LOOT_CLOSED") end
local c=PawgressCompanion
local function shows(name) return c.name.txt:find(name,1,true) and 1 or 0 end
ns.OnLevelUp=nil
go(1,{speed=7}) near("boar out",shows("Boar"),1,0)
loot(1,true) near("one fish",T"crab",1,0) go(1,{}) near("crab out",shows("Crab"),1,0)
near("crab not saved as last",ns.db.last=="boar" and 1 or 0,1,0)
go(9,{}) near("boar returns",shows("Boar"),1,0)
loot(0,true) near("empty fishing",T"crab",1,0)
loot(2,false,"corpse") near("corpse loot",T"mole"+T"crab",1,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",2575) loot(1,false,"n1") near("ore",T"mole",1,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",2575) loot(1,false,"n1") near("same node again",T"mole",1,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",2366) loot(1,false,"n2") near("herb",T"mole",2,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",5000) loot(1,false,"n3") near("other mining rank",T"mole",3,0)
ev("UNIT_SPELLCAST_SUCCEEDED","party1","g",2575) loot(1,false,"n4") near("someone else mining",T"mole",3,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",99) loot(1,false,"n5") near("other spell",T"mole",3,0)
ev("UNIT_SPELLCAST_SUCCEEDED",SEC,"g",SEC) near("secret cast ignored",T"mole",3,0)
ev("UNIT_SPELLCAST_SUCCEEDED","player","g",2575) go(5,{}) loot(1,false,"n6") near("loot too late",T"mole",3,0)
ev("QUEST_TURNED_IN",1,2,3) ev("QUEST_TURNED_IN",2,2,3) near("quests",T"owl",2,0) go(1,{speed=7}) near("owl out while walking",shows("Owl"),1,0)
HASFLY=true go(30,{speed=30,taxi=true}) near("30s flight",T"gryphon",900,8) near("gryphon all flight",shows("Gryphon"),1,0) near("fly anim",c.model._SetAnimation[1],234,0)
go(3,{}) near("back after landing",shows("Boar"),1,0)
HASFLY=false go(5,{speed=30,taxi=true}) near("35s flown",T"gryphon",1050,14) near("no fly anim: run",c.model._SetAnimation[1],5,0)
go(3,{})
c.scripts.OnEnter(c) PawgressWindow:Show() go(1,{})
SlashCmdList.PAWGRESS("model crab 4321") go(1,{}) near("picked model",c.model._SetCreature[1],4321,0)
SlashCmdList.PAWGRESS("model crab") go(1,{}) near("default crab",c.model._SetCreature[1],1216,0)
SlashCmdList.PAWGRESS("model wolf 55") go(1,{}) near("wolf picked",c.model._SetCreature[1],55,0)
SlashCmdList.PAWGRESS("model") SlashCmdList.PAWGRESS("model cat 5")
print(PawgressWindow.cards.crab.level.txt,PawgressWindow.cards.crab.rolls.txt,PawgressWindow.cards.crab.odds.txt,PawgressWindow.cards.crab.bar.text.txt)

local g=T"gryphon" go(10,{speed=0,real=30,taxi=true}) near("flight, speed reads 0",T"gryphon"-g,300,5)
g=T"gryphon" go(10,{speed=30,taxi=true,inst=true}) near("flight, no position",T"gryphon"-g,300,5)
g=T"gryphon" go(1,{speed=30,taxi=true}) W.x=W.x+9000 g=T"gryphon" go(1,{speed=30,taxi=true}) near("jump in flight ignored",T"gryphon"-g,30,5)
go(3,{}) for _,k in ipairs(ns.ORDER) do local d=PawgressWindow.cards[k] d.scripts.OnEnter(d) d.scripts.OnLeave(d) d.scripts.OnDragStart(d) d.scripts.OnDragStop(d) d.model.scripts.OnModelLoaded(d.model) near("card model "..k,d.model.icon.vis and 1 or 0,0,0) end
assert(tonumber((PawgressWindow.stats.level.value.txt:gsub(",",""))) >= 12)

for k,z in pairs{owl=1.45,boar=1.2,horse=1,crab=0.7,mole=0.88,gryphon=0.82} do near("zoom "..k,PawgressWindow.cards[k].model._SetCamDistanceScale[1],z,0) end
c.model.scripts.OnModelLoaded(c.model) near("companion zoom",c.model._SetCamDistanceScale[1],(ns.PETS[c.model.key].view or {1})[1],0)
local o=PawgressWindow.cards.owl.model near("owl up",o._SetPosition[3],.4,0) near("owl left",o._SetPosition[2],-.15,0)
SlashCmdList.PAWGRESS("view owl 1.6 0.5 -0.2") near("view zoom",o._SetCamDistanceScale[1],1.6,0) near("view up",o._SetPosition[3],.5,0) near("view right",o._SetPosition[2],-.2,0)
SlashCmdList.PAWGRESS("view owl 2") near("only zoom",o._SetPosition[3],0,0) SlashCmdList.PAWGRESS("view owl") near("view default",o._SetCamDistanceScale[1],1.45,0) SlashCmdList.PAWGRESS("view") SlashCmdList.PAWGRESS("view crab 1.2")