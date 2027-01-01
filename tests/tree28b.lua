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
PawgressDB={pets={boar={level=9,rolls=40,yards=5000,skills={[1]=5,[2]=3}}},last="turtle"}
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


local P=ns.db.pets local cb=ns.OnLevelUp ns.OnLevelUp=nil
near("old points refunded",ns.SpentPoints("boar"),0,0) near("level kept",P.boar.level,10,0)
local allowed={streak=1,group=1,solo=1,daily=1,late=1,underwater=1,indoors=1,resting=1,away=1,explore=1,after=1,start=1,wave=1,level=1,combo=1,boost=1,extend=1,lucky=1,endless=1,always=1} allowed.notes=true allowed.quests=true allowed.shiny=true for _,k in ipairs{"crowd","helpers","ridden","travel","flyover","surfaced","departed","spot","connect","homework","rested","alive","cargo","zones","moving","recipes","firsttry","supplies","kinds","feast","stash"} do allowed[k]=true end
local function set(k,l,s) local p=P[k] p.level=l p.rolls=0 p.miss=0 p.skills={} p.today=0 p.total=0 for id,r in pairs(s or {}) do local ok for i,x in ipairs(ns.SKILLS[k]) do if x.id==id then p.skills[i]=r ok=1 end end assert(ok,id) end end
local shapes={}
for nr,k in ipairs(ns.ORDER) do local L=ns.SKILLS[k] local fixed,ends,spots,shape=0,0,{},""
 for i,s in ipairs(L) do assert(allowed[s.kind],s.kind) assert(s.icon or s.kind=="always") local sp=s.column..","..s.row assert(not spots[sp],k..sp) spots[sp]=1 shape=shape..sp..";"
  for _,p in ipairs(s.parents) do assert(L[p].row<s.row,k..s.id) shape=shape..p.."," end assert(#s.parents>0 or s.row==1)
  if s.kind=="extend" then assert(L[s.target][s.field],s.id) elseif s.kind=="boost" then assert(L[s.target].per) end
  if s.ranks then fixed=fixed+s.ranks else ends=ends+1 end end
 assert(ends==1) assert(not shapes[shape],"same shape") shapes[shape]=1
 -- spending at random must never get stuck
 if nr%2==1 then local stuck=0 for try=1,60 do set(k,1) for l=1,75 do P[k].level=l*2 local c={} for i=1,#L do if ns.CanSpend(k,i) then c[#c+1]=i end end if #c==0 then stuck=stuck+1 break end ns.SpendPoint(k,c[math.random(#c)]) end end
 near(k.." never stuck to level 150 ("..#L.." skills, "..fixed.." points + endless)",stuck,0,0) end end
set("boar",50) for i=1,#ns.SKILLS.boar do assert(ns.SkillText("boar",i,1)) end
for _,k in ipairs(ns.ORDER) do for i,s in ipairs(ns.SKILLS[k]) do print(k,s.name,ns.SkillText(k,i,s.ranks or 1)) end end
