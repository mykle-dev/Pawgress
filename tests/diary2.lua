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
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end ns.OnLevelUp=nil ns.OnShiny=nil
local w,C=PawgressWindow,SlashCmdList.PAWGRESS local DAY="2026-12-31" local od=date date=function(f) if f=="%Y-%m-%d" then return DAY end return od(f) end
for _,k in ipairs(ns.ORDER) do P[k].diary=nil end ns.LoadDB() P=ns.db.pets eq("since",P.owl.diary.since,DAY)
local r=math.random local function force(k,win) math.random=function(...) if ... then return r(...) end return win and 0 or .999999 end local real=ns.PETS[k].shiny ns.PETS[k].shiny=win=="shiny" and 1 or 1e15 
 if win==true then math.random=function(...) if ... then return r(...) end return .00001 end end ns.AddRolls(k,1) ns.PETS[k].shiny=real math.random=r end
w:Show() w.Tabs[2].scripts.OnClick() eq("tab opens",w.diary.vis and not w.grid.vis and not w.info.vis and not w.options.vis and not w.tree.vis,true)
C("diary") w.diary.pets.boar.scripts.OnClick() local V=w.diary.values eq("empty",V[2].txt,"|cff999999No level-up yet|r") print(w.diary.moments.txt)
-- levels
set("boar",1) P.boar.skills={} for i=1,99 do force("boar") end force("boar",true) local d=P.boar.diary eq("level",P.boar.level,2) near("share",d.lucky.share,1-(1-1/850)^100,1e-6) near("rolls",d.lucky.rolls,100,0) eq("both records at first",d.lucky==d.unlucky,true)
force("boar",true) eq("luckier",d.lucky.level,3) eq("unlucky stays",d.unlucky.level,2) near("today",d.best.levels,2,0) DAY="2027-01-01" for i=1,5000 do force("boar") end force("boar",true) eq("unluckier",d.unlucky.level,4) near("best day stays",d.best.levels,2,0) eq("its day",d.best.day,"2026-12-31") force("boar",true) force("boar",true) near("new best day",d.best.levels,3,0) eq("new day",d.best.day,DAY)
ns.RefreshDiary() for i=1,7 do print(i,V[i].txt) end
-- moments: first level, 10, ranks, 150
P.boar.skins={} for _,l in ipairs{9,10,24,49,74,99,100,149,150} do P.boar.level=l P.boar.miss=0 force("boar",true) end local s="" for _,m in ipairs(d.moments) do s=s..m.level.." " end eq("moments",s,"2 4 10 25 50 75 100 150 ")
ns.AddSkin("boar","shiny") ns.AddSkin("boar","shiny") P.boar.level=30 P.boar.miss=math.log(.001) force("boar",true) eq("curse noted",d.moments[#d.moments].kind,"cursed") ns.RefreshDiary() print(w.diary.moments.txt) eq("newest first",w.diary.moments.txt:find("cursed")<w.diary.moments.txt:find("shiny"),true)
-- kept over a reload, previews write nothing
local n=#d.moments C("test") C("test 25") C("test shiny") C("test cursed") C("look gold") C("look gold") near("previews are not noted",#P.boar.diary.moments,n,0) ns.LoadDB() near("kept on reload",#ns.db.pets.boar.diary.moments,n,0) eq("start kept",ns.db.pets.boar.diary.since,"2026-12-31")
for i=1,150 do ns.DiarySkin("owl","shiny",i) end near("at most 100",#ns.db.pets.owl.diary.moments,100,0) eq("oldest go first",ns.db.pets.owl.diary.moments[1].count,51)
for _,k in ipairs(ns.ORDER) do w.diary.pets[k].scripts.OnEnter() w.diary.pets[k].scripts.OnClick() eq("switch to "..k,w.diary.name.txt:find(ns.PETS[k].name,1,true)==1,true) end near("gold edge",w.diary.pets.owl.edge and 1 or 0,1,0)
w.Tabs[1].scripts.OnClick() eq("back to pets",w.grid.vis and not w.diary.vis,true) w.Tabs[4].scripts.OnClick() eq("info",w.info.vis and not w.diary.vis,true) go(1,{speed=7}) C("help")
