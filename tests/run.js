const fs=require('fs'),path=require('path');const [,,lib,addon]=process.argv;
const {lua,lauxlib,lualib,to_luastring:s}=require(path.join(lib,'node_modules/fengari'));
const L=lauxlib.luaL_newstate();lualib.luaL_openlibs(L);
const names=fs.readFileSync(path.join(addon,'Pawgress.toc'),'utf8').split(/\r?\n/).filter(l=>l&&!l.startsWith('#'));
lua.lua_newtable(L);names.forEach((n,i)=>{lua.lua_newtable(L);
 lua.lua_pushstring(L,s(n));lua.lua_setfield(L,-2,s('name'));
 lua.lua_pushstring(L,s(fs.readFileSync(path.join(addon,n),'utf8')));lua.lua_setfield(L,-2,s('src'));lua.lua_rawseti(L,-2,i+1)});
lua.lua_setglobal(L,s('FILES'));
if(lauxlib.luaL_dostring(L,s(patch(fs.readFileSync(path.join(__dirname,process.argv[4]),'utf8'))))){console.log('ERROR',lua.lua_tojsstring(L,-1));process.exit(1)}

function patch(t){const one=(a,b)=>{if(t.split(a).length!==2)throw Error('patch '+a);t=t.replace(a,()=>b)};
one('AddLine AddDoubleLine]]','AddLine AddDoubleLine SetHitRectInsets SetChecked RegisterForClicks SetHighlightTexture SetEnabled SetVerticalScroll SetAutoFocus SetMaxLetters SetFocus]]');
one('function M:IsShown() return self.vis end','function M:IsShown() return self.vis end function M:IsVisible() return self.vis end function M:GetText() return self.txt end\nUnitName=UnitName or function() return "Thrall" end Minimap=new() Minimap.GetWidth=function() return 140 end Minimap.GetHeight=function() return 140 end Minimap.GetCenter=function() return 1000,800 end Minimap.GetEffectiveScale=function() return 0.5 end CURSOR={500,400} GetCursorPosition=function() return CURSOR[1],CURSOR[2] end math.atan2=math.atan2 or function(y,x) return math.atan(y,x) end');return t}
