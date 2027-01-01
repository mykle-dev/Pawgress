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
local LV=cb P=ns.db.pets local w,c,C=PawgressWindow,PawgressCompanion,SlashCmdList.PAWGRESS local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local drv for _,f in ipairs(frames) do if f.scripts.OnUpdate and f.scripts.OnHide and f._SetFrameLevel and not f.key then drv=f end end is("driver",drv~=nil,true) is("quiet",drv.vis,false)
local function tick(t) for i=1,math.floor(t/.05+.5) do if drv.vis then drv.scripts.OnUpdate(drv,.05) end end end
ns.ShowGuest("turtle",60) local function key() local _,_,k=nil return c.name.txt end is("turtle out",key():match("Turtle")~=nil,true)
-- names
C("name Sir  Fluffy") is("name kept its case",P.turtle.nick,"Sir Fluffy") is("companion shows it",c.name.txt:match("Sir Fluffy")~=nil,true) is("card",w.cards.turtle.name.txt,"Sir Fluffy") is("full",ns.FullName("turtle"),"Sir Fluffy (Turtle)")
ns.SetName("boar","|cffff0000Red|r") is("no color codes",ns.NameOf("boar"):find("|"),nil) ns.SetName("boar","ÄÖÜäöüßéèñçøabc") is("12 whole letters",P.boar.nick,"ÄÖÜäöüßéèñçø") ns.SetName("boar","   ") is("empty removes",P.boar.nick,nil) is("back",ns.NameOf("boar"),"Boar")
C("name") is("no name: undone",P.turtle.nick,nil) C("name") C("name Bob") is("Bob",P.turtle.nick,"Bob")
-- petting
local U,D,G=c.scripts.OnMouseUp,c.scripts.OnMouseDown,c.scripts.OnDragStart
D(c) U(c,"LeftButton") is("petted",P.turtle.petted,1) is("moving",drv.vis,true) tick(.4) is("faces front",c.model._SetFacing[1]==.6,true) tick(1) is("over",drv.vis,false)
D(c) G(c) U(c,"LeftButton") is("a drag is no petting",P.turtle.petted,1) D(c) U(c,"LeftButton") is("again",P.turtle.petted,2)
-- celebration
LV("turtle",2,5) tick(.8) is("spins",c.model._SetFacing[1]>1,true) U(c,"LeftButton") tick(.3) is("petting doesn't cut it short",c.model._SetFacing[1]>1,true) is("still counted",P.turtle.petted,3) tick(2) is("ends",drv.vis,false) is("stands again",c.model._SetFacing[1],.6)
LV("turtle",25,5) tick(2) is("rank is longer",drv.vis,true) tick(1) is("done",drv.vis,false) LV("boar",2,5) tick(.5) is("waits for its pet",drv.vis,true) tick(1) is("gives up",drv.vis,false)
LV("turtle",3,5) tick(.3) ns.ShowGuest("crab",60) go(.5,{}) is("crab out",c.name.txt:match("Crab")~=nil,true) tick(.1) is("another pet ends it",drv.vis,false) ns.SetOption("celebrate",false) LV("crab",2,5) is("option off",drv.vis,false) ns.SetOption("celebrate",true) c.vis=false LV("crab",2,5) is("hidden companion",drv.vis,false) c.vis=true
c.scripts.OnEnter(c) w:Show()