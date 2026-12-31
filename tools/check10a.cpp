#include "../engine/outfit.hpp"
#include <cassert>
#include <limits>
#include <cstdio>
int main(){
    using namespace outfit;
    Item inner{0,2,300,6,1,1,10000,1,{{1,0,0,0}},{{0,2}}};
    Item outer{1,2,1000,80,1,1,7500,1,{{1,0,1,0},{1,1,1,0}},{{0,3}}};
    Result v;
    auto test=[&](const Item& x){return resolve(2,1,{{4,8}},{{5,1,{{0,2}}}},{inner,x},v);};
    assert(test(outer)&&v.effective[0]==8&&v.derived[0]==21&&v.grams==1300);
    for(I i=0;i<1000;++i){outer.worn=i%2;assert(test(outer)&&v.effective[0]==(outer.worn?8:6));}
    for(auto bad:{Slot{1,0,0,0},Slot{1,0,2,1},Slot{2,0,1,0},Slot{1,-1,1,0},Slot{1,0,8,0}}){
        auto x=outer;x.slots[0]=bad;assert(!test(x)&&v.effective[0]==8);
    }
    auto x=outer;x.owner=3;assert(!test(x));x=outer;x.instance=0;assert(!test(x));
    x=outer;x.worn=0;x.limit=1000000;x.count=1000000;x.grams=1000000;x.price=1000000;
    assert(test(x)&&v.grams==1000000000300LL);
    for(I n:{0,-1,1000001,std::numeric_limits<I>::max(),std::numeric_limits<I>::min()}){
        x.count=n;assert(!test(x)&&v.grams==1000000000300LL);
    }
    x=outer;x.condition=0;assert(!test(x));x.condition=10001;assert(!test(x));
    x=outer;x.bonuses[0].points=1001;assert(!test(x));
    assert(!resolve(2,1,{{4,8}},{{1000000,1,{{0,2}}}},{inner},v));
    std::puts("10A native equipment boundaries and stacking passed");
}
