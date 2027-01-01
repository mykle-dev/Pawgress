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
ns.OnLevelUp=nil local QE for _,f in ipairs(frames) do if f.scripts.OnEvent and f._RegisterEvent and f._RegisterEvent[1]=="MIRROR_TIMER_STOP" then QE=f end end local function ev(...) QE.scripts.OnEvent(QE,...) end
local function buff(k,id) for _,b in ipairs(ns.Buffs(k)) do if ns.SKILLS[k][b.index].id==id then return tostring(b.text) end end return "none" end
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
-- turtle
local sw={speed=4.7,swim=true} set("turtle",90,{dip=3}) go(2,sw) L("turtle",0,"surface") ev("MIRROR_TIMER_START","BREATH",180000,180000,-1,0,"") go(5,sw) ev("MIRROR_TIMER_START","BREATH",170000,180000,10,0,"") go(1,sw) L("turtle",0,"5 s dive is too short") ev("MIRROR_TIMER_START","BREATH",180000,180000,-1,0,"") go(12,sw) L("turtle",0,"still diving") ev("MIRROR_TIMER_START","BREATH",170000,180000,10,0,"") go(1,sw) L("turtle",.30,"up for air") print("timer",buff("turtle","dip")) go(61,sw) L("turtle",0,"a minute later") ev("MIRROR_TIMER_STOP","BREATH")
-- horse
RESTING=true set("horse",90,{fresh=5}) go(5,{}) L("horse",0,"in the city") RESTING=false go(1,{}) L("horse",.30,"left the city") print("timer",buff("horse","fresh")) go(301,{}) L("horse",0,"5 minutes later")
-- wolf
local Q=20 C_QuestLog={GetNumQuestLogEntries=function() return Q+5,Q end} set("wolf",90,{matter=3}) L("wolf",.15,"half a log") set("wolf",90,{matter=3,linger=3}) L("wolf",.24,"lingering soul")
-- crab, mole
AREA="Lake" go(1,{}) set("crab",90,{early=3}) L("crab",.30,"new spot") eq("left",buff("crab","early"),"10") local lucky=0 local old=ns.Chance ns.Chance=function(k,...) if ns.rolling and (k=="crab" or k=="mole") and ns.Luck(k)>0 then lucky=lucky+1 end return old(k,...) end
local function catch() IsFishingLoot=function() return true end ev("LOOT_OPENED") ev("LOOT_CLOSED") IsFishingLoot=function() return false end end
GetNumLootItems=function() return 1 end for n=1,14 do catch() end near("10 lucky catches",lucky,10,0) L("crab",0,"spot used up") AREA="River" go(1,{}) L("crab",.30,"next spot") AREA="Lake" go(1,{}) L("crab",0,"back too early") AREA="River" go(1900,{}) AREA="Lake" go(1,{}) L("crab",.30,"new after 30 minutes") set("crab",90,{early=3,bait=3}) eq("tasty bait",buff("crab","early"),"25")
set("mole",90,{early=3}) eq("dirt",buff("mole","early"),"3") ns.Chance=old
-- gryphon
local fly={taxi=true,speed=30} go(400,{}) set("gryphon",90,{first=3}) go(20,fly) L("gryphon",0,"first flight") go(1,{}) L("gryphon",.24,"landed: time to go on") print("timer",buff("gryphon","first")) go(200,{}) go(30,fly) L("gryphon",.24,"connecting flight") eq("no timer in flight",buff("gryphon","first"),"") go(400,fly) L("gryphon",.24,"whole flight") go(301,{}) L("gryphon",0,"too late") go(5,fly) L("gryphon",0,"new trip")
-- owl
go(1,{}) ns.StartOver("owl") set("owl",90,{lesson=3}) L("owl",0,"no homework") catch() catch() L("owl",.12,"two catches") eq("homework",buff("owl","lesson"),"2/5") for n=1,5 do catch() end L("owl",.30,"max 5") set("owl",90,{lesson=3,extra=3}) L("owl",.42,"7 with extra lessons") local used ns.Chance=function(k,...) if k=="owl" then used=ns.Luck(k) end return old(k,...) end ev("QUEST_TURNED_IN",1,2,3) near("quest used it",used,.42,.001) L("owl",0,"starts over") ns.Chance=old ev("QUEST_TURNED_IN",1,2,3) L("owl",0,"quests are no homework")
for _,c in ipairs{{"turtle","dip"},{"turtle","soak"},{"horse","fresh"},{"wolf","matter"},{"wolf","linger"},{"crab","early"},{"crab","bait"},{"mole","early"},{"gryphon","first"},{"owl","lesson"},{"owl","extra"}} do local n=idx(c[1],c[2]) print(ns.SKILLS[c[1]][n].name..": "..ns.SkillText(c[1],n,3)) end
