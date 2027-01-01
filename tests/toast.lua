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
local C=SlashCmdList.PAWGRESS local d=ns.db local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local t for _,f in ipairs(frames) do if f._SetFrameStrata and f._SetFrameStrata[1]=="DIALOG" and f.head then t=f end end
local function shot() local c=t._SetBackdropBorderColor return t.head.txt end local function up(s) for i=1,math.floor(s*20+.5) do if t.vis then clock=clock+.05 t.scripts.OnUpdate(t,.05) end end end
go(1,{speed=7}) C("test 5") is("level",t.head.txt,"New level") is("pet model",t.model.key,"boar") is("model shown",t.model.vis and not t.picture.vis,true) is("runs",t.model.anim,ns.PETS.boar.anim) t.model.scripts.OnModelLoaded(t.model) near("more room than in the overview",t.model._SetCamDistanceScale and t.model._SetCamDistanceScale[1] or 0,ns.ViewOf("boar")[1]*1.3,1e-9) is("no glow",t.glow.vis,false) is("no badge",t.badge.vis,false)
is("starts higher",t._SetPoint[3],-130) is("starts clear",t._SetAlpha[1],0) up(.1) is("on its way",t._SetPoint[3]<-130 and t._SetPoint[3]>-160,true) up(.3) is("in place",t._SetPoint[3],-160) near("full",t._SetAlpha[1],1,1e-9) up(1) near("flash over",t.flash._SetAlpha[1],0,1e-9) up(2.2) is("still there",t.vis,true) up(2) is("gone",t.vis,false)
C("test 25") is("rank",t.head.txt,"New rank") is("rank color",t.head._SetTextColor[1],ns.RANKS[1].color[1]) is("rank glows",t.glow.vis,true)
C("test prismatic") is("skin",t.head.txt,"New skin") is("bigger",t._SetScale[1],1.25) up(.3) local a=t.glow._SetVertexColor[1] up(1) is("prismatic runs",t.glow._SetVertexColor[1]~=a,true) up(6) is("longer",t.vis,true) up(2) is("gone too",t.vis,false)
C("test cursed") is("cursed",t.head.txt,"Cursed") is("purple",t.head._SetTextColor[3],1)
C("test treat") is("treat badge",t.badge.vis and t.badge._SetTexture[1]==ns.TREAT_ICON,true) is("normal size",t._SetScale[1],1)
for _,m in ipairs(ns.MILESTONES) do t:Hide() ns.OnMilestone(m) assert(t.head.txt=="Milestone reached" and t.picture.vis and not t.model.vis and t.picture._SetTexture[1]==ns.MilestoneIcon(m) and t.glow.vis==(m.back==nil),m.id) assert(#m.name<=34) end is("all milestones",t.head.txt,"Milestone reached") up(20)
for _,k in ipairs(ns.ORDER) do t:Hide() ns.OnTreat(k) assert(t.model.key==k and t.model.vis and not t.picture.vis,k) up(.3) end is("all pets",t.model.key,"whelp")
d.popTreat=false up(20) ns.OnTreat("owl") is("off stays off",t.vis,false)
is("widest title fits two lines",math.ceil((#"Abcdefghijkl turned prismatic again!"+3)*6.5/234)<=2,true)
d.popTreat=true t:Hide() local sounds=0 ns.PlayNews=function() sounds=sounds+1 end local M=ns.MILESTONES
local function seen() local out,last={},nil for i=1,1200 do if not t.vis then break end if t.title.txt~=last then last=t.title.txt out[#out+1]=last end clock=clock+.05 t.scripts.OnUpdate(t,.05) end return out end
ns.OnTreat("owl") ns.OnMilestone(M[1]) ns.OnTreat("rat") is("first stays",t.title.txt,"Owl found a treat!") is("one sound so far",sounds,1) local from=clock local s=seen() is("all in order",table.concat(s,"|"),"Owl found a treat!|"..M[1].name.."!|Rat found a treat!") is("a sound each",sounds,3) near("shorter while waiting",clock-from,3+5+5,.3) is("done",t.vis,false)
ns.OnTreat("owl") up(4.5) ns.OnTreat("rat") up(.3) is("late one waits for the fade",t.title.txt,"Owl found a treat!") up(.4) is("then comes",t.title.txt,"Rat found a treat!") near("alone: full time",t.left,5,.4) seen()
ns.OnMilestone(M[1]) up(4.9) ns.OnTreat("rat") near("rare one still fades",t.left,1,.06) seen()
ns.OnTreat("owl") for i=1,30 do ns.OnMilestone(M[1+i%3]) end local c=sounds seen() is("not endless",sounds-c,10)
ns.OnTreat("owl") ns.OnTreat("rat") local op=print print=function() end C("test shiny") print=op is("a test shows at once",t.head.txt,"New skin") s=seen() is("waiting one still comes",s[#s],"Rat found a treat!")
ns.OnTreat("owl") ns.OnTreat("rat") print=function() end C("testreset") C("testreset") print=op is("reset empties the line",#seen(),1)