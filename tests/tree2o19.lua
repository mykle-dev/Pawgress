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


for i,f in ipairs(frames) do if f._RegisterEvent and f.scripts.OnEvent and f._RegisterEvent[1]=="MIRROR_TIMER_STOP" then EV=i end end assert(EV)
local P=ns.db.pets local cb=ns.OnLevelUp ns.OnLevelUp=nil
local function idx(k,id) for i,x in ipairs(ns.SKILLS[k]) do if x.id==id then return i end end error(id) end
local function set(k,l,s) local p=P[k] p.level=l p.rolls=0 p.miss=0 p.skills={} p.today=0 p.day=date("%Y-%m-%d") p.total=0 for id,r in pairs(s or {}) do p.skills[idx(k,id)]=r end end
local function L(k,want,name) near(name,ns.Luck(k),want,.004) end
set("boar",90,{hooves=5}) L("boar",.15,"always") set("boar",90,{road=30}) L("boar",.6,"endless") set("boar",44,{hide=5}) L("boar",.2,"level 44: 4 steps x5%")
AREA="A" go(1,{}) set("boar",90,{nose=5}) L("boar",0,"first area is not new") AREA="B" go(1,{}) L("boar",.25,"new area") go(61,{}) L("boar",0,"runs out after 60s") AREA="A" go(1,{}) L("boar",0,"back to a known area") AREA="C" go(1,{}) set("boar",90,{nose=5,trail=3}) go(100,{}) L("boar",.25,"longer with Fresh Trail") go(30,{}) L("boar",0,"then over")
set("boar",90,{legs=5}) L("boar",0,"no horse yet") go(2,{speed=11.2,mount=true}) L("boar",.25,"after the horse") go(301,{}) L("boar",0,"5 minutes later")
set("boar",90,{march=5,breath=3}) go(70,{speed=7}) L("boar",.25,"march") go(6,{}) L("boar",.25,"longer break ok") go(5,{}) L("boar",0,"break too long")
go(400,{speed=7}) go(5,{}) set("boar",90,{eager=3,wander=3}) L("boar",.24+.12,"combo counts one") go(20,{speed=7}) set("boar",90,{wander=3,hooves=5}) L("boar",.15,"combo ignores always") GROUP=false set("wolf",90,{lone=5,pack=5}) L("wolf",.2,"solo only") GROUP=true L("wolf",.2,"group only") GROUP=false
set("wolf",10,{scent=5}) P.wolf.alive=1800 L("wolf",.4,"long life") P.wolf.alive=0 L("wolf",0,"just died")
set("turtle",90,{tide=5}) P.turtle.total=400 L("turtle",.5,"wave on") P.turtle.total=399 L("turtle",0,"wave off") P.turtle.skills[idx("turtle","spring")]=3 L("turtle",.5,"wave longer")
W.under=true W.swim=true set("turtle",90,{depth=5,pearls=3}) L("turtle",0,"surface: submerged but breathing") frames[EV].scripts.OnEvent(nil,"MIRROR_TIMER_START","BREATH",180000,180000,-1,0,"Breath") set("turtle",90,{depth=5,pearls=3}) L("turtle",.4,"boosted depth") W.under=nil W.swim=nil L("turtle",0,"out of the water")
set("gryphon",90,{flyer=5,first=3}) L("gryphon",0,"no landing yet") P.gryphon.today=10000 L("gryphon",.25,"frequent flyer")
RESTING=true set("crab",90,{harbor=5,wild=5}) L("crab",.3,"harbor") RESTING=false L("crab",.2,"wild") INDOORS=true set("mole",90,{lamp=5}) L("mole",.25,"lamp") INDOORS=false
set("horse",90,{gallop=5,oats=3,quick=3}) go(30,{speed=11.2,mount=true}) L("horse",.2,"half gallop, faster and boosted")
set("boar",90,{truffle=3,feast=3}) P.boar.total=70 near("lucky every 70th",ns.LuckyRoll("boar"),46,0) P.boar.total=100 near("not 100th",ns.LuckyRoll("boar"),1,0)
-- honest bar with a big mixed tree
local lev,M,bar=0,2500 for i=1,M do set("mole",60,{paws=5,lode=3,shaft=3,early=1}) for r=1,18 do if P.mole.level==60 then ns.AddRolls("mole",1) end end if P.mole.level>60 then lev=lev+1 else bar=ns.ShouldHave(P.mole) end end near("bar equals real share",lev/M,bar,.035)
-- screen
ns.OnLevelUp=cb local w=PawgressWindow w:Show()
for _,k in ipairs(ns.ORDER) do set(k,70) ns.OpenTree(k) local shown=0 for _,n in ipairs(w.tree.nodes) do if n.vis then shown=shown+1 end end near("nodes of "..k,shown,#ns.SKILLS[k],0)
 for round=1,60 do for i=1,#ns.SKILLS[k] do local n=w.tree.nodes[i] n.scripts.OnEnter(n) n.scripts.OnClick(n) end end near("all spent by clicking",ns.FreePoints(k),0,0) go(.3,{speed=7}) end
ns.CloseTree() set("boar",6,{hooves=3}) go(1,{speed=7}) local c=PawgressCompanion print(c.rolls.txt,c.luck.txt,c.points.txt) near("companion luck",c.luck.txt:find("+9%% luck") and 1 or 0,1,0)
set("boar",1) go(1,{speed=7}) print(c.luck.txt,"["..c.points.txt.."]") w.Tabs[2].scripts.OnClick()
