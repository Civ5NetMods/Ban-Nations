#include "DrawScope.h"
#define CHECK(x) if(!(x))return __LINE__
static Ptr v[Entries+1],cv[6];
static Context ctx,items[45];
static char names[45][6],list[320];
static int released,opened;
static int __stdcall total(Context*){return 45;}
static int __stdcall human(Context*){return 43;}
static int __stdcall cpu(Context*){return 42;}
static Context* __stdcall get(Context*,int i){++opened;return items+i;}
static void __stdcall drop(Context*){++released;}
static const char* __stdcall name(Context *p){return names[p-items];}
static bool __stdcall humanOK(Context *p){return p-items<43;}
static bool __stdcall cpuOK(Context *p){return p-items<42;}
static Ptr pgApi[SlotStatus+1];
static Context pg;
static int status[23],civ[23],leader[23],civWrites,leaderWrites,deny=-1;
static Context* __stdcall preGame(Context*){++opened;return &pg;}
static int __stdcall getStatus(Context*,int i){return status[i];}
static int __stdcall getCiv(Context*,int i){return civ[i];}
static int __stdcall getLeader(Context*,int i){return leader[i];}
static void __stdcall setCiv(Context*,int i,int id){++civWrites;if(deny!=i)civ[i]=id;}
static void __stdcall setLeader(Context*,int i,int id){++leaderWrites;leader[i]=id;}
extern "C" int run(){
    const U base=0x10000, tid=GetCurrentThreadId();
    Ptr *api=v+1;
    ctx.api=api;
    api[Total]=(Ptr)total;api[Humans]=(Ptr)human;api[Cpu]=(Ptr)cpu;api[Civilization]=(Ptr)get;
    cv[1]=(Ptr)drop;cv[2]=(Ptr)name;cv[4]=(Ptr)cpuOK;cv[5]=(Ptr)humanOK;
    api[GetPreGame]=(Ptr)preGame;pg.api=pgApi;pgApi[1]=(Ptr)drop;
    pgApi[SlotStatus]=(Ptr)getStatus;pgApi[GetCiv]=(Ptr)getCiv;pgApi[GetLeader]=(Ptr)getLeader;
    pgApi[SetCiv]=(Ptr)setCiv;pgApi[SetLeader]=(Ptr)setLeader;
    for(int i=0;i<45;++i){
        items[i].api=cv;
        names[i][0]='C';names[i][1]='0'+i/10;names[i][2]='0'+i%10;
    }
    CHECK(!beginScope(&ctx,api,base,"|",1,false,22));
    CHECK(!beginScope(&ctx,api,base,"",0,false,22));
    CHECK(!beginScope(&ctx,api,base,"C01|",4,false,22));
    for(int left=1;left<=42;++left){
        int pos=0;
        for(int i=left;i<43;++i){
            if(pos)list[pos++]='|';
            for(int j=0;j<3;++j)list[pos++]=names[i][j];
        }
        CHECK(beginScope(&ctx,api,base,list,pos,false,22));
        CHECK(ctx.api!=api && ctx.api[Total]==api[Total]);
        CHECK(!beginScope(&ctx,api,base,list,pos,false,22));
        CHECK(((Count)ctx.api[Humans])(&ctx)==43);
        CHECK(((Count)ctx.api[Cpu])(&ctx)==42);
        CHECK(scope.humans(&ctx,base+0xa5,tid+1)==43);
        for(int pass=0;pass<2;++pass){
            CHECK(scope.humans(&ctx,base+0xa5,tid)==left);
            CHECK(scope.computers(&ctx,base+0xb3,tid)==(left<42?left:42));
            int a=0,b=0;
            for(int i=0;i<45;++i){
                Context *x=scope.civilization(&ctx,i,base+0x10f,tid);
                if(x){a+=humanOK(x);b+=cpuOK(x);drop(x);}
                else CHECK(i>=left && i<43);
                Context *y=((Info)ctx.api[Civilization])(&ctx,i);
                CHECK(y==items+i);drop(y);
            }
            CHECK(a==scope.human && b==scope.ai);
            CHECK(released==opened);
        }
        CHECK(scope.passes==2 && !scope.poolErrors && !scope.slotErrors && scope.skips==2*(43-left));
        CHECK(endScope() && ctx.api==api && endScope());
    }
    CHECK(beginScope(&ctx,api,base,"C01|C02",7,false,22));
    CHECK(scope.humans(&ctx,base+0xa5,tid)==41);
    CHECK(scope.computers(&ctx,base+0xb3,tid)==40);
    CHECK(endScope() && ctx.api==api && released==opened);
    CHECK(!beginScope(&ctx,api,base,"",0,true,23));
    CHECK(!beginScope(&ctx,api,base,"",0,true,0));
    // Guests, host and AI, then observer, closed, empty, already random, non-major.
    status[0]=status[1]=status[6]=status[22]=Taken;
    status[2]=Computer;status[3]=4;status[4]=2;
    for(int mode=0;mode<3;++mode){
        bool force=mode!=0,bans=mode!=2;
        for(int i=0;i<23;++i){civ[i]=1;leader[i]=100+i;}
        civ[1]=3;civ[6]=Random;civWrites=leaderWrites=0;
        CHECK(beginScope(&ctx,api,base,bans?"C01":"",bans?3:0,force,22));
        CHECK(scope.humans(&ctx,base+0xa5,tid+1)==43 && civWrites==0);
        CHECK(scope.humans(&ctx,base+0xa5,tid)==(bans?42:43));
        CHECK(civ[0]==Random && leader[0]==Random && civ[2]==Random && leader[2]==Random);
        CHECK(civ[1]==(force?Random:3) && leader[1]==(force?Random:101));
        CHECK(civ[3]==1 && civ[4]==1 && civ[5]==1 && civ[22]==1 && civ[6]==Random);
        CHECK(civWrites==(force?3:2) && leaderWrites==civWrites && scope.resets==civWrites);
        // Model the completed stock draw. A second pass must preserve the results.
        for(int i=0;i<3;++i){civ[i]=10+i;leader[i]=50+i;}
        CHECK(scope.humans(&ctx,base+0xa5,tid)==(bans?42:43));
        for(int i=0;i<3;++i)CHECK(civ[i]==10+i && leader[i]==50+i);
        CHECK(!scope.poolErrors && !scope.slotErrors && scope.resets==(force?3:2) && released==opened);
        CHECK(endScope() && ctx.api==api);
    }
    // Bad catalog data must leave both stock counts and candidates intact.
    CHECK(beginScope(&ctx,api,base,"C01",3,false,22));
    names[3][0]=0;
    CHECK(scope.humans(&ctx,base+0xa5,tid)==43 && scope.poolErrors==1 && !scope.slotErrors);
    CHECK(scope.computers(&ctx,base+0xb3,tid)==42);
    Context *stock=scope.civilization(&ctx,1,base+0x10f,tid);
    CHECK(stock==items+1);drop(stock);
    CHECK(endScope() && released==opened);
    names[3][0]='C';
    // A refused reset still permits filtering of random candidates.
    deny=0;civ[0]=1;leader[0]=33;
    CHECK(beginScope(&ctx,api,base,"C01",3,false,22));
    CHECK(scope.humans(&ctx,base+0xa5,tid)==42 && !scope.poolErrors && scope.slotErrors==1);
    CHECK(!scope.civilization(&ctx,1,base+0x10f,tid) && civ[0]==1);
    CHECK(leader[0]==33 && scope.resets==0 && endScope() && released==opened);
    return 0;
}
