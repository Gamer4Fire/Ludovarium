#include "../engine/effects.hpp"
#include <cassert>
#include <cstdio>
#include <limits>
int main(){
 using namespace effects;
 Rule boon{Kind::stat,0,2,30,0,Stack::add,2,0,5,-1};
 Rule poison{Kind::resource,0,-11,30,10,Stack::refresh,1,-1,0,0};
 Actor a{{30},{40},{2500}};
 State s{0,{},{a,a}};
 Result out;
 auto step=[&](T now,T until,Request q){
    if(!run({boon,poison},1,1,1,now,until,s,q,out))return false;
    s=out.state;return true;
 };
 assert(step(0,0,{1,0,0,1,1})&&s.actors[0].current[0]==25);
 assert(!step(0,0,{1,0,0,1,1})&&!step(0,0,{1,0,0,2,2}));
 assert(step(0,0,{1,0,1,1,2})&&out.bonus[1][0]==4);
 assert(!step(0,0,{1,0,0,1,3})&&!step(0,0,{2,0,1,1,1})&&s.sequence==2);
 assert(step(0,0,{2,0,0,1,1})&&out.bonus[1][0]==2);
 assert(step(0,0,{1,1,1,0,3})&&step(2,2,{1,1,1,0,4})&&out.due==12);
 assert(!step(2,13,{3,0,0,0,0}));
 for(T t:{12,22,30,32})assert(step(t-1,t,{3,0,0,0,0}));
 assert(s.active.empty()&&s.actors[0].current[0]==1);
 assert(!step(32,32,{1,0,0,0,5}));
 s.actors[0].resistance[0]=10000;
 assert(!step(32,32,{1,1,1,0,5}));
 for(I x:{-1,1000001,std::numeric_limits<I>::max()}){boon.duration=x;assert(!step(32,32,{1,0,1,0,5}));}
 boon.duration=1000000;
 assert(!step(end-1,end-1,{1,0,1,0,5}));
 assert(step(32,32,{1,0,1,0,5}));
 s.active.push_back(s.active[0]);assert(!step(32,32,{0,0,0,0,0}));
 std::puts("10B native effects passed");
}
