JUMPHOOK=nil JumpOrAscendStart=function() end hooksecurefunc=function(n,f) assert(n=="JumpOrAscendStart") JUMPHOOK=f end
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
IsFalling=function() return FALL or false end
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
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end ns.OnLevelUp=nil ns.OnShiny=nil ns.OnTreat=nil ns.TrackPlace=function() end
local w,c,C=PawgressWindow,PawgressCompanion,SlashCmdList.PAWGRESS local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end
local F=P.frog F.skills={} F.total=0 eq("hooked",JUMPHOOK~=nil,true)
local function step(sec,o) never(function() go(sec,o or {speed=7}) end) end local function jump(air) JUMPHOOK() step(.1) FALL=true step(air or .7) FALL=false step(.1) end
step(1) jump() near("one jump",F.total,1,0) eq("one jump: boar stays",c.name.txt:find("Boar")~=nil,true) jump() jump() near("three",F.total,3,0) eq("frog comes out",c.name.txt:find("Frog")~=nil,true) step(4) eq("and goes",c.name.txt:find("Boar")~=nil,true)
FALL=true step(1) FALL=false step(.2) near("a fall without the key",F.total,3,0) JUMPHOOK() step(1) FALL=true step(1) FALL=false step(.2) near("key long before a fall",F.total,3,0)
JUMPHOOK() FALL=true step(.2) for i=1,20 do JUMPHOOK() step(.05) end FALL=false step(.1) near("hammering in the air is one jump",F.total,4,0) step(1) near("nothing left over",F.total,4,0)
JUMPHOOK() FALL=true step(.05) FALL=false step(.05) JUMPHOOK() FALL=true step(.05) FALL=false step(.05) near("quick jumps both count",F.total,6,0)
local sw=IsSwimming IsSwimming=function() return true end JUMPHOOK() FALL=true step(.3) FALL=false step(.1) IsSwimming=sw near("not from the water",F.total,6,0)
UnitOnTaxi=function() return true end JUMPHOOK() FALL=true step(.3) FALL=false step(.1) UnitOnTaxi=function() return false end near("not on a flight",F.total,6,0)
local fa=IsFalling IsFalling=function() return "SECRET" end issecretvalue=function(v) return v=="SECRET" end JUMPHOOK() step(.5) IsFalling=fa issecretvalue=nil step(.6) near("hidden by the game: no error, no count",F.total,6,0)
-- skills
set("frog",60,{run=5}) step(.2,{speed=7}) near("moving",ns.Luck("frog"),.25,1e-6) set("frog",60,{run=5,stride=3}) near("long legs",ns.Luck("frog"),.4,1e-6) W.speed=0 near("standing",ns.Luck("frog"),0,1e-6) W.speed=7
set("frog",60,{hop=5}) step(9) for i=1,10 do jump() end near("rhythm",ns.Luck("frog"),.25,1e-6) step(4) near("broken",ns.Luck("frog"),0,1e-6)
set("frog",60,{pads=3}) AREA="Pond 77" step(.3) near("new area",ns.Luck("frog"),.24,1e-6) for i=1,20 do jump() end near("20 jumps later",ns.Luck("frog"),0,1e-6) set("frog",60,{pads=3,pond=3}) near("bigger pond",ns.Luck("frog"),.24,1e-6)
set("frog",60,{leap=3}) F.total=99 local seen local oc=ns.Chance ns.Chance=function(k,l,t) if k=="frog" and ns.rolling then seen=t end return oc(k,l,t) end jump() near("100th",seen,31,0) ns.Chance=oc set("frog",60,{wet=3}) ns.Streak("turtle",1) near("wet",ns.Luck("frog"),.24,1e-6)
C("") ns.OpenTree("frog") ns.RefreshTree() for i,n in ipairs(w.tree.nodes) do if n.vis~=false and ns.SKILLS.frog[i] then n.scripts.OnEnter(n) end end C("diary") w.diary.pets.frog.scripts.OnClick() C("info") C("testdiary") w.diary.pets.frog.scripts.OnClick() print(w.diary.name.txt,w.diary.values[7].txt) C("testdiary")
for i,s in ipairs(ns.SKILLS.frog) do print(s.name..": "..ns.SkillText("frog",i,s.ranks or 1)) end
