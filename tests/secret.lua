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
local C=SlashCmdList.PAWGRESS local w,c=PawgressWindow,PawgressCompanion local d=ns.db P=d.pets local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end local function got(id) never(function() go(1.5,{}) end) return d.milestones[id]~=nil end
local function click() c.scripts.OnMouseDown(c) c.scripts.OnMouseUp(c,"LeftButton") end
go(1.2,{}) C("milestones") local pg=w.milestones local row={} for _,x in ipairs(pg.rows) do row[x.milestone.id]=x end
is("hidden",row.mini.name.txt..row.mini.text.txt..row.mini.reward.txt..row.mini.progress.txt,"???A secret.") is("question mark",row.mini.icon._SetTexture[1]:match("QuestionMark")~=nil,true) is("count",pg.secrets.txt,"Secrets  |cffffffff0 / 8|r") is("not in main count",pg.count.txt:match("/ 43")~=nil,true)
local lines={} local al=GameTooltip.AddLine rawset(GameTooltip,"AddLine",function(_,t) lines[#lines+1]=t end) row.mini.scripts.OnEnter(row.mini) rawset(GameTooltip,"AddLine",nil) is("tooltip keeps it",table.concat(lines," "):find("yourself"),nil) row.mini.scripts.OnClick() is("no reward yet",d.title,nil)
-- names
C("name Thrallo") is("close",got("mini"),false) C("name thrall") is("own name, small letters",got("mini"),true) is("shown now",row.mini.name.txt,"Mini-Me") is("one found",pg.secrets.txt,"Secrets  |cffffffff1 / 8|r") row.mini.scripts.OnClick() is("title",w.title,"Pawgress - Self-Absorbed")
ns.SetName("owl","Bob") is("one Bob",got("twins"),false) ns.SetName("crab","BOB") is("two Bobs",got("twins"),true)
-- asleep
go(2,{speed=7}) go(30,{}) click() is("awake",got("sleep"),false) go(2,{speed=7}) never(function() go(50,{}) end) is("lies down",c.model.anim,100) click() is("wakes up",c.model.anim,0) is("found",got("sleep"),true) never(function() go(10,{}) end) is("stays awake a while",c.model.anim,0)
-- clicks
for i=1,49 do clock=clock+1 click() end is("49",d.secrets.space,nil) clock=clock+30 click() is("50 but too slow",d.secrets.space,nil) for i=1,60 do clock=clock+1.3 click() end is("slow clicking",d.secrets.space,nil) clock=clock+70 for i=1,30 do clock=clock+.3 click() end never(function() ns.ShowGuest("crab",60) go(.5,{}) end) for i=1,30 do clock=clock+.3 click() end is("two pets don't add up",d.secrets.space,nil) for i=1,20 do clock=clock+.3 click() end is("50 quick ones",d.secrets.space,true) is("reached",got("space"),true)
-- idle
local function wait(s) go(.1,{}) for i=1,s do clock=clock+1 main.scripts.OnUpdate(main,1) end end never(function() go(2,{speed=7}) wait(890) end) is("not yet",d.secrets.idle,nil) never(function() go(2,{speed=7}) wait(890) end) is("moving starts over",d.secrets.idle,nil) never(function() wait(20) end) is("15 minutes",got("idle"),true) is("all found",pg.secrets.txt,"Secrets  |cffffffff5 / 8|r")
-- photo finish: a level for each of two pets; out of time; the same pet twice
local function level(k) math.random=function(...) if ... then return r(...) end return 0 end local p=P[k] local a=p.level local keep=ns.ShinyChance ns.ShinyChance=function() return 0 end ns.AddRolls(k,1) ns.ShinyChance=keep math.random=r assert(p.level==a+1) end
clock=clock+100 level("owl") level("owl") is("same pet",d.secrets.photo,nil) clock=clock+11 level("mole") is("11 seconds",d.secrets.photo,nil) clock=clock+9 level("frog") is("9 seconds",d.secrets.photo,true) is("reached",got("photo"),true)
-- full house
d.secrets.full=nil clock=clock+400 local function out(k) never(function() ns.ShowGuest(k,2) go(.3,{}) end) end out("crab") out("mole") out("owl") is("four with the walker",d.secrets.full,nil) clock=clock+301 out("raven") out("frog") is("too slow",d.secrets.full,nil) out("crab") out("mole") out("turtle") is("five",d.secrets.full,true) is("reached",got("full"),true) P.boar.diary.lucky={share=.005,level=3,rolls=2,day="x"} is("lucky level",got("lucky"),true) is("all eight",pg.secrets.txt,"Secrets  |cffffffff8 / 8|r")
UnitName=function() return SECRET end d.milestones.mini=nil is("hidden name: no error",got("mini"),false) UnitName=function() return "Thrall" end
local o=print print=function() end C("testreset") C("testreset") print=o is("reset",ns.db.secrets,nil) ns.LoadDB() C("testmilestones") is("test shows all",pg.secrets.txt,"Secrets  |cffffffff8 / 8|r") is("names shown",row.idle.name.txt,"Professional Idler")