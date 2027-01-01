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
local C=SlashCmdList.PAWGRESS local w,c,d=PawgressWindow,PawgressCompanion,ns.db local P=d.pets local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end
local ev for _,f in ipairs(frames) do if f.scripts.OnEvent and f~=main then ev=f end end
local function fire(e,...) local a,n={...},select("#",...) never(function() ev.scripts.OnEvent(ev,e,(unpack or table.unpack)(a,1,n)) end) end
local function idx(k,id) for i,s in ipairs(ns.SKILLS[k]) do if s.name==id then return i end end error(id) end
local function rank(k,id,n) P[k].skills[idx(k,id)]=n end local function act(k,id) return ns.SkillActive(k,idx(k,id)) end
is("twelve",#ns.ORDER,12) is("rat second",ns.ORDER[2],"rat") is("whelp last",ns.ORDER[12],"whelp") is("old save: starts at 1",P.rat.level+P.whelp.level,2) is("old pet kept",P.boar.level>=3,true)
-- loot
local src local function loot(s) src=s LOOT=#s fire("LOOT_READY") fire("LOOT_OPENED") fire("LOOT_CLOSED") LOOT=0 end
GetLootSourceInfo=function(s) return (unpack or table.unpack)(src[s]) end local function g(npc,n) return "Creature-0-1-0-0-"..npc.."-"..n end
loot{{g(5,"A"),1}} is("one",P.rat.total,1) is("comes out",(function() never(function() go(.3,{}) end) return c.model.key end)(),"rat") loot{{g(5,"A"),1}} is("same enemy",P.rat.total,1)
loot{{g(5,"B"),1,g(6,"C"),1},{g(6,"D"),1}} is("three at once",P.rat.total,4) is("two kinds",(rank("rat","Picky Eater",1) or act("rat","Picky Eater")),2)
loot{{"GameObject-0-1-0-0-5-X",1}} loot{{SECRET,1}} loot{} FISHING=true loot{{g(7,"E"),1}} FISHING=false is("nothing else counts",P.rat.total,4)
for i=1,10 do loot{{g(10+i,"K"..i),1}} end is("kinds cap",act("rat","Picky Eater"),5) is("streak full",(rank("rat","Sticky Paws",1) or act("rat","Sticky Paws")),1)
never(function() go(10,{speed=7}) end) is("goes away",c.model.key,"boar") loot{{g(5,"F"),1}} never(function() go(.3,{speed=7}) end) is("no pop-up within 5 min",c.model.key,"boar") clock=clock+301 loot{{g(5,"G"),1}} never(function() go(.3,{speed=7}) end) is("again after 5 min",c.model.key,"rat")
-- feast: seen through the real chance
P.rat.skills={} rank("rat","Big Feast",5) local seen={} local ch=ns.Chance ns.Chance=function(k,l,t) local v=ch(k,l,t) seen[#seen+1]=ns.Luck(k) return v end loot{{g(5,"H"),1}} loot{{g(5,"I"),1},{g(5,"J"),1}} near("alone",seen[1],0,1e-9) near("together",seen[2],.3,1e-9) near("both",seen[3],.3,1e-9)
-- cheese
P.rat.skills={} P.rat.crumbs=nil rank("rat","Cheese Stash",3) for i=1,25 do loot{{g(5,"L"..i),1}} end is("crumbs cap",P.rat.crumbs,20) is("not yet luck",act("rat","Cheese Stash"),0) local b=ns.Buffs("rat") is("crumbs shown grey",b[1].text==20 and b[1].active==false,true)
RESTING=true never(function() go(.5,{}) end) RESTING=false is("cheese",P.rat.cheese,20) is("crumbs gone",P.rat.crumbs,nil) near("luck",ns.Luck("rat"),.21,1e-9) for i=1,19 do loot{{g(5,"M"..i),1}} end is("one left",P.rat.cheese,1) loot{{g(5,"N"),1}} is("eaten",P.rat.cheese,nil) rank("rat","Bigger Larder",3) for i=1,40 do loot{{g(5,"O"..i),1}} end is("larder",P.rat.crumbs,35)
-- craft
seen={} local function craft(id,x) fire("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=id,quantity=x or 1,isEnchant=false}) end
rank("whelp","First Try",3) craft(1,5) is("one roll for five items",P.whelp.total,1) craft(1) craft(2) near("first",seen[1],.45,1e-9) near("again",seen[2],0,1e-9) near("other item",seen[3],.45,1e-9) never(function() go(.3,{}) end) is("whelp out",c.model.key,"whelp")
fire("TRADE_SKILL_ITEM_CRAFTED_RESULT",{itemID=3,isEnchant=true}) fire("TRADE_SKILL_ITEM_CRAFTED_RESULT") is("enchants don't count",P.whelp.total,3) craft(SECRET) is("hidden item still rolls",P.whelp.total,4) near("but is no first",seen[4],0,1e-9)
rank("whelp","Recipe Book",5) is("two recipes",act("whelp","Recipe Book"),2) local od=date date=function(f,...) if f=="%Y-%m-%d" then return "2031-01-01" end return od(f,...) end is("new day",act("whelp","Recipe Book"),0) date=od
P.whelp.skills={} rank("whelp","Fresh Materials",5) local m=P.mole.total src={{"GameObject-0-1-0-0-9-Q",1}} LOOT=1 fire("UNIT_SPELLCAST_SUCCEEDED","player","x",2575) fire("LOOT_READY") fire("LOOT_CLOSED") LOOT=0 is("mole rolled",P.mole.total,m+1) is("supply",act("whelp","Fresh Materials"),1) seen={} craft(1) near("used",seen[1],.15,1e-9) is("gone",act("whelp","Fresh Materials"),0) is("cargo: only the catch and the node",P.gryphon.cargo,2)
-- every skill has a text, an icon, fitting parents and an own place
for _,k in ipairs{"rat","whelp"} do local at={} local pts=0 for i,s in ipairs(ns.SKILLS[k]) do local t=ns.SkillText(k,i,1) assert(#t>10 and not t:find("nil")) assert(s.kind=="always" or s.kind=="extend" or s.kind=="boost" or s.icon,s.name) local p=s.column..","..s.row assert(not at[p],p) at[p]=true assert(s.row==1 or #s.parents>0) for _,x in ipairs(s.parents) do assert(ns.SKILLS[k][x].row<s.row,s.name) end pts=pts+(s.ranks or 0) end is(k.." ranks",pts>=50 and pts<=57,true) end
-- can everything be learned in a normal way?
for _,k in ipairs{"rat","whelp"} do P[k].skills={} P[k].level=130 local again=true while again do again=false for i=1,#ns.SKILLS[k] do if ns.SKILLS[k][i].kind~="endless" and ns.SpendPoint(k,i) then again=true end end end local full=true for i,s in ipairs(ns.SKILLS[k]) do if s.ranks and P[k].skills[i]~=s.ranks then full=false end end is(k.." tree fills",full,true) C("") ns.OpenTree(k) never(function() go(.5,{}) end) end
-- window
is("width",w._SetSize[1],978) is("height",w._SetSize[2],538) local xs={} for i,k in ipairs(ns.ORDER) do local p=w.cards[k]._SetPoint xs[i]=p[2]..","..p[3] end is("first row",xs[6],"808,-8") is("second row",xs[7],"8,-230") is("last",xs[12],"808,-230")
C("info") C("diary") C("milestones") C("testdiary") C("testdiary") is("summary",w.stats.goals.value.txt:match("/ 51")~=nil,true)
C("testreset") C("testreset") is("reset",P~=ns.db.pets and ns.db.pets.rat.total,0)