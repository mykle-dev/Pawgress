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
local made={} local cf=CreateFrame CreateFrame=function(...) local f=cf(...) made[#made+1]=f return f end ns.db.point=nil ns.InitUI()
local c,w,m,C,db=PawgressCompanion,PawgressWindow,PawgressMinimapButton,SlashCmdList.PAWGRESS,ns.db
local function eq(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local ev for _,f in ipairs(made) do if f.scripts.OnEvent then ev=f end end
local function combat(on) COMBAT=on ev.scripts.OnEvent(ev,on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED") end
-- defaults
eq("defaults",db.shown and db.sound and db.minimap and not db.locked and not db.hideInCombat,true) eq("button shown",m.vis,true) eq("companion shown",c.vis,true)
-- minimap button
w:Hide() m.scripts.OnClick(m,"LeftButton") eq("click opens",w.vis,true) eq("on the pets",w.grid.vis and not w.options.vis,true) m.scripts.OnClick(m,"LeftButton") eq("click closes",w.vis,false)
m.scripts.OnClick(m,"RightButton") eq("right-click: options",w.vis and w.options.vis and not w.grid.vis and not w.info.vis and not w.tree.vis,true) m.scripts.OnEnter(m) m.scripts.OnLeave(m)
for _,t in ipairs{{600,400,0},{500,500,90},{400,400,180},{500,300,270}} do CURSOR={t[1],t[2]} m.scripts.OnDragStart(m) m.scripts.OnUpdate(m) m.scripts.OnDragStop(m) near("angle",db.minimapAngle,t[3],1e-6) local p=m._SetPoint near("radius",math.sqrt(p[4]^2+p[5]^2),75,1e-6) end eq("drag ended",m.scripts.OnUpdate,nil)
GetMinimapShape=function() return "SQUARE" end CURSOR={600,500} m.scripts.OnDragStart(m) m.scripts.OnUpdate(m) m.scripts.OnDragStop(m) near("square corner",m._SetPoint[4],70.0,6) GetMinimapShape=nil
-- tabs
w.Tabs[1].scripts.OnClick() eq("pets tab",w.grid.vis and not w.options.vis and not w.info.vis,true) w.Tabs[4].scripts.OnClick() eq("info tab",w.info.vis and not w.options.vis and not w.grid.vis,true) w.Tabs[5].scripts.OnClick() eq("options tab",w.options.vis and not w.info.vis,true)
-- checkboxes
local O=w.options for n,k in pairs(O.checks) do local was=db[n] and true or false eq(n.." box",k._SetChecked[1],was) k.scripts.OnClick(k) eq(n.." toggled",db[n],not was) eq(n.." box after",k._SetChecked[1],not was) k.scripts.OnClick(k) eq(n.." back",db[n] and true or false,was) end
O.checks.minimap.scripts.OnClick() eq("button hidden",m.vis,false) C("minimap") eq("back by command",m.vis,true) eq("box follows",O.checks.minimap._SetChecked[1],true)
-- combat
combat(true) eq("stays without the option",c.vis,true) O.checks.hideInCombat.scripts.OnClick() eq("hides at once",c.vis,false) combat(false) eq("back after combat",c.vis,true) combat(true) eq("gone in combat",c.vis,false) local before=P.boar.total go(5,{speed=7}) eq("still levels while hidden",P.boar.total>before,true) combat(false) C("companion") eq("hidden",c.vis,false) combat(true) combat(false) eq("combat does not bring it back",c.vis,false) C("companion") eq("shown again",c.vis,true) db.hideInCombat=false
-- size keeps its place
db.point={"CENTER","CENTER",200,-100} db.scale=1 O.larger.scripts.OnClick() near("larger",db.scale,1.1,1e-9) near("same spot",db.point[3]*db.scale,200,1e-6) for i=1,40 do O.larger.scripts.OnClick() end near("largest",db.scale,3,0) near("still there",db.point[4]*db.scale,-100,1e-6) for i=1,60 do O.smaller.scripts.OnClick() end near("smallest",db.scale,.5,0) print(O.size.txt) O.reset.scripts.OnClick() eq("reset",db.point==nil and db.scale==1,true) print(O.size.txt) C("scale 1.5") near("command",db.scale,1.5,0)
local lines={} local op=print print=function(...) lines[#lines+1]=table.concat({...}," ") end C("help") print=op for _,l in ipairs(lines) do print(l) end local all=table.concat(lines," ") eq("no test commands in help",all:find("test")==nil and all:find("look")==nil and all:find("model")==nil,true)
C("test") C("testpoints") eq("test commands still work",ns.IsTestMode() and true or false,true) C("testpoints") C("options") eq("/paw options",w.options.vis,true)
for _,f in ipairs(made) do if f.vis==nil then error("x") end end COMBAT=true db.hideInCombat=true ns.InitUI() eq("reload in combat",PawgressCompanion.vis,false)
