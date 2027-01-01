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
local c=PawgressCompanion local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
ns.OnLevelUp=nil ns.OnShiny=nil for _,k in ipairs(ns.ORDER) do P[k].relearn=nil end
local lines={} local op=print local function catch(f) lines={} print=function(...) lines[#lines+1]=table.concat({...}," ") end f() print=op for _,l in ipairs(lines) do print(l) end end
local r=math.random local function never(f) math.random=function(...) if ... then return r(...) end return .999999 end f() math.random=r end
set("boar",12) go(1,{speed=7}) local function vis() local n=0 for _,b in ipairs(c.buffs) do if b.vis then n=n+1 end end return n end
local plain=vis() eq("no debuff",c.buffs[1] and c.buffs[1].vis and c.buffs[1].debuff or false,false)
P.boar.relearn=5000 never(function() go(1,{speed=7}) end) local b=c.buffs[1] eq("one more icon",vis(),plain+1) eq("first icon",b.debuff,true) eq("red frame",b.red.vis,true) eq("bright",b.icon._SetAlpha[1],1) print(b.text.txt) local n1=P.boar.relearn never(function() go(3,{speed=7}) end) eq("counts down",P.boar.relearn<n1,true) print(b.text.txt) b.scripts.OnEnter(b)
P.boar.relearn=25799 never(function() go(1,{speed=0}) end) eq("short for large numbers",b.text.txt,"26k")
P.boar.relearn=3 catch(function() never(function() go(2,{speed=7}) end) end) eq("gone",P.boar.relearn,nil) eq("icon gone",vis(),plain) local said=0 for _,l in ipairs(lines) do if l:find("Boar has relearned") then said=said+1 end end near("said once",said,1,0)
-- with skill icons: the debuff comes first, and the frame does not stay on the reused icon
for i,s in ipairs(ns.SKILLS.boar) do P.boar.skills[i]=1 end never(function() go(1,{speed=7}) end) local many=vis() eq("skill icons",many>0,true) P.boar.relearn=50000 never(function() go(1,{speed=7}) end) eq("in front",c.buffs[1].debuff and vis()==many+1 and not c.buffs[2].debuff and not c.buffs[2].red.vis,true) P.boar.relearn=nil never(function() go(1,{speed=7}) end) eq("frame gone",vis()==many and not c.buffs[1].red.vis and c.buffs[1].debuff==nil,true) c.buffs[1].scripts.OnEnter(c.buffs[1])
-- the card, also when skills outweigh it
P.crab.relearn=1234 PawgressWindow:Show() go(1,{}) print(PawgressWindow.cards.crab.luck.txt)
P.boar.skills={} go(1,{speed=0}) local C,l0=SlashCmdList.PAWGRESS,ns.Luck("boar") C("test debuff") eq("preview shows",c.buffs[1].debuff and c.buffs[1].vis,true) eq("preview text",tostring(c.buffs[1].text.txt),"625") c.buffs[1].scripts.OnEnter(c.buffs[1]) eq("nothing changed",P.boar.relearn==nil and ns.Luck("boar")==l0,true) C("test debuff") eq("preview gone",vis(),0)
