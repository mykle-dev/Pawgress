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
local w,C=PawgressWindow,SlashCmdList.PAWGRESS local DAY,NOW="2026-12-30",1000 local od=date date=function(f) if f=="%Y-%m-%d" then return DAY end return od(f) end time=function() NOW=NOW+1 return NOW end
for _,k in ipairs(ns.ORDER) do P[k].diary=nil P[k].skills={} P[k].skins={} P[k].fed=nil P[k].relearn=nil set(k,1) end ns.db.diary={best={levels=99,day=DAY}} ns.LoadDB() P=ns.db.pets eq("reset clears shared days",ns.db.diary.best,nil)
local r=math.random local function force(k,win) math.random=function(...) if ... then return r(...) end return win and .00001 or .999999 end local s=ns.PETS[k].shiny ns.PETS[k].shiny=1e15 ns.AddRolls(k,1) ns.PETS[k].shiny=s math.random=r end
w:Show() C("diary") local g=w.diary local V=g.values g.pets.all.scripts.OnEnter() g.pets.all.scripts.OnClick() print(g.name.txt,g.since.txt,g.verdict.txt) for i=1,7 do print(i,V[i].txt) end
-- two pets, two days
force("boar") force("boar") force("boar",true) force("turtle",true) near("shared day",ns.db.diary.dayLevels,2,0) DAY="2026-12-31" force("turtle") force("turtle",true) force("boar",true) force("boar",true) near("shared best",ns.db.diary.best.levels,3,0) eq("its day",ns.db.diary.best.day,DAY) near("boar day rolls",P.boar.diary.dayRolls,2,0) near("boar best",P.boar.diary.best.levels,2,0) near("dry",P.boar.diary.dry.rolls,3,0)
ns.AddSkin("turtle","shiny") ns.AddSkin("boar","prismatic") ns.db.treats=3 ns.Feed("boar") ns.Feed("boar") ns.Feed("turtle") C("testtreats") ns.Feed("boar") C("testtreats") near("eaten, tests not",P.boar.diary.eaten,2,0)
ns.RefreshDiary() print(g.name.txt,g.verdict.txt) for i=1,7 do print(i,V[i].txt) end print(g.moments.txt) local m=g.moments.txt eq("newest of all first",m:find("Boar: ")<m:find("Turtle: ") and m:find("prismatic")<m:find("shiny"),true) near("eaten together",tonumber(V[6].txt),3,0) near("too few to tell... 5",g.verdict.txt:find("Luckier") and 1 or 0,1,0)
g.pets.boar.scripts.OnClick() print(V[1].txt,V[4].txt,V[6].txt,g.verdict.txt) near("3 are too few",g.verdict.txt:find("3 so far") and 1 or 0,1,0) near("no prefix",V[2].txt:find("Boar") and 1 or 0,0,0)
-- old 0.21.0 diaries: no times, no shared days
ns.db.diary=nil P.boar.diary={since="2026-12-29",moments={{day="2026-12-29",level=2,kind="level"},{day="2026-12-31",level=10,kind="level"}},unlucky={level=4,rolls=77,share=.9,day="2026-12-29"},lucky={level=4,rolls=77,share=.9,day="2026-12-29"},day=DAY,dayLevels=1} ns.LoadDB() P=ns.db.pets near("dry from before",P.boar.diary.dry.rolls,77,0) g.pets.all.scripts.OnClick() force("boar") near("rolls on an old day",P.boar.diary.dayRolls,1,0) g.pets.boar.scripts.OnClick() print(V[1].txt)
-- real rolls: average luck is 50% for slow and quick pets, percentiles even
local function play(k,n,lv,bonus) P[k].diary=nil for i=1,n do P[k].level=lv P[k].rolls=0 P[k].miss=0 local l0=P[k].diary and P[k].diary.luck and P[k].diary.luck.levels or 0 repeat ns.AddRolls(k,1) P[k].level=P[k].level>lv and P[k].level or lv until P[k].diary.luck and P[k].diary.luck.levels>l0 end return P[k].diary.luck end
P.crab.skills={} P.mole.skills={} local a=play("crab",6000,1) near("crab level 1 average",a.sum/a.levels,.5,.015) a=play("mole",1500,40) near("mole level 40 average",a.sum/a.levels,.5,.03) local total=0 for i=1,10 do total=total+a.columns[i] end near("columns add up",total,1500,.01) for i=1,10 do near("column "..i,a.columns[i]/150,1,.35) end
g.pets.mole.scripts.OnClick() print(g.verdict.txt) a=P.crab.diary.luck total=0 for i=1,10 do total=total+a.columns[i] near("quick column "..i,a.columns[i]/600,1,.15) end near("quick columns add up",total,6000,.01) near("line height",g.chart.average and 1 or 0,1,0) 
local function verdict(n,s) P.owl.miss=0 P.owl.diary.luck={levels=n,sum=n*s,columns={n,0,0,0,0,0,0,0,0,0}} g.pets.owl.scripts.OnClick() return tonumber(g.verdict.txt:match("|c%x%x%x%x%x%x%x%x(%d+)%%")) end
near("average",verdict(20,.5),50,0) near("lucky",verdict(12,.5-1/12),84,1) near("unlucky",verdict(12,.5+1/12),16,1) near("cap",verdict(500,.1),99,0) near("cap low",verdict(500,.9),1,0) eq("nil with 4",verdict(4,.1),nil)

local L={} GameTooltip.AddLine=function(s,x) L[#L+1]=tostring(x) end local function hover(i) L={} g.chart.areas[i].scripts.OnEnter(g.chart.areas[i]) return L end
P.owl.diary.luck={levels=14,sum=7,columns={1,0,2.5,1.04,0,3,0,2.46,3,1}} g.pets.owl.scripts.OnClick() print(table.concat(hover(3),"\n"))
eq("range",hover(1)[1],"Bar at 0-10%") eq("one",L[2],"1 level-up, average 1.4") eq("last",hover(10)[1],"Bar at 90-100%") eq("empty",hover(2)[2],"0 level-ups, average 1.4") eq("rounded",hover(3)[2],"2.5 level-ups, average 1.4") eq("rounded to one",hover(4)[2],"1 level-up, average 1.4")
P.owl.diary.luck=nil g.pets.owl.scripts.OnClick() eq("without level-ups",hover(5)[2],"0 level-ups, average 0") near("ten areas",#g.chart.areas,10,0)
