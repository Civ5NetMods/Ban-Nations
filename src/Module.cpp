#include "DrawScope.h"
struct VM;
using Func=int (__cdecl *)(VM*);
#define API __declspec(dllimport)
extern "C" {
API int lua_toboolean(VM*,int);
API int lua_tointeger(VM*,int);
API void lua_createtable(VM*,int,int);
API void lua_pushinteger(VM*,int);
API void lua_pushcclosure(VM*,Func,int);
API void lua_setfield(VM*,int,const char*);
API const char *lua_tolstring(VM*,int,U*);
API Ptr __stdcall GetModuleHandleW(const wchar_t*);
API Ptr __stdcall GetProcAddress(Ptr,const char*);
}
#include "DrawLayout.h"
#include "C5MLCompatibility.h"
static U drawAddress;
static Context *current(){
    Ptr core=GetModuleHandleW(L"CvGameCore_Expansion2.dll");
    CivImage image;
    if(!core || !ciLoaded(&image,GetModuleHandleW(nullptr)))return nullptr;
    U draw=drawLocation(&image);
    if(!draw)return nullptr;
    drawAddress=image.origin+draw;
    if(!ciLoaded(&image,core))return nullptr;
    using GetContext=Context* (__cdecl *)();
    auto fn=(GetContext)GetProcAddress(core,"DllGetGameContext");
    if(!fn || !ciIn(image.code,(U)fn-image.origin,1))return nullptr;
    Context *ctx=fn();
    return ctx && drawContext(&image,(U)ctx->api-image.origin) ? ctx : nullptr;
}
// Lobby rules can still run when the native draw is unavailable.
extern "C" __declspec(dllexport) unsigned __cdecl C5MLCompatibility(){
    if(scope.ctx)return C5ML_COMPAT_OK;
    if(!GetModuleHandleW(L"CvGameCore_Expansion2.dll")){
        // GameCore may load later. Only a known missing EXE contract is final.
        CivImage image;
        if(GetModuleHandleW(L"CivilizationV.exe") || GetModuleHandleW(L"CivilizationV_DX11.exe") ||
           GetModuleHandleW(L"CivilizationV_Tablet.exe")){
            if(ciLoaded(&image,GetModuleHandleW(nullptr)) && !drawLocation(&image))return C5ML_COMPAT_PARTIAL;
        }
        return C5ML_COMPAT_UNKNOWN;
    }
    return current()?C5ML_COMPAT_OK:C5ML_COMPAT_PARTIAL;
}
static int supported(VM *L){
    lua_pushinteger(L,current()?1:0);
    return 1;
}
static int begin(VM *L){
    U n=0;
    const char *s=lua_tolstring(L,1,&n);
    Context *p=current();
    lua_pushinteger(L,p ? beginScope(p,p->api,drawAddress,s,n,lua_toboolean(L,2)!=0,lua_tointeger(L,3)):0);
    return 1;
}
static int finish(VM *L){
    lua_pushinteger(L,endScope());
    lua_pushinteger(L,scope.passes);
    lua_pushinteger(L,scope.skips);
    lua_pushinteger(L,scope.poolErrors+scope.slotErrors);
    lua_pushinteger(L,scope.resets);
    lua_pushinteger(L,scope.poolErrors);
    lua_pushinteger(L,scope.slotErrors);
    return 7;
}
static int idle(VM *L){
    lua_pushinteger(L,scope.ctx?0:1);
    return 1;
}
static void method(VM *L,const char *key,Func f){
    lua_pushcclosure(L,f,0);
    lua_setfield(L,-2,key);
}
extern "C" __declspec(dllexport) int luaopen_Civ5BanNations(VM *L){
    lua_createtable(L,0,4);
    method(L,"C5MLCanToggle",idle);
    method(L,"Supported",supported);
    method(L,"BeginDraw",begin);
    method(L,"EndDraw",finish);
    return 1;
}
