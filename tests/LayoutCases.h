#include "../src/DrawLayout.h"
static void layoutCases(const CivImage *im,unsigned *out){
    out[0]=drawLocation(im);
    for(unsigned i=im->ro.start+4;i+144*4<=im->ro.end;i+=4){
        if(ciIn(im->code,ciAbs(im,i),1) && !ciIn(im->code,ciAbs(im,i+143*4),1) && drawContext(im,i)){
            out[1]=i;++out[2];
        }
    }
}
