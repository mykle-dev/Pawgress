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
ns.OnLevelUp=nil local QE for _,f in ipairs(frames) do if f.scripts.OnEvent and f._RegisterEvent and f._RegisterEvent[1]=="MIRROR_TIMER_STOP" then QE=f end end
local function buff(k,id) for _,b in ipairs(ns.Buffs(k)) do if ns.SKILLS[k][b.index].id==id then return tostring(b.text) end end return "none" end
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
-- boar: rest
set("boar",20,{eager=3}) go(200,{speed=7}) L("boar",0,"no rest while walking") go(10,{}) L("boar",.24,"rested") near("about 100 yards",tonumber(buff("boar","eager")),100,2) go(5,{speed=7}) near("walked 35 off",tonumber(buff("boar","eager")),65,3) go(12,{speed=7}) L("boar",0,"used up") go(300,{}) eq("never above 1000",buff("boar","eager"),"1000")
go(10,{speed=11.2,mount=true}) eq("riding uses none",buff("boar","eager"),"1000") go(30,{speed=7}) go(20,{mount=true}) near("a standing horse charges none",tonumber(buff("boar","eager")),790,5)
local got=0 local old=ns.Chance ns.Chance=function(k,...) if k=="boar" and ns.Luck(k)>0 then got=got+1 end return old(k,...) end go(200,{speed=7}) ns.Chance=old near("rolls with luck",got,790,6)
-- wolf: long life
P.wolf.alive=0 set("wolf",20,{scent=5}) go(900,{speed=7}) near("15 minutes",ns.Luck("wolf"),.2,.002) go(1200,{}) near("full",ns.Luck("wolf"),.4,0) go(60,{speed=8.7,ghost=true}) near("kept while you run back",ns.Luck("wolf"),.4,0) eq("icon",buff("wolf","scent"),"100%") go(1,{}) near("starts over when alive",ns.Luck("wolf"),0,.001)
go(90,{taxi=true,speed=30}) near("flying counts as playing",ns.Luck("wolf"),.02,.001)
-- gryphon: saddlebags
P.gryphon.cargo=nil go(1,{}) set("gryphon",20,{lift=5}) L("gryphon",0,"empty bags") QE.scripts.OnEvent(QE,"QUEST_TURNED_IN",1,2,3) L("gryphon",.06,"one quest") eq("bags",buff("gryphon","lift"),"1/5") for q=1,7 do QE.scripts.OnEvent(QE,"QUEST_TURNED_IN",1,2,3) end L("gryphon",.30,"never above 5") go(60,{taxi=true,speed=30}) L("gryphon",.30,"whole flight") go(1,{}) L("gryphon",0,"delivered") go(5,{taxi=true,speed=30}) L("gryphon",0,"next flight is empty")
P.gryphon.cargo=3 go(1,{taxi=true,speed=30}) ns.LoadDB() eq("kept after logout",ns.db.pets.gryphon.cargo,3)
for _,c in ipairs{{"boar","eager",3},{"wolf","scent",5},{"gryphon","lift",5}} do local n=idx(c[1],c[2]) print(ns.SKILLS[c[1]][n].name..": "..ns.SkillText(c[1],n,c[3])) end
for _,v in ipairs{2,3,4} do for _,k in ipairs(ns.ORDER) do ns.db.pets[k].skills={[1]=2} end PawgressDB.skillTrees=v ns.LoadDB() local kept="" for _,k in ipairs(ns.ORDER) do if next(ns.db.pets[k].skills) then kept=kept..k.." " end end eq("from "..v.." kept",kept,"") ns.LoadDB() end

for _,k in ipairs(ns.ORDER) do ns.db.pets[k].skills={[1]=2} end PawgressDB.skillTrees=5 ns.LoadDB() near("0.9.9 keeps only the boar",(ns.db.pets.boar.skills[1]==2 and not next(ns.db.pets.wolf.skills) and not next(ns.db.pets.crab.skills)) and 1 or 0,1,0) ns.db.pets.owl.skills={[1]=1} ns.LoadDB() eq("only once",ns.db.pets.owl.skills[1],1)