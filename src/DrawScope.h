#pragma once
// Civ V SDK, BNW Win32. The scope lasts for the stock Lua launch call only.
// The original table is read-only. Keep every other interface method intact.
using U=unsigned;
using Byte=unsigned char;
using Ptr=void*;
struct Context { Ptr *api; };
using Count=int (__stdcall *)(Context*);
using Info=Context* (__stdcall *)(Context*,int);
using Key=const char* (__stdcall *)(Context*);
using Flag=bool (__stdcall *)(Context*);
using Release=void (__stdcall *)(Context*);
enum { Humans=0x3c/4, Cpu=0x40/4, Total=0x50/4, Civilization=0xb0/4,
       Entries=143, MaxCiv=512, MaxList=32768 };
// ICvGameContext1::GetPreGame returns a separate wrapper on shared CvPreGame state.
using PreGame=Context* (__stdcall *)(Context*);
using ReadSlot=int (__stdcall *)(Context*,int);
using WriteSlot=void (__stdcall *)(Context*,int,int);
enum { GetPreGame=0x1c/4, SlotStatus=0x2fc/4, GetCiv=0x34/4, SetCiv=0x1bc/4,
       GetLeader=0xf4/4, SetLeader=0x23c/4, Computer=1, Taken=3, Random=-1, MaxMajor=22 };
struct Scope {
    Ptr *original;
    Ptr view[Entries+1]; // includes the descriptor preceding the first method
    Context *ctx;
    U thread;
    U draw;
    int human,ai,passes,skips,poolErrors,slotErrors,resets,majors;
    bool force;
    bool excluded[MaxCiv],valid;
    char keys[MaxList];
    int length;

