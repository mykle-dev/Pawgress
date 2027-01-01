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
P=ns.db.pets local w,C=PawgressWindow,SlashCmdList.PAWGRESS local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local function fill() P=ns.db.pets for _,k in ipairs(ns.ORDER) do local p=P[k] p.level=60 p.rolls=7 p.total=99999 p.skills={[1]=2} p.skins={shiny=2} p.skin="shiny" p.fed=100 p.relearn=50 p.petted=4 p.nick="N"..k end ns.db.treats=9 ns.db.diary={x=1} ns.db.scale=1.7 ns.db.locked=true ns.db.sound=false ns.db.views.owl={2,0,0} ns.db.minimapAngle=33 end
local function gone(t) P=ns.db.pets local bad=0 for _,k in ipairs(ns.ORDER) do local p=P[k] if p.level~=1 or p.rolls~=0 or p.total~=0 or next(p.skills) or p.skins.shiny or p.skin~="normal" or p.fed or p.relearn or p.petted or p.nick~="N"..k or p.miss~=0 then bad=bad+1 end end is(t.." pets",bad,0) is(t.." treats",ns.db.treats,0) is(t.." diary",ns.db.diary.x,nil) is(t.." settings",ns.db.scale==1.7 and ns.db.locked and ns.db.sound==false and ns.db.views.owl[1]==2 and ns.db.minimapAngle==33,true) is(t.." saved",PawgressDB.pets==ns.db.pets,true) end
fill() C("testpoints") C("testdiary") C("look gold") C("testreset") C("testreset") gone("command") is("test modes off",next(ns.SkillsOf("boar")),nil) is("no preview rank",ns.Rank("boar"),nil)
fill() C("options") local page for _,f in ipairs(frames) do if f.wipe then page=f end end is("label",page.wipe.txt,"Reset all progress") local b=page.wipe b.scripts.OnClick(b) is("one click asks",b.txt,"Click again to delete it all") is("nothing lost",ns.db.pets.boar.level,60)
page.scripts.OnHide(page) page.scripts.OnShow(page) is("asks anew after closing",b.txt,"Reset all progress") b.scripts.OnClick(b) is("still there",ns.db.pets.boar.level,60) b.scripts.OnClick(b) gone("button") is("label back",b.txt,"Reset all progress")
go(400,{speed=7}) is("boar levels again",ns.db.pets.boar.total>2000,true) ns.LoadDB() is("reload keeps it",ns.db.pets.boar.total>2000,true) C("diary") C("") C("info")
w.cards.boar.scripts.OnMouseUp(w.cards.boar,"LeftButton") local tr for _,f in ipairs(frames) do if f.rename then tr=f end end if not tr then for _,f in ipairs(frames) do local v=rawget(f,"nameField") if v then tr=f end end end is("tree found",tr~=nil,true)
tr.rename.scripts.OnClick(tr.rename) is("field open",tr.nameField.vis,true) is("old name in it",tr.nameField.txt,"Nboar") tr.nameField.txt="Hogger" tr.nameField.scripts.OnEnterPressed(tr.nameField) is("renamed",ns.db.pets.boar.nick,"Hogger") is("shown",tr.name.txt,"Hogger") is("closed",tr.nameField.vis,false) tr.rename.scripts.OnClick(tr.rename) tr.nameField.txt="X" tr.nameField.scripts.OnEscapePressed(tr.nameField) is("escape keeps it",ns.db.pets.boar.nick,"Hogger")
