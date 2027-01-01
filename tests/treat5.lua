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
local w,c,C=PawgressWindow,PawgressCompanion,SlashCmdList.PAWGRESS for _,k in ipairs(ns.ORDER) do P[k].skills={} P[k].relearn=nil P[k].fed=nil end
local db=ns.db eq("none at first",db.treats,0) eq("cannot feed",ns.Feed("boar"),false) C("feed") w:Show() ns.OpenTree("turtle") local b=w.tree.treat eq("greyed",b.icon._SetDesaturated[1],true) b.scripts.OnEnter(b) b.scripts.OnClick(b) eq("still nothing",P.turtle.fed,nil)
local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end
-- finding
local cb=ns.OnTreat local n=0 ns.OnTreat=function() n=n+1 end math.random=function(...) if ... then return r(...) end return 0 end ns.AddRolls("mole",1) math.random=r near("found",db.treats,1,0) near("told once",n,1,0)
db.treats=0 n=0 local N=60000 for i=1,N do P.mole.level=90 ns.AddRolls("mole",1) end near("one in 50",n/N,.02,.002) near("all counted",db.treats,n,0) ns.OnTreat=cb
-- feeding
db.treats=3 set("turtle",20) P.turtle.skills={} local l0=ns.Luck("turtle") ns.RefreshTree() eq("count",tostring(b.count.txt),"3") b.scripts.OnClick(b) near("one less",db.treats,2,0) near("lasts",P.turtle.fed,3000,0) near("double luck",ns.Luck("turtle")-l0,1,1e-9) near("chance doubled",ns.Chance("turtle",20)*55*1.07^19,2+l0,1e-6) near("others unchanged",ns.Luck("boar"),0,.0001) b.scripts.OnClick(b) near("longer",P.turtle.fed,6000,0) near("not more",ns.Luck("turtle")-l0,1,1e-9) b.scripts.OnEnter(b)
local shiny=ns.ShinyChance("turtle") near("no shiny bonus",shiny*40000,1,1e-9)
P.turtle.miss=0 never(function() ns.AddRolls("turtle",10) end) near("counts down",P.turtle.fed,5990,0) near("the rolls had it",P.turtle.miss,10*math.log(1-(2+l0)/(55*1.07^19)),1e-6) near("other pets don't use it up",(function() never(function() ns.AddRolls("boar",50) end) return P.turtle.fed end)(),5990,0)
P.turtle.fed=1 never(function() ns.AddRolls("turtle",1) end) eq("over",P.turtle.fed,nil)
-- with a reset at the same time, both icons
P.boar.fed=nil P.boar.relearn=700 db.treats=1 never(function() go(1,{speed=7}) end) C("feed") near("both",ns.Luck("boar"),.75,1e-9) never(function() go(1,{speed=7}) end) eq("order",c.buffs[1].debuff and c.buffs[2].treat and not c.buffs[2].red.vis,true) print(c.buffs[1].text.txt,c.buffs[2].text.txt,w.cards.boar.luck.txt) c.buffs[2].scripts.OnEnter(c.buffs[2]) w.cards.boar.scripts.OnEnter(w.cards.boar)
P.boar.relearn=nil P.boar.fed=nil never(function() go(1,{speed=7}) end) eq("icons gone",c.buffs[1].vis,false) eq("treats in the top line",tostring(w.stats.treats.value.txt),tostring(ns.Treats()))
db.treats=4 P.owl.fed=2 ns.LoadDB() near("treats kept",ns.db.treats,4,0) near("meal kept",ns.db.pets.owl.fed,2,0)
-- test mode
C("testtreats") near("test treats",ns.Treats(),10,0) C("feed") near("test meal",ns.FedLeft("boar"),4000,0) near("shows",ns.Luck("boar"),1,.0001) eq("not saved",ns.db.treats==4 and P.boar.fed==nil,true) P.boar.miss=0 set("boar",30) P.boar.skills={} never(function() ns.AddRolls("boar",1) end) near("real roll without it",1-math.exp(P.boar.miss),1/(850*1.05^29),1e-9) near("counts down in test",ns.FedLeft("boar"),3999,0) C("testtreats") near("real ones back",ns.Treats(),4,0) eq("meal gone",ns.FedLeft("boar"),nil) C("test treat") near("preview gives nothing",ns.db.treats,4,0)

-- icon and companion button
eq("fallback icon",ns.TREAT_ICON,"Interface\\Icons\\Ability_Hunter_BeastTraining")
local cb2=c.treat local function tick() never(function() go(1,{speed=7}) end) end db=ns.db P=db.pets for _,k in ipairs(ns.ORDER) do P[k].fed=nil end
db.treats=0 tick() eq("grey 0 without treats",cb2.vis~=false and cb2.icon._SetDesaturated[1]==true and tostring(cb2.count.txt)=="0",true) math.random=function(...) if ... then return r(...) end return 0 end ns.TreatRoll("boar") math.random=r eq("there once found",cb2.vis~=false and db.treats==1,true) 
db.treats=2 tick() eq("count on companion",tostring(cb2.count.txt),"2") local key=cb2.petOf() cb2.scripts.OnEnter(cb2) local e0=P[key].diary.eaten or 0 cb2.scripts.OnClick(cb2) near("one fed",db.treats,1,0) eq("shown pet fed",(P[key].fed or 0)>0,true) near("diary counts",P[key].diary.eaten,e0+1,0) near("icon below at once",c.buffs[1].treat and 1 or 0,1,0) cb2.scripts.OnClick(cb2) eq("stays after the last",cb2.vis~=false and tostring(cb2.count.txt)=="0",true) near("none left",db.treats,0,0) cb2.scripts.OnClick(cb2) near("not below zero",db.treats,0,0)
C("testtreats") eq("test treats show",tostring(cb2.count.txt),"10") C("testtreats") eq("and go",tostring(cb2.count.txt),"0")
ns.OpenTree("owl") db.treats=1 ns.RefreshTree() w.tree.treat.scripts.OnClick(w.tree.treat) eq("tree feeds its own pet",(P.owl.fed or 0)>0,true)

local L={} local ol,od=GameTooltip.AddLine,GameTooltip.AddDoubleLine GameTooltip.AddLine=function(s,a,...) L[#L+1]=tostring(a) end GameTooltip.AddDoubleLine=function(s,a,b2) L[#L+1]=a..": "..b2 end
ns.db.treats=2 for _,b in ipairs{c.treat,w.tree.treat} do L={} b.scripts.OnEnter(b) local s=table.concat(L,"\n") print(s) near("all pets listed",select(2,s:gsub("1 in ","")),#ns.ORDER,0) near("boar",s:find("Boar: 1 in 20,000 yards",1,true) and 1 or 0,1,0) near("owl",s:find("1 in 20 quests",1,true) and 1 or 0,1,0) end
ns.db.treats=0 L={} w.tree.treat.scripts.OnEnter(w.tree.treat) near("no click hint without treats",table.concat(L):find("Click") and 1 or 0,0,0)

L={} c.treat.scripts.OnEnter(c.treat) near("chances on the companion at 0",select(2,table.concat(L):gsub("1 in ","")),#ns.ORDER,0) eq("says 0",L[1],"Treats: 0")
