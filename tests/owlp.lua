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
ns.TrackPlace=function() end
local P=ns.db.pets local cb=ns.OnLevelUp ns.OnLevelUp=nil
local function idx(k,id) for i,x in ipairs(ns.SKILLS[k]) do if x.id==id then return i end end error(id) end
local function set(k,l,s) local p=P[k] p.level=l p.rolls=0 p.miss=0 p.skills={} p.today=0 p.day=date("%Y-%m-%d") p.total=0 for id,r in pairs(s or {}) do p.skills[idx(k,id)]=r end end
local function L(k,want,name) near(name,ns.Luck(k),want,.004) end
local Q=0 C_QuestLog=C_QuestLog or {} C_QuestLog.GetNumQuestLogEntries=function() return Q+7,Q end C_QuestLog.GetMaxNumQuestsCanAccept=function() return 0 end
local QE for _,f in ipairs(frames) do if f.scripts.OnEvent and f._RegisterEvent and f._RegisterEvent[1]=="MIRROR_TIMER_STOP" then QE=f end end assert(QE)
local function hand() QE.scripts.OnEvent(QE,"QUEST_TURNED_IN",1,2,3) end
local n=0 local function area() n=n+1 AREA="Z"..n go(1,{speed=7}) end
local function buff(id) for _,b in ipairs(ns.Buffs("owl")) do if ns.SKILLS.owl[b.index].id==id then return tostring(b.text) end end return "none" end
local function eq(name,a,b) near(name.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local cb=ns.OnLevelUp ns.OnLevelUp=nil
area() set("owl",90) P.owl.notes=nil area() eq("no note without the skill",P.owl.notes,nil)
set("owl",90,{field=5}) L("owl",0,"no notes") eq("no icon",buff("field"),"none") area() L("owl",.05,"one note") eq("counter",buff("field"),"1/5")
--
local shown=false for _,t in pairs(PawgressCompanion) do if type(t)=="table" and rawget(t,"txt") and tostring(t.txt):find("Owl") then shown=true end end eq("owl comes out for a note",shown,true)
AREA="Z1" go(1,{}) L("owl",.05,"known area gives none") for i=1,6 do area() end L("owl",.25,"full at 5") eq("counter full",buff("field"),"5/5")
set("owl",90,{field=5,journal=3}) for i=1,4 do area() end L("owl",.40,"journal: 8 notes") eq("counter 8",buff("field"),"8/8")
set("owl",90,{field=5}) L("owl",.25,"capped again without journal")
local used local old=ns.Chance ns.Chance=function(k,...) if k=="owl" and ns.rolling then used=ns.Luck(k) end return old(k,...) end hand() near("quest used the notes",used,.25,.001) L("owl",0,"notes gone") hand() near("next quest without",used,0,.001) ns.Chance=old
set("owl",90,{library=5}) Q=0 L("owl",0,"empty log") Q=10 L("owl",.0625,"10 of 40") eq("log icon",buff("library"),"10") Q=40 L("owl",.25,"full log") Q=60 L("owl",.25,"never above full") C_QuestLog.GetMaxNumQuestsCanAccept=function() return 20 end Q=10 L("owl",.125,"size from the game") C_QuestLog.GetMaxNumQuestsCanAccept=nil Q=20 L("owl",.125,"no size function")
local cq=C_QuestLog C_QuestLog=nil GetNumQuestLogEntries=function() return 9,4 end L("owl",.025,"old quest function") GetNumQuestLogEntries=nil L("owl",0,"no quest function") C_QuestLog=cq
for i,s in ipairs(ns.SKILLS.owl) do if s.id=="field" or s.id=="library" or s.id=="journal" then print(s.name..": "..ns.SkillText("owl",i,s.ranks)) end end
-- saved points: only the owl is refunded
P.owl.skills={[3]=2} P.boar.skills={[1]=3} P.turtle.skills={[1]=3} P.owl.level=9 P.owl.notes=3 PawgressDB.skillTrees=2 ns.LoadDB() eq("owl refunded",next(ns.db.pets.owl.skills),nil) eq("owl level kept",ns.db.pets.owl.level,9) eq("notes kept",ns.db.pets.owl.notes,3) eq("boar refunded",next(ns.db.pets.boar.skills),nil) eq("turtle refunded",next(ns.db.pets.turtle.skills),nil)
ns.db.pets.owl.skills={[3]=2} ns.LoadDB() eq("refund only once",ns.db.pets.owl.skills[3],2)
PawgressDB.skillTrees=nil ns.LoadDB() eq("old saves fully refunded",next(ns.db.pets.boar.skills),nil)
for i,s in ipairs(ns.SKILLS.crab) do if s.id=="harbor" or s.id=="wild" then print(s.name..": "..ns.SkillText("crab",i,5)) end end
