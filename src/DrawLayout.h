#pragma once
#include "Civ5Image.h"
// Validate the stock pool, manual-pick check and repeat-choice path together.
// Only call displacements and references to Choosing Civ are relocatable.
static unsigned drawLocation(const CivImage *im){
    static const unsigned short moves[]={13,54,0xcd,0xe5,0x167,0x1b9,0x26f,0x2df,0x34f,0x362};
    static const char label[]="Choosing Civ";
    unsigned found=0;
    for(unsigned p=im->code.start;p<=im->code.end-0x393;p++){
        if(ciWord(im->bytes+p)!=0x5348ec83 || !ciShape(im,p,0x393,0xffa826fd,CIV_MOVES(moves)))continue;
        unsigned k;
        for(k=6;k<10;k++){
            unsigned text=ciAbs(im,p+moves[k]);
            if(!ciIn(im->ro,text,sizeof label))break;
            unsigned j=0;
            while(j<sizeof label && im->bytes[text+j]==(CivByte)label[j])j++;
            if(j!=sizeof label)break;
        }
        if(k!=10)continue;
        for(k=0;k<6;k++)if(!ciIn(im->code,ciCall(im,p+moves[k]-1),1))break;
        if(k!=6)continue;
        if(found)return 0;
        found=p;
    }
    return found;
}
static int sdkTable(const CivImage *im,unsigned table,unsigned count){
    if((table&3) || table<4 || !ciIn(im->ro,table-4,(count+1)*4))return 0;
    for(unsigned j=0;j<count;j++)if(!ciIn(im->code,ciAbs(im,table+4*j),1))return 0;
    return 1;
}
// Follow the actual SDK objects returned by this core, not a preferred RVA.
// Each method is checked at the slot used by DrawScope, including stack cleanup.
static int drawContext(const CivImage *im,unsigned table){
    static const unsigned short preMoves[]={3,25,50},civMoves[]={9,28,33,46,73};
    static const unsigned short countMoves[]={1,6},releaseMoves[]={11,16};
    static const unsigned short readMove[]={6},writeMove[]={11},preCtorMove[]={4};
    static const unsigned short civCtorMove[]={8},typeMove[]={15};
    if(!sdkTable(im,table,143) || !ciIn(im->ro,table+143*4,4) ||
       ciIn(im->code,ciAbs(im,table+143*4),1))return 0;
    unsigned pre=ciAbs(im,table+0x1c),info=ciAbs(im,table+0xb0);
    if(!ciShape(im,pre,71,0x40afbd3b,CIV_MOVES(preMoves)) ||
       !ciShape(im,info,115,0x65c5482f,CIV_MOVES(civMoves)))return 0;
    unsigned gc=ciAbs(im,info+28);
    if(!ciIn(im->data,gc,4))return 0;
    for(unsigned k=0;k<3;k++){
        unsigned method=ciAbs(im,table+(k==0?0x3c:k==1?0x40:0x50));
        if(!ciShape(im,method,k==2?13:15,k==2?0x58eadf96:0xf2e72d63,CIV_MOVES(countMoves)) ||
           ciAbs(im,method+1)!=gc || !ciIn(im->code,ciCall(im,method+5),1))return 0;
    }
    unsigned a=ciCall(im,pre+49),b=ciCall(im,info+72);
    if(!ciShape(im,a,9,0x1c79539f,CIV_MOVES(preCtorMove)) ||
       !ciShape(im,b,25,0x9e3f9224,CIV_MOVES(civCtorMove)))return 0;
    unsigned pg=ciAbs(im,a+4),civ=ciAbs(im,b+8);
    if(!sdkTable(im,pg,192) || !sdkTable(im,civ,6))return 0;
    if(!ciShape(im,ciAbs(im,pg+4),24,0xe840f0b2,CIV_MOVES(releaseMoves)) ||
       !ciShape(im,ciAbs(im,civ+4),15,0x5d82e308,0,0) ||
       !ciShape(im,ciAbs(im,civ+8),22,0x8a2f03bc,CIV_MOVES(typeMove)) ||
       !ciShape(im,ciAbs(im,civ+16),15,0xb7e0e04d,CIV_MOVES(civCtorMove)) ||
       !ciShape(im,ciAbs(im,civ+20),15,0xb7e0e04d,CIV_MOVES(civCtorMove)))return 0;
    static const unsigned short slots[]={0x34,0xf4,0x2fc,0x1bc,0x23c};
    for(unsigned i=0;i<5;i++){
        unsigned fn=ciAbs(im,pg+slots[i]);
        if(i<3 ? !ciShape(im,fn,16,0x52cd93ef,CIV_MOVES(readMove))
               : !ciShape(im,fn,21,0xfb809213,CIV_MOVES(writeMove)))return 0;
        if(!ciIn(im->code,ciCall(im,fn+(i<3?5:10)),1))return 0;
    }
    return 1;
}
