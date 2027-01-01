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
    if (k=="SetBackdrop" or k=="SetBackdropColor" or k=="SetBackdropBorderColor") and template=="BackdropTemplate" then return function(self,...) self["_"..k]={...} end end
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
local c,w,C=PawgressCompanion,PawgressWindow,SlashCmdList.PAWGRESS local cbL,cbS=ns.OnLevelUp,ns.OnShiny for _,k in ipairs(ns.ORDER) do P[k].skins={} P[k].skin="normal" P[k].level=1 end go(1,{speed=7}) w:Show()
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
for _,t in ipairs{{1},{24},{25,"Bronze"},{49,"Bronze"},{50,"Silver"},{75,"Gold"},{99,"Gold"},{100,"Diamond"},{250,"Diamond"}} do P.boar.level=t[1] local r=ns.Rank("boar") eq("rank at "..t[1],r and r.name,t[2]) end
P.boar.level=25 go(1,{speed=7}) local b=w.cards.boar._SetBackdropBorderColor near("bronze frame",b[1],.8,1e-9) near("bronze plate",c.plate._SetBackdropBorderColor[1],.8,1e-9) near("others stay grey",w.cards.crab._SetBackdropBorderColor[1],.6,1e-9)
-- every preview
for _,n in ipairs{"shiny","prismatic","cursed"} do C("look "..n) local s=0 for _,k in ipairs(ns.ORDER) do if ns.Look(k)==n and w.cards[k].glow.vis and w.cards[k].star.vis then s=s+1 end end near(n.." on all",s,#ns.ORDER,0) near(n.." companion",c.glow.vis and 1 or 0,1,0) ns.OpenTree("mole") near(n.." tree",w.tree.glow.vis and 1 or 0,1,0) ns.CloseTree() C("look "..n) near(n.." off",(ns.Look("boar")==nil and not c.glow.vis) and 1 or 0,1,0) end
for _,n in ipairs{"bronze","silver","gold","diamond"} do C("look "..n) local s=0 for _,k in ipairs(ns.ORDER) do if ns.Rank(k).name:lower()==n then s=s+1 end end near(n.." on all",s,#ns.ORDER,0) c.scripts.OnEnter(c) C("look") near("look alone stops it",ns.Rank("crab") and 1 or 0,0,0) end
C("look rainbow") C("testshiny") eq("old command works",ns.Look("boar"),"shiny") C("testshiny") local s=0 for _,k in ipairs(ns.ORDER) do if next(P[k].skins) then s=s+1 end end near("previews save nothing",s,0,0)
-- colors change
ns.AddSkin("crab","prismatic") local g=w.cards.crab.glow go(1,{}) local r1=g._SetVertexColor[1] go(2,{}) near("rainbow moves",math.abs(g._SetVertexColor[1]-r1)>.05 and 1 or 0,1,0)
ns.AddSkin("owl","shiny") ns.AddSkin("owl","cursed") eq("new skin is worn",ns.Look("owl"),"cursed") ns.AddSkin("owl","shiny") eq("a repeat changes nothing",ns.Look("owl"),"cursed")
-- cursed only at 99%
local r=math.random local function force(miss,k) P[k].level=5 P[k].rolls=9 P[k].skins={} P[k].miss=miss math.random=function(...) if ... then return r(...) end return 0 end ns.AddRolls(k,1) math.random=r return P[k].skins.cursed or 0 end
near("98%: no curse",force(math.log(.02),"mole"),0,0) near("99.5%: cursed",force(math.log(.005),"mole"),1,0) near("leveled too",P.mole.level,6,0) local lv=0 ns.OnLevelUp=function(_,_,_,cu) if cu then lv=lv+1 end end P.mole.miss=math.log(.001) math.random=function(...) if ... then return r(...) end return 0 end ns.AddRolls("mole",1) math.random=r near("cursed again",(lv==1 and P.mole.skins.cursed==2) and 1 or 0,1,0) ns.OnLevelUp=cbL
-- 1 in 20
ns.OnShiny=nil local pr,N=0,20000 for i=1,N do P.crab.skins={} P.crab.level=60 math.random=function(...) if ... then return r(...) end return 0 end ns.AddRolls("crab",1) math.random=r if P.crab.skins.prismatic then pr=pr+1 end end near("one in twenty",pr/N,.05,.006) ns.OnShiny=cbS
cbS("crab","prismatic",2) for _,x in ipairs{"test","test 25","test 100","test shiny","test prismatic","test cursed"} do C(x) end

for _,k in ipairs(ns.ORDER) do P[k].skins={} end set("boar",25) P.boar.shinyMiss=math.log(.9) ns.OpenTree("boar") print(w.tree.stats.txt) near("tree shows the odds",w.tree.stats.txt:find("1 in 2,000,000",1,true) and w.tree.stats.txt:find("10.0%%") and 1 or 0,1,0) near("bronze panel",w.tree.side._SetBackdropBorderColor[1],.8,1e-9) set("boar",25,{shiny=5}) ns.RefreshTree() near("with the talent",w.tree.stats.txt:find("1 in 1,333,333",1,true) and 1 or 0,1,0) 

-- picker
P.boar.skins={} P.boar.skin="normal" ns.OpenTree("boar") local B=w.tree.skins local function click(i) B[i].scripts.OnEnter(B[i]) B[i].scripts.OnClick(B[i]) end
near("locked ones are grey",B[2].icon._SetDesaturated[1] and 1 or 0,1,0) click(2) eq("cannot wear what is not earned",ns.Look("boar"),nil) ns.AddSkin("boar","shiny") ns.AddSkin("boar","shiny") ns.AddSkin("boar","cursed") ns.RefreshTree() eq("count",tostring(B[2].count.txt),"2") click(2) eq("choose shiny",ns.Look("boar"),"shiny") click(4) eq("choose cursed",ns.Look("boar"),"cursed") click(1) eq("choose normal",ns.Look("boar"),nil) near("no glow",w.tree.glow.vis and 1 or 0,0,0) near("bronze wash",(w.tree.wash.vis and w.cards.boar.wash.vis) and 1 or 0,1,0) near("no wash without rank",w.cards.turtle.wash.vis and 1 or 0,P.turtle.level>=25 and 1 or 0,0) P.boar.level=5 go(1,{speed=7}) near("wash gone",(w.tree.wash.vis or c.wash.vis) and 1 or 0,0,0) P.boar.level=25 go(1,{speed=7}) near("companion wash",c.wash.vis and 1 or 0,1,0)
-- migration from 0.12.0
for _,m in ipairs{{true,nil,nil,"shiny"},{true,true,nil,"prismatic"},{nil,nil,true,"cursed"},{nil,nil,nil,"normal"}} do local p=ns.db.pets.wolf p.skins=nil p.skin=nil p.shiny,p.prismatic,p.cursed=m[1],m[2],m[3] ns.LoadDB() eq("migrated",ns.db.pets.wolf.skin,m[4]) end
-- tooltip of counting skills
set("owl",90,{field=5}) P.owl.notes=5 ns.OpenTree("owl") local lines={} rawset(GameTooltip,"AddLine",function(_,t) lines[#lines+1]=t end) local nd=w.tree.nodes[idx("owl","field")] nd.scripts.OnEnter(nd) local hit for _,l in ipairs(lines) do if l:find("Active now") then hit=l end end eq("notes tooltip",hit,"Active now: 5/5")
