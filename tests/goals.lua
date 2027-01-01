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
UnitName=function(u) assert(u=="player") return "Thrall" end local C=SlashCmdList.PAWGRESS local w=PawgressWindow local d=ns.db P=d.pets local function is(n,a,b) near(n.." ["..tostring(a).."]",a==b and 1 or 0,1,0) end
local said={} local op=print local function quiet(f) said={} print=function(s) said[#said+1]=s end f() print=op return #said end
local ids={} local rewards={} for _,m in ipairs(ns.MILESTONES) do assert(not ids[m.id]) ids[m.id]=m assert(m.title or (m.look and #m.back==2),m.id) local r=ns.RewardText(m) assert(not rewards[r],r) rewards[r]=1 assert(ns.MilestoneIcon(m),m.id) assert(type(m.now())=="number") end is("51 goals",#ns.MILESTONES,51) for _,k in ipairs(ns.ORDER) do local has=false for _,m in ipairs(ns.MILESTONES) do has=has or m.icon==k end is("goal for "..k,has,true) end
for _,m in ipairs(ns.MILESTONES) do local len=#m.text+#ns.RewardText(m) is(m.id.." texts fit, "..len,len<=70,true) end is("new player: none",next(d.milestones or {}),nil)
-- each goal by itself: one short of it does nothing, then it is reached once
local function zero() for _,k in ipairs(ns.ORDER) do local p=P[k] p.level=1 p.total=0 p.skins={} p.petted=nil p.happyTimes=nil p.diary.eaten=nil p.nick=nil p.diary.lucky=nil p.skills={} end d.milestones={} d.title=nil d.back=nil d.extremeLuck=nil d.secrets=nil end
local all=ns.ORDER local function lv(l,n) for i=1,n do P[all[i]].level=l end end
local function set(id,v) if id=="start" then lv(10,v) elseif id=="bronze" then lv(25,v) elseif id=="silver" then lv(50,v) elseif id=="gold" then lv(75,v) elseif id=="diamond" then lv(100,v) elseif id=="hundred" then P.wolf.level=v elseif id:match("^levels") then P.wolf.level=v-11 elseif id=="skins" or id=="firstskin" then P.owl.skins={} for i=1,v do P.owl.skins[ns.SKINS[i]]=1 end elseif id=="collector" then for i=1,v do P[all[i]].skins={shiny=2} end elseif id=="walk2" then P.boar.total=v elseif id=="swim2" then P.turtle.total=v elseif id=="jumps2" then P.frog.total=v elseif id=="quests2" then P.owl.total=v elseif id=="places2" then P.raven.total=v elseif id=="fly2" then P.gryphon.total=v elseif id=="ride2" then P.horse.total=v elseif id=="ghost2" then P.wolf.total=v elseif id=="fish2" then P.crab.total=v elseif id=="nodes2" then P.mole.total=v elseif id=="loot2" then P.rat.total=v elseif id=="crafts2" then P.whelp.total=v elseif id=="loot" then P.rat.total=v elseif id=="crafts" then P.whelp.total=v elseif id=="extreme" then d.extremeLuck=v==1 or nil elseif id=="mini" then d.pets.owl.nick=v==1 and UnitName("player"):upper() or "Nobody" elseif id=="twins" then d.pets.owl.nick="Bob" d.pets.crab.nick=v==1 and "bob" or "Bobby" elseif id=="sleep" or id=="space" or id=="idle" or id=="photo" or id=="full" then d.secrets=v==1 and {[id]=true} or {other=true} elseif id=="names" then for i=1,12 do P[all[i]].nick=i<=v and "N"..i or nil end elseif id=="lucky" then P.horse.diary.lucky={share=v==1 and .0099 or .01,level=3,rolls=2,day="x"} elseif id=="treats" then P.boar.diary.eaten=v-1 P.crab.diary.eaten=1 elseif id=="petted" then P.boar.petted=5000 P.boar.happyTimes=v-3 P.owl.happyTimes=3 else P[({walk="boar",swim="turtle",ride="horse",ghost="wolf",fly="gryphon",places="raven",jumps="frog",quests="owl",fish="crab",nodes="mole"})[id]].total=v end end
for _,m in ipairs(ns.MILESTONES) do zero() set(m.id,m.goal-1) is(m.id.." one short",m.now(),m.goal-1) quiet(ns.CheckMilestones) local early=d.milestones[m.id] set(m.id,m.goal) local n=quiet(ns.CheckMilestones) is(m.id.." reached",early==nil and d.milestones[m.id]~=nil and n>=1,true) is(m.id.." only once",quiet(ns.CheckMilestones),0) end
-- kept when the number drops, and the first look at an old save says one line
zero() P.raven.total=500 quiet(ns.CheckMilestones) P.raven.total=0 quiet(ns.CheckMilestones) is("stays reached",d.milestones.places~=nil,true)
zero() d.milestones=nil d.goalsSeen=nil P.raven.total=900 P.owl.total=900 is("old save: one line",quiet(ns.CheckMilestones),1) is("asked only once",d.goalsSeen,51) is("counts both",said[1]:match("already reached 2 milestones")~=nil,true)
zero() d.goalsSeen=18 d.milestones={places="2026-12-30"} P.raven.total=600 P.horse.total=600000 P.turtle.total=20000 is("update: one line",quiet(ns.CheckMilestones),1) is("two new",said[1]:match("already reached 2 milestones")~=nil,true) is("old date stays",d.milestones.places,"2026-12-30") is("then quiet",quiet(ns.CheckMilestones),0)
-- a real lucky level: the boar levels with its 2nd roll
zero() do local r=math.random local c=0 P.boar.miss=0 P.boar.rolls=0 math.random=function(...) if ... then return r(...) end return c==1 and 0 or .999999 end quiet(function() ns.AddRolls("boar",1) c=1 ns.AddRolls("boar",1) c=0 ns.CheckMilestones() end) math.random=r is("boar leveled",P.boar.level,2) is("lucky by playing",d.milestones.lucky~=nil,true) end
-- the extreme roll: right odds, only for yards, without luck, and only until it hits
zero() is("odds",ns.EXTREME_LUCK,1000000000) do local keep,tr,ch,sc=ns.EXTREME_LUCK,ns.TreatRoll,ns.Chance,ns.ShinyChance ns.EXTREME_LUCK=100 ns.TreatRoll=function() end ns.Chance=function() return 1e-12 end ns.ShinyChance=function() return 1e-12 end local luck=ns.Luck
for _,k in ipairs{"boar","turtle","horse","wolf","gryphon"} do local hits=0 for i=1,3000 do d.extremeLuck=nil ns.AddRolls(k,1) if d.extremeLuck then hits=hits+1 end end near(k.." 1 in 100",hits,30,28) end
d.extremeLuck=nil for _,k in ipairs{"frog","owl","raven","crab","mole"} do ns.AddRolls(k,1500) end is("only yards",d.extremeLuck,nil) ns.EXTREME_LUCK=1 ns.AddRolls("boar",1) is("hit",d.extremeLuck,true) ns.EXTREME_LUCK,ns.TreatRoll,ns.Chance,ns.ShinyChance=keep,tr,ch,sc end
-- by playing
zero() P.frog.total=9999 P.frog.level=80 local r=math.random math.random=function(...) if ... then return r(...) end return .999999 end quiet(function() ns.AddRolls("frog",1) go(1.5,{}) end) math.random=r is("reached while playing",d.milestones.jumps~=nil,true) is("chat",said[1]:match("Can't Stand Still")~=nil,true)
d.chatGoal=false d.popGoal=false P.raven.total=500 is("can be silent",quiet(ns.CheckMilestones),0) is("but counts",d.milestones.places~=nil,true) d.chatGoal=true d.popGoal=true
-- page, title and background
C("milestones") local pg=w.milestones is("page",pg.vis and not w.grid.vis and not w.info.vis and not w.options.vis,true) is("count",pg.count.txt,"Milestones  |cffffffff2 / 43|r") local row={} for _,x in ipairs(pg.rows) do row[x.milestone.id]=x end
is("progress",row.quests.progress.txt,"0 / 250") row.quests.scripts.OnClick() is("not yet yours",d.title,nil) row.places.scripts.OnEnter(row.places) row.quests.scripts.OnEnter(row.quests)
row.places.scripts.OnClick() is("title",w.title,"Pawgress - Explorer") is("in use",row.places.progress.txt,"|cff66e666In use|r") row.jumps.scripts.OnClick() is("background",d.back,"jumps") is("both at once",d.title,"places") row.places.scripts.OnClick() is("off again",w.title,"Pawgress") row.places.scripts.OnClick()
local right,low=0,0 for _,x in ipairs(pg.rows) do local p=x._SetPoint right=math.max(right,p[2]+x._SetSize[1]) low=math.min(low,p[3]-x._SetSize[2]) end local W_,H_=w._SetSize[1]-10,w._SetSize[2]-64 is("fits in width "..right.."/"..W_,right+12<=W_-30,true) is("rows end where the sections say",-low,26*42+6*28+5*8-4) local by,used={},{} for i,x in ipairs(pg.rows) do local p=x._SetPoint by[x.milestone.id]=p assert(not used[p[2]..p[3]]) used[p[2]..p[3]]=1 end for _,k in ipairs{"walk","loot","swim","jumps","quests","places","fly","ride","ghost","fish","nodes","crafts"} do is(k.." pair side by side",by[k][3]==by[k.."2"][3] and by[k][2]<by[k.."2"][2],true) end local oi={} for _,m in ipairs(ns.MILESTONES) do if m.icon~="treat" and ns.PETS[m.icon] and oi[#oi]~=m.icon then oi[#oi+1]=m.icon end end is("in the pets' order",table.concat(oi," "),table.concat(ns.ORDER," "))
local before=ns.Luck("boar") is("no luck",before,0) ns.LoadDB() ns.ShowRewards() is("kept after reload",w.title,"Pawgress - Explorer") d.title="gone" d.back="gone" ns.ShowRewards() is("unknown reward",w.title,"Pawgress") d.title="places"
quiet(function() C("testreset") C("testreset") end) is("reset",next(ns.db.milestones),nil) is("title gone",w.title,"Pawgress") is("extreme luck gone",ns.db.extremeLuck,nil) is("none after reset",quiet(ns.CheckMilestones),0) for i=1,5 do w.Tabs[i].scripts.OnClick() end w.Tabs[4].scripts.OnClick() is("info tab",w.info.vis,true) w.Tabs[5].scripts.OnClick() is("options tab",w.options.vis,true) C("info") is("info",w.info.vis,true) C("diary") is("diary",w.diary.vis,true)