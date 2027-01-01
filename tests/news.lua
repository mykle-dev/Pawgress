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
ns.OnLevelUp=cb local C=SlashCmdList.PAWGRESS local d=ns.db local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local T for _,f in ipairs(frames) do if rawget(f,"title") and rawget(f,"text") and rawget(f,"picture") and f.scripts.OnUpdate then T=f end end is("toast",T~=nil,true)
local lines local op=print local function see(f,...) T.vis=false lines=0 print=function(s) lines=lines+1 end f(...) print=op return (T.vis and "pop" or "-").." "..(lines>0 and "chat" or "-") end
is("defaults",tostring(d.popLevel)..tostring(d.chatLevel)..tostring(d.popRank)..tostring(d.popSkin)..tostring(d.popTreat)..tostring(d.chatTreat),"truetruetruetruetruetrue")
is("level",see(ns.OnLevelUp,"boar",7,5),"pop chat") d.allNews=nil d.popLevel=false ns.LoadDB() is("0.31.0 save: on",d.popLevel,true) d.popLevel=false ns.LoadDB() is("your own choice stays",d.popLevel,false) is("rank",see(ns.OnLevelUp,"boar",25,5),"pop chat") is("cursed",see(ns.OnLevelUp,"boar",7,5,1),"pop chat") is("shiny",see(ns.OnShiny,"boar","shiny",1),"pop chat") is("treat",see(ns.OnTreat,"boar"),"pop chat")
for _,e in ipairs{{"Level",function() ns.OnLevelUp("boar",8,5) end},{"Rank",function() ns.OnLevelUp("boar",50,5) end},{"Skin",function() ns.OnShiny("boar","prismatic",1) end},{"Treat",function() ns.OnTreat("boar") end}} do for _,o in ipairs{{true,true,"pop chat"},{true,false,"pop -"},{false,true,"- chat"},{false,false,"- -"}} do d["pop"..e[1]]=o[1] d["chat"..e[1]]=o[2] is(e[1].." "..o[3],see(e[2]),o[3]) end end
is("all off: cursed rank",see(ns.OnLevelUp,"boar",75,5,1),"- -") d.popSkin=true is("curse still shows at a rank",see(ns.OnLevelUp,"boar",75,5,1),"pop -") d.popSkin=false
for _,a in ipairs{"test","test milestone","test 25","test shiny","test treat","test cursed"} do is("/paw "..a.." always shows",see(C,a),"pop chat") end
C("options") local pg for _,f in ipairs(frames) do if rawget(f,"wipe") then pg=f end end local b=pg.checks.popLevel b.scripts.OnClick(b) is("click on",d.popLevel,true) is("ticked",b._SetChecked[1],true) b.scripts.OnClick(b) is("click off",d.popLevel,false) is("unticked",b._SetChecked[1],false)
local c=0 for _ in pairs(pg.checks) do c=c+1 end is("16 boxes",c,16) ns.LoadDB() is("kept after reload",d.chatRank,false) C("testreset") C("testreset") is("kept after a reset",ns.db.chatRank,false)
local a=ns.db.pets.boar ns.db.popLevel=false ns.db.chatLevel=false local r=math.random math.random=function(...) if ... then return r(...) end return 0 end local q=see(ns.AddRolls,"turtle",1) math.random=r is("still levels when silent",ns.db.pets.turtle.level,2)
