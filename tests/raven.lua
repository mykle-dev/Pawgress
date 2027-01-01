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
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end ns.OnLevelUp=nil ns.OnShiny=nil ns.OnTreat=nil
local w,c,C=PawgressWindow,PawgressCompanion,SlashCmdList.PAWGRESS local DAY="2026-12-31" local od=date date=function(f) if f=="%Y-%m-%d" then return DAY end return od(f) end
local ZONE="Elwynn" GetRealZoneText=function() return ZONE end local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end
local R=P.raven local function visit(a,z,sec,o) AREA=a ZONE=z or ZONE never(function() go(sec or 1,o or {speed=7}) end) end
R.visited={day="2020-01-01",places={},zones={},zoneCount=0} R.total=0 R.skills={} visit("Goldshire") near("first place",R.total,1,0) near("bar",1-math.exp(R.miss),1/3,1e-9) eq("raven comes out",c.name.txt:find("Raven")~=nil,true) visit("Goldshire",nil,9) near("standing there adds nothing",R.total,1,0) eq("back to the boar",c.name.txt:find("Boar")~=nil,true)
visit("Fargodeep Mine") near("second",R.total,2,0) visit("Goldshire") near("not twice a day",R.total,2,0) visit("") near("no name",R.total,2,0) AREA=nil visit(nil) near("hidden name",R.total,2,0)
local cargo,home=P.gryphon.cargo,P.owl.homework visit("Sentinel Hill","Westfall") near("third",R.total,3,0) eq("no cargo or homework",P.gryphon.cargo==cargo and P.owl.homework==home,true) near("zones",R.visited.zoneCount,2,0)
-- flight: counts, gryphon stays out
UnitOnTaxi=function() return true end visit("Moonbrook","Westfall",1,{speed=30}) near("flown over counts",R.total,4,0) eq("gryphon stays out",c.name.txt:find("Gryphon")~=nil,true) UnitOnTaxi=function() return false end visit("Moonbrook",nil,2) near("landing there is not new",R.total,4,0)
-- kept over a reload, new day
ns.LoadDB() P=ns.db.pets R=P.raven visit("Goldshire") near("still known after reload",R.total,4,0) DAY="2027-01-01" visit("Goldshire",nil,.2) near("new day",R.total,5,0) near("zones start over",R.visited.zoneCount,1,0)
-- skills
set("raven",60,{plumage=5,world=5}) R.visited={day="2020-01-01",places={},zones={},zoneCount=0} visit("A1","Z1") near("one zone",ns.Luck("raven"),.15+.06,1e-6) for i=2,5 do visit("A"..i,"Z"..i) end near("cap 4",ns.Luck("raven"),.15+.24,1e-6) set("raven",60,{plumage=5,world=5,atlas=2}) visit("A6","Z6") near("atlas",ns.Luck("raven"),.15+.36,1e-6)
set("raven",60,{far=5}) never(function() go(60,{speed=7}) end) local f=ns.Luck("raven") near("far and wide",f,.25*math.min(1,(60*7+7)/800),.01) never(function() go(120,{speed=7}) end) near("full",ns.Luck("raven"),.25,1e-6) visit("B1") near("starts over",ns.Luck("raven"),.25*7/800,.003) near("mole keeps its own",(function() set("mole",60,{crew=3}) return ns.Luck("mole") end)(),.24,.001)
set("raven",60,{wings=5}) for i=1,6 do visit("C"..i) end near("streak",ns.Luck("raven"),.25,1e-6) clock=clock+301 near("streak over",ns.Luck("raven"),0,1e-6)
set("raven",60,{errand=3}) near("no owl yet",ns.Luck("raven"),0,1e-6) QUEST=1 ns.Streak("owl",1) near("owl post",ns.Luck("raven"),.24,1e-6)
set("raven",60,{trinket=3}) R.total=9 local seen local oc=ns.Chance ns.Chance=function(k,l,t) if k=="raven" and ns.rolling then seen=t end return oc(k,l,t) end visit("D1") near("10th is lucky",seen,4,0) ns.Chance=oc
-- pages
C("") near("ten columns fit",w.cards.raven and 1 or 0,1,0) ns.OpenTree("raven") ns.RefreshTree() for i,n in ipairs(w.tree.nodes) do if n.vis~=false and ns.SKILLS.raven[i] then n.scripts.OnEnter(n) end end C("diary") w.diary.pets.raven.scripts.OnClick() print(w.diary.name.txt,w.diary.values[1].txt,w.diary.values[7].txt) C("info") C("feed") C("testdiary") C("testdiary")
for i,s in ipairs(ns.SKILLS.raven) do print(s.name..": "..ns.SkillText("raven",i,s.ranks or 1)) end