    bool parse(const char *s,U n){
        if(!s || !n || n>=MaxList)return false;
        U len=0;
        for(U i=0;i<n;++i){
            char c=s[i];
            if(c=='|'){
                if(!len)return false;
                len=0;
            }else{
                if(!((c>='a'&&c<='z')||(c>='A'&&c<='Z')||(c>='0'&&c<='9')||c=='_'))return false;
                ++len;
            }
            keys[i]=c;
        }
        if(!len)return false;
        length=(int)n;keys[n]=0;
        return true;
    }
    bool banned(const char *key) const{
        if(!key||!*key)return false;
        for(int i=0;i<length;){
            int k=0;
            while(key[k] && keys[i+k]==key[k])++k;
            if(!key[k] && (!keys[i+k]||keys[i+k]=='|'))return true;
            while(i<length && keys[i]!='|')++i;
            ++i;
        }
        return false;
    }
    // The draw checks both the current slot and other players' civilizations.
    // Normalize all affected slots before either check, including the fallback
    // for exhausted pools. The second pass must keep the first draw's results.
    bool normalize(){
        if(passes!=1 && !length)return true;
        Context *pg=((PreGame)original[GetPreGame])(ctx);
        if(!pg)return false;
        Ptr *v=pg->api;
        bool ok=true;
        for(int i=0;i<majors;++i){
            int status=((ReadSlot)v[SlotStatus])(pg,i);
            if(status!=Taken && status!=Computer)continue;
            int id=((ReadSlot)v[GetCiv])(pg,i);
            if(id==Random)continue;
            if(!(force && passes==1) && !((U)id<MaxCiv && excluded[id]))continue;
            ((WriteSlot)v[SetCiv])(pg,i,Random);
            if(((ReadSlot)v[GetCiv])(pg,i)!=Random){ok=false;continue;}
            // The stock random branch also clears the leader before choosing.
            ((WriteSlot)v[SetLeader])(pg,i,Random);
            if(((ReadSlot)v[GetLeader])(pg,i)!=Random)ok=false;
            ++resets;
        }
        ((Release)v[1])(pg);
        return ok;
    }
    // Called after the engine has prepared its database, once for each pass.
    // Use the very same eligibility predicates as the two stock candidate lists.
    bool collect(){
        valid=false;
        int n=((Count)original[Total])(ctx);
        if(n<1||n>MaxCiv)return false;
        human=ai=0;
        for(int i=0;i<MaxCiv;++i)excluded[i]=false;
        for(int i=0;i<n;++i){
            Context *c=((Info)original[Civilization])(ctx,i);
            if(!c)continue;
            const char *type=((Key)c->api[2])(c);
            bool ok=type && *type;
            if(ok && length && banned(type))excluded[i]=true;
            else{
                human+=((Flag)c->api[5])(c);
                ai+=((Flag)c->api[4])(c);
            }
            ((Release)c->api[1])(c);
            if(!ok)return false;
        }
        valid=human>0 && ai>0;
        return valid;
    }
    bool here(Context *p,U caller,U offset,U tid) const {
        return p==ctx && caller==draw+offset && tid==thread;
    }
    int humans(Context *p,U caller,U tid){
        if(here(p,caller,0xa5,tid)){
            ++passes;
            if(collect()){
                if(!normalize())++slotErrors;
                return human;
            }
            ++poolErrors;
        }
        return ((Count)original[Humans])(p);
    }
    int computers(Context *p,U caller,U tid){
        if(here(p,caller,0xb3,tid) && valid)return ai;
        return ((Count)original[Cpu])(p);
    }
    Context *civilization(Context *p,int i,U caller,U tid){
        // Only the pool builder accepts a missing info entry. Never affect
        // leader assignment, minor civs, UI, map generation or other callers.
        if(here(p,caller,0x10f,tid) && valid && (U)i<MaxCiv && excluded[i]){
            ++skips;
            return nullptr;
        }
        return ((Info)original[Civilization])(p,i);
    }
};
static Scope scope;
extern "C" __declspec(dllimport) U __stdcall GetCurrentThreadId();
static int __stdcall humanCount(Context *p){
    return scope.humans(p,(U)__builtin_return_address(0),GetCurrentThreadId());
}
static int __stdcall aiCount(Context *p){
    return scope.computers(p,(U)__builtin_return_address(0),GetCurrentThreadId());
}
static Context* __stdcall civInfo(Context *p,int index){
    return scope.civilization(p,index,(U)__builtin_return_address(0),GetCurrentThreadId());
}
static int beginScope(Context *p,Ptr *original,U draw,const char *keys,U length,bool force,int majors){
    if(scope.ctx || !p || !original || !draw || p->api!=original || majors<1 || majors>MaxMajor)return 0;
    scope.length=0;
    if(length ? !scope.parse(keys,length) : !force)return 0;
    scope.force=force;
    scope.majors=majors;
    scope.resets=0;
    scope.ctx=p;
    scope.thread=GetCurrentThreadId();
    scope.original=original;
    scope.draw=draw;
    scope.passes=scope.skips=scope.poolErrors=scope.slotErrors=0;
    scope.valid=false;
    Ptr *view=scope.view+1;
    for(int i=-1;i<Entries;++i)view[i]=original[i];
    view[Humans]=(Ptr)humanCount;
    view[Cpu]=(Ptr)aiCount;
    view[Civilization]=(Ptr)civInfo;
    Ptr *expected=original;
    if(__atomic_compare_exchange_n(&p->api,&expected,view,false,__ATOMIC_ACQ_REL,__ATOMIC_ACQUIRE))return 1;
    scope.ctx=nullptr;
    return 0;
}
static int endScope(){
    Context *p=scope.ctx;
    if(!p)return 1;
    if(scope.thread!=GetCurrentThreadId())return 0;
    Ptr *view=scope.view+1;
    if(!__atomic_compare_exchange_n(&p->api,&view,scope.original,false,__ATOMIC_ACQ_REL,__ATOMIC_ACQUIRE)
        && view!=scope.original)return 0;
    scope.ctx=nullptr;
    return 1;
}
