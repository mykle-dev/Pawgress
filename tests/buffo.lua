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

local function ev(...) frames[EV].scripts.OnEvent(nil,...) end
W.swim=true W.under=true set("turtle",90,{depth=1}) L("turtle",0,"surface") ev("MIRROR_TIMER_START","BREATH",180000,180000,-1,0,"") L("turtle",.05,"diving") ev("MIRROR_TIMER_START","BREATH",90000,180000,10,0,"") L("turtle",0,"breath refilling at the surface") ev("MIRROR_TIMER_START","BREATH",90000,180000,-1,0,"") ev("MIRROR_TIMER_START","EXHAUSTION",1,2,5,0,"") L("turtle",.05,"other bars ignored") ev("MIRROR_TIMER_STOP","BREATH") L("turtle",0,"bar gone")
ev("MIRROR_TIMER_START","BREATH",180000,180000,-1,0,"") W.swim=nil W.under=nil L("turtle",0,"left the water") ev("MIRROR_TIMER_STOP","BREATH")
local function buff(k,id) for _,b in ipairs(ns.Buffs(k)) do if ns.SKILLS[k][b.index].id==id then return b end end end
local function B(k,id,active,text,name) local b=buff(k,id) near(name.." ["..tostring(b and b.text).."]",(b and b.active==active and tostring(b.text)==tostring(text)) and 1 or 0,1,0) end
set("turtle",90,{feet=5,tide=1,wave=1}) near("always is no buff",buff("turtle","feet") and 1 or 0,0,0)
P.turtle.total=0 B("turtle","tide",false,400,"tide starts in") P.turtle.total=399 B("turtle","tide",false,1,"one yard before") P.turtle.total=400 B("turtle","tide",true,100,"tide on, 100 left") P.turtle.total=499 B("turtle","tide",true,1,"last yard") P.turtle.total=500 B("turtle","tide",false,400,"starts over")
P.turtle.total=0 B("turtle","wave",false,50,"big wave in") P.turtle.total=49 B("turtle","wave",true,1,"next roll is lucky")
local seen P.turtle.total=49 local old=ns.LuckyRoll ns.LuckyRoll=function(k) seen=old(k) return seen end ns.AddRolls("turtle",1) near("and it was",seen,9,0) ns.AddRolls("turtle",1) near("the one after not",seen,1,0) ns.LuckyRoll=old
set("turtle",90,{tide=1}) local lo=ns.Luck local got={} for i=1,500 do local c=ns.Chance ns.Chance=function(...) got[i]=ns.Luck("turtle")>0 return c(...) end ns.AddRolls("turtle",1) ns.Chance=c end local n=0 for i=1,500 do if got[i] then n=n+1 end end near("exactly 100 of 500 rolls get the tide",n,100,0) near("the last 100",(got[401] and not got[400] and got[500]) and 1 or 0,1,0)
AREA="A" go(1,{}) AREA="B" go(1,{}) set("boar",90,{nose=1}) go(9,{}) local t=buff("boar","nose").text near("explore timer "..t,(t=="50s" or t=="51s") and 1 or 0,1,0) set("boar",90,{nose=1,trail=3}) print(buff("boar","nose").text)
go(1,{speed=11.2,mount=true}) set("boar",90,{legs=1}) go(10,{}) t=buff("boar","legs").text near("after timer "..t,(t=="4:50" or t=="4:51") and 1 or 0,1,0)
set("boar",90,{march=1}) go(5,{}) go(30,{speed=7}) B("boar","march",true,"50%","streak") 
set("wolf",9,{scent=1,lone=1}) P.wolf.alive=900 B("wolf","scent",true,"50%","half an hour is full") B("wolf","lone",true,"","no counter")
-- icons
local c=PawgressCompanion for _,k in ipairs(ns.ORDER) do set(k,90) for i,s in ipairs(ns.SKILLS[k]) do P[k].skills[i]=1 end ns.ShowGuest(k,3) go(1,{}) local vis=0 for _,b in ipairs(c.buffs) do if b.vis then vis=vis+1 b.scripts.OnEnter(b) b.scripts.OnLeave(b) end end near("icons of "..k,vis,#ns.Buffs(k),0) end
go(4,{speed=7}) set("boar",1) go(1,{speed=7}) local vis=0 for _,b in ipairs(c.buffs) do if b.vis then vis=vis+1 end end near("no skills, no icons",vis,0,0)
GetMirrorTimerInfo=function(i) if i==2 then return "BREATH",5000,180000,-1,0,"Breath" end return "UNKNOWN",0,0,0,0,"" end
W.swim=true set("turtle",90,{depth=1}) L("turtle",0,"before reload") ns.InitActivities() L("turtle",.05,"reload under water")
