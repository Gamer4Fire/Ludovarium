#include "../engine/effects.hpp"
#include <cassert>
#include <cstdio>
int main(){
 using namespace effects;
 Rule hit{Kind::resource,0,-1000000,10,10,Stack::add,1,-1,0,-1};
 Rule heal{Kind::resource,0,5,10,10,Stack::add,1,-1,0,-1};
 for(auto mode:{Life::permanent,Life::recoverable,Life::protected_actor}){
    Actor target{{40},{40},{},0,mode};
    State s{2,{{1,0,0,0,0},{2,1,0,0,0}},{target}};
    Result out;
    assert(run({hit,heal},1,1,0,0,10,s,{3,0,0,0,0},out));
    assert(out.state.active.empty());
    auto& a=out.state.actors.front();
    assert(a.fell==(mode!=Life::protected_actor));
    assert(a.current[0]==(mode==Life::permanent?0:mode==Life::recoverable?5:6));
 }
 std::puts("11B native lifecycle passed");
}
