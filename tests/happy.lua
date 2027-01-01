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
P=ns.db.pets local w,c,C=PawgressWindow,PawgressCompanion,SlashCmdList.PAWGRESS local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local NOW=1800000000 time=function(t) return t and os.time(t) or NOW end for _,k in ipairs(ns.ORDER) do P[k].skills={} P[k].fed=nil P[k].relearn=nil end
local function click() c.scripts.OnMouseDown(c) c.scripts.OnMouseUp(c,"LeftButton") end local function icon() for _,b in ipairs(c.buffs) do if b.vis and b.happy then return b end end end
is("no icon",icon(),nil) is("none",ns.Luck("turtle"),0) click() near("5%",ns.Luck("turtle"),.05,1e-9) is("only this pet",ns.Luck("boar"),0) is("icon at once",icon() and icon().text.txt,"60s") is("heart",icon().icon._SetTexture[1],6013777) icon().scripts.OnEnter(icon())
NOW=NOW+30 click() is("not extended",ns.HappyLeft("turtle"),30) near("not doubled",ns.Luck("turtle"),.05,1e-9) is("counted",P.turtle.petted,2)
NOW=NOW+30 is("over",ns.Luck("turtle"),0) click() is("no new luck yet",ns.Luck("turtle"),0) is("icon gone",icon(),nil) is("wait",ns.HappyAgain("turtle"),540) c.scripts.OnEnter(c) ns.LoadDB() is("reload doesn't help",ns.HappyAgain("turtle"),540)
NOW=NOW+539 click() is("one second early",ns.Luck("turtle"),0) NOW=NOW+1 click() near("again after 10 min",ns.Luck("turtle"),.05,1e-9) is("five clicks",P.turtle.petted,5) is("two with luck",P.turtle.happyTimes,2)
for i=1,200 do click() end is("fast clicks don't count",P.turtle.happyTimes,2) P.turtle.petted=5 NOW=NOW-5000 is("clock set back",ns.Luck("turtle"),0) click() near("works",ns.Luck("turtle"),.05,1e-9)
P.turtle.level=40 near("in the real chance",ns.Chance("turtle",40)*55*1.07^39,1.05,1e-6) P.turtle.fed=100 near("with a treat",ns.Luck("turtle"),1.05,1e-9)
P.boar.petted=1 C("diary") local pg for _,f in ipairs(frames) do if rawget(f,"values") and rawget(f,"moments") then pg=f end end is("page",pg~=nil,true) ns.ShowDiary("turtle") is("diary",pg.values[7].txt,"6 times") ns.ShowDiary("boar") is("one",pg.values[7].txt,"1 time") ns.ShowDiary("owl") is("none",pg.values[7].txt,"0 times") ns.ShowDiary("all") is("all",pg.values[7].txt,"7 times") is("total still there",pg.values[8].txt:match("gained")~=nil,true)
C("testdiary") is("test data",pg.values[7].txt~="7 times",true) C("testdiary") C("testreset") C("testreset") is("reset",ns.Luck("turtle"),0) is("ready again",ns.HappyAgain("turtle"),nil) C("info")