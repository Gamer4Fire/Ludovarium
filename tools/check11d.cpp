#include "../engine/targeting.hpp"
#include <cassert>
#include <cstdio>
int main(){
    using namespace melee;
    const Candidate enemy{true,true,false,Stance::enemy,100};
    std::vector<Candidate> rows(9,enemy);
    for(I i=1;i<=8;++i){
        assert(select_target(rows,i,-1,-1)==0);
        assert(select_target(rows,0,-1,i)==i);
    }
    rows[8].provoked=true;
    assert(select_target(rows,1,-1,-1)==8);
    assert(select_target(rows,1,2,-1)==2);
    rows[8].visible=false;
    assert(select_target(rows,1,-1,-1)==0);
    rows[0].available=false;
    rows[3].centimetres=99;
    assert(select_target(rows,1,-1,-1)==3);
    rows[3].stance=Stance::ally;
    assert(select_target(rows,1,-1,-1)==2);
    assert(select_target(rows,1,1,-1)==-2);
    assert(select_target(rows,1,9,-1)==-2);
    rows.push_back(enemy);
    assert(select_target(rows,1,-1,-1)==-2);
    for(int bits=0;bits<64;++bits){
        bool a=bits&1,b=bits&2,c=bits&4,d=bits&8,e=bits&16,f=bits&32;
        assert(response(a,b,c,d,e,f)==((a&&e&&c)||(!a&&b&&c&&d&&f)));
    }
    assert(disposition(1,true,100,0)==Stance::enemy);
    assert(disposition(0,false,0,-100)==Stance::enemy);
    assert(disposition(0,false,1,-100)==Stance::ally);
    puts("11D native targeting passed");
}
