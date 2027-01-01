#include "../engine/melee.hpp"
#include <cassert>
#include <cstdio>
int main(){
 using namespace melee;
 State s{};
 Rule r{10,3,8,40};
 Input in{Command::attack,false,true,true,true,false};
 assert(valid(r,s,0,false));
 assert(advance(r,s,0,in)==Event::charge);
 for(I i=1;i<10;++i)assert(advance(r,s,i,in)==Event::none);
 in.reach=false;
 assert(advance(r,s,10,in)==Event::none);
 in.reach=true;
 assert(advance(r,s,11,in)==Event::hit);
 for(I i=11;i<21;++i)assert(advance(r,s,i,in)==Event::none);
 assert(advance(r,s,21,in)==Event::charge);
 in.command=Command::interrupt;
 assert(advance(r,s,22,in)==Event::none&&s.start==-1);
 in={Command::observe,true,true,false,true,false};
 assert(advance(r,s,25,in)==Event::chase);
 in.visible=false;
 assert(advance(r,s,64,in)==Event::chase&&advance(r,s,65,in)==Event::none);
 in.defeated=true;
 assert(advance(r,s,66,in)==Event::none&&s.down);
 assert(!valid({3601,1,1,1},s,66,true)&&!valid({0,1,1,1},s,66,true));
 assert(!valid(r,{66,0,true,false},66,true));
 assert(valid({3600,3600,3600,3600},{},encounter::ceiling,true));
 std::puts("11A native melee passed");
}
