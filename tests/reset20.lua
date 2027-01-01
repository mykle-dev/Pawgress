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
local w=PawgressWindow local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
ns.OnLevelUp=nil ns.OnShiny=nil
for _,k in ipairs(ns.ORDER) do P[k].relearn=nil P[k].usedFreeReset=nil end
set("crab",12) local R=w.tree.reset w:Show() ns.OpenTree("crab") P.crab.skills={} ns.RefreshTree() eq("off without skills",R._SetEnabled[1],false) R.scripts.OnClick(R) eq("empty reset keeps the free one",P.crab.usedFreeReset,nil)
local function learn() for i=1,3 do for j=1,#ns.SKILLS.crab do if ns.CanSpend("crab",j) then ns.SpendPoint("crab",j) break end end end ns.RefreshTree() end
learn() eq("on with skills",R._SetEnabled[1],true) eq("text",R.txt,"Reset skills (free)") R.scripts.OnEnter(R) R.scripts.OnClick(R) eq("one click is enough",ns.SpentPoints("crab"),0) eq("free",P.crab.relearn,nil) eq("used up",P.crab.usedFreeReset,true) eq("others keep theirs",P.boar.usedFreeReset,nil)
learn() eq("text",R.txt,"Reset skills (-25% luck)") local before=ns.Luck("crab") R.scripts.OnClick(R) eq("asks first",R.txt,"Click again to reset") eq("nothing lost",ns.SpentPoints("crab"),3) R.scripts.OnLeave(R) eq("leaving cancels",R.txt,"Reset skills (-25% luck)") R.scripts.OnClick(R) eq("asks again",ns.SpentPoints("crab"),3) R.scripts.OnClick(R) eq("reset",ns.SpentPoints("crab"),0) eq("points back",ns.FreePoints("crab"),6)
local want=4 near("one level",P.crab.relearn,want,0) near("luck",ns.Luck("crab"),-.25,1e-9) near("chance",ns.Chance("crab",12)/(1/(2*1.05^11)),.75,1e-9)
go(1,{}) print(w.tree.stats.txt) print(w.cards.crab.luck.txt) eq("card shows it",w.cards.crab.luck.txt,"|cffff5050-25% luck (4 left)|r") eq("tree shows it",w.tree.stats.txt:find("Relearning: 4 catches left",1,true)~=nil,true) w.cards.crab.scripts.OnEnter(w.cards.crab)
-- it runs out by rolls, each with less luck, and shinies do not care
local shiny=ns.ShinyChance("crab") P.crab.miss=0 local r=math.random math.random=function(...) if ... then return r(...) end return .999999 end for i=1,want do ns.AddRolls("crab",1) end math.random=r eq("over after "..want,P.crab.relearn,nil) near("every one of them counted",P.crab.miss,want*math.log(1-.75/(2*1.05^11)),1e-9) near("luck back",ns.Luck("crab"),0,1e-9) near("shiny odds same",ns.ShinyChance("crab"),shiny,0)
-- again while relearning: does not stack
learn() ns.ResetSkills("crab") ns.AddRolls("crab",0) learn() ns.ResetSkills("crab") near("does not add up",P.crab.relearn,want,0)
-- survives a level-up and a reload
P.crab.level=13 ns.LoadDB() near("kept on reload",ns.db.pets.crab.relearn,want,0)
-- test mode costs nothing
P.crab.relearn=nil ns.ToggleTestMode() learn() ns.RefreshTree() eq("test mode is free",R.txt,"Reset skills (free)") R.scripts.OnClick(R) eq("no cost",P.crab.relearn,nil) ns.ToggleTestMode()
for _,k in ipairs(ns.ORDER) do P[k].level=2 P[k].usedFreeReset=true print("cost at level 2",k,ns.ResetCost(k),ns.PETS[k].unit) P[k].level=10 print("cost at level 10",k,ns.ResetCost(k)) end
