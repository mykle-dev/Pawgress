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

PawgressDB = {
["last"] = "boar",
["point"] = {
"RIGHT",
"RIGHT",
-161.4999389648438,
198.7499237060547,
},
["scale"] = 1,
["welcomed"] = true,
["skillTrees"] = 6,
["shinyRolled"] = true,
["views"] = {
},
["shown"] = true,
["fromLevelOne"] = true,
["pets"] = {
["turtle"] = {
["level"] = 7,
["total"] = 1296,
["day"] = "2026-12-31",
["miss"] = -0.09008387566581903,
["today"] = 906,
["skills"] = {
3,
[14] = 3,
},
["rolls"] = 50,
},
["crab"] = {
["rolls"] = 0,
["miss"] = 0,
["level"] = 1,
["skills"] = {
},
["total"] = 0,
},
["owl"] = {
["rolls"] = 0,
["miss"] = 0,
["level"] = 1,
["skills"] = {
},
["total"] = 0,
},
["gryphon"] = {
["level"] = 2,
["total"] = 12233,
["day"] = "2026-12-31",
["miss"] = -0.256354696818179,
["today"] = 4135,
["skills"] = {
},
["rolls"] = 1538,
},
["mole"] = {
["rolls"] = 0,
["miss"] = 0,
["level"] = 1,
["skills"] = {
},
["total"] = 0,
},
["wolf"] = {
["total"] = 0,
["miss"] = 0,
["today"] = 0,
["day"] = "2026-12-31",
["rolls"] = 0,
["skills"] = {
},
["level"] = 1,
["alive"] = 411.1010134359822,
},
["horse"] = {
["level"] = 3,
["total"] = 2262,
["day"] = "2026-12-31",
["miss"] = -0.6402048874232649,
["today"] = 1098,
["skills"] = {
},
["rolls"] = 1000,
},
["boar"] = {
["level"] = 2,
["total"] = 1894,
["day"] = "2026-12-31",
["miss"] = -2.041633742891717,
["today"] = 992,
["skills"] = {
1,
},
["rolls"] = 1275,
},
},
["models"] = {
},
["sound"] = true,
["gryphonYards"] = true,
}

OLD={} for k,p in pairs(PawgressDB.pets) do OLD[k]={p.level,p.rolls,p.total} end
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
PawgressDB.scale=1.3 PawgressDB.minimapAngle=77 PawgressDB.sound=false PawgressDB.pets=nil ns.LoadDB() local db=ns.db for _,k in ipairs(ns.ORDER) do local p=db.pets[k] near(k.." fresh",(p.level==1 and p.rolls==0 and p.total==0 and not next(p.skills) and not next(p.skins) and p.miss==0 and not p.relearn and not p.usedFreeReset) and 1 or 0,1,0) end near("settings stay",(db.scale==1.3 and db.minimapAngle==77 and db.sound==false) and 1 or 0,1,0) go(3,{speed=7}) near("levels again",db.pets.boar.total>0 and 1 or 0,1,0)
