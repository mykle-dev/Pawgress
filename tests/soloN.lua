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
local cb=ns.OnLevelUp ns.OnLevelUp=nil
local EV={} for _,f in ipairs(frames) do if f.scripts.OnEvent and f._RegisterEvent then EV[#EV+1]=f end end
local QE for _,f in ipairs(EV) do if f._RegisterEvent[1]=="MIRROR_TIMER_STOP" then QE=f end end assert(QE) local function ev(...) QE.scripts.OnEvent(QE,...) end
local function buff(k,id) for _,b in ipairs(ns.Buffs(k)) do if ns.SKILLS[k][b.index].id==id then return tostring(b.text) end end return "none" end
local function eq(name,a,b) near(name.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local W0={speed=0}
-- pack mates
go(700,{}) set("boar",90,{pack=3}) L("boar",0,"alone") go(1,{speed=7}) L("boar",0,"boar itself does not count")
go(2,{speed=11.2,mount=true}) set("boar",90,{pack=3}) L("boar",.09,"one other pet") eq("counter",buff("boar","pack"),"1/3") go(2,{speed=4.7,swim=true}) go(2,{speed=8.7,ghost=true}) L("boar",.27,"three") ns.Streak("crab",1) L("boar",.27,"never above three") eq("counter full",buff("boar","pack"),"3/3") go(595,{}) go(10,{}) L("boar",0,"over after 10 minutes")
-- long haul
set("horse",90,{convoy=3}) L("horse",0,"nothing yet") P.horse.today=4999 L("horse",0,"4999") P.horse.today=5000 L("horse",.09,"5000") P.horse.today=16000 L("horse",.27,"max 3") eq("haul counter",buff("horse","convoy"),"3/3") P.horse.day="2000-01-01" L("horse",0,"new day")
-- long search
ev("UNIT_SPELLCAST_SUCCEEDED","player","x",2575) ns.StartOver("mole") set("mole",90,{crew=3}) L("mole",0,"at the node") go(50,{speed=7}) local half=ns.Luck("mole") near("about 350 yards",half,.24*.35,.006) go(50,{speed=11.2,mount=true}) near("riding counts",ns.Luck("mole")>half+.1 and 1 or 0,1,0) go(60,{speed=11.2,mount=true}) L("mole",.24,"full at 1000") eq("search icon",buff("mole","crew"),"100%")
ns.StartOver("mole") go(20,{taxi=true,speed=30}) L("mole",0,"flying does not count")
-- new horizons
local n=0 local function area(w) n=n+1 AREA="F"..n go(1,w) end local fly={taxi=true,speed=30}
area({}) set("gryphon",90,{form=3}) area({}) L("gryphon",0,"areas on foot") area(fly) L("gryphon",.06,"first area in flight") eq("sky counter",buff("gryphon","form"),"1/4") AREA="F1" go(1,fly) L("gryphon",.06,"known area") for i=1,5 do area(fly) end L("gryphon",.24,"max 4") go(1,{}) L("gryphon",0,"landed") go(1,fly) L("gryphon",0,"next flight starts over")
-- worldly wisdom
ns.StartOver("owl") set("owl",90,{group=3}) L("owl",0,"nobody") go(2,{speed=7}) go(2,{speed=11.2,mount=true}) L("owl",.12,"boar and horse") eq("wisdom counter",buff("owl","group"),"2/4") go(2,{speed=4.7,swim=true}) ns.Streak("crab",1) ns.Streak("mole",1) L("owl",.24,"max 4") local used local old=ns.Chance ns.Chance=function(k,...) if k=="owl" and ns.rolling then used=ns.Luck(k) end return old(k,...) end ev("QUEST_TURNED_IN",1,2,3) near("quest used it",used,.24,.001) L("owl",0,"starts over") ns.Chance=old
for _,k in ipairs{"boar","horse","mole","gryphon","owl"} do for i,s in ipairs(ns.SKILLS[k]) do if ({crowd=1,ridden=1,travel=1,flyover=1,helpers=1})[s.kind] then print(s.name..": "..ns.SkillText(k,i,3)) end end end
