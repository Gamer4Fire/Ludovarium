#include "../engine/network.hpp"
#include "../engine/exact_json.hpp"
#include <cassert>
#include <cstdio>

int main(){
    using interchange::Scanner;
    assert(!Scanner(UR"({"price":9.00000000000000001})",true).check());
    assert(!Scanner(UR"({"price":9,"pr\u0069ce":9})",true).check());
    assert(!Scanner(UR"({"generation":2.5})",false).check());
    assert(!Scanner(UR"({"schema":4.5})",false).check());
    assert(!Scanner(UR"({"position":[1000000.00000000001,0,0]})",false).check());
    assert(!Scanner(UR"({"ticks":9007199254740992})",false).check());
    assert(Scanner(UR"({"instances":[{"x":1.2}],"price":90e-1})",true).check());
    assert(Scanner(UR"({"position":[-12.7,0,1.2],"ticks":9007199254740990})",false).check());
    using namespace roads;
    Plan p;
    p.nodes={{1200,1200},{8400,1200},{1200,6000},{8400,6000}};
    p.links={{0,1,false},{0,2,true},{2,3,true},{3,1,true}};
    p.shifts={{1,1,none,180,86400,0,10,1,35,5,3},
              {0,1,0,300,86400,4,3,2,15,5,4,true},
              {1,1,0,300,86400,1,3,2,30,5,5,true}};
    p.days=7; p.pocket=2;
    p.hunger=120; p.fatigue=180; p.meal=85; p.sleep=540; p.service=60; p.relief=70;
    Network jump,physical;
    for(Network* world:{&jump,&physical}){
        assert(world->configure(p));
        assert(!world->purchase(1,{9500,1400}));
        assert(world->purchase(1,{1300,1600}));
        assert(world->food()==1 && world->coins()==1);
        assert(world->advance(1000));
        assert(!world->toggle(1));
    }
    assert(jump.advance(7*settlement::day));
    for(Tick t=1001;t<=7*settlement::day;++t) assert(physical.advance(t));
    assert(jump.history().size()==physical.history().size());
    Count returns=0,shortfalls=0;
    for(std::size_t i=0;i<jump.history().size();++i){
        const auto& a=jump.history()[i];
        const auto& b=physical.history()[i];
        assert(a.tick==b.tick && a.amount==b.amount && a.kind==b.kind && a.actor==b.actor && a.target==b.target);
        if(a.kind==Kind::home) ++returns;
        if(a.kind==Kind::shortfall) ++shortfalls;
    }
    Count cash=jump.coins(),food=jump.food()+jump.eaten();
    for(const auto& a:jump.residents()){cash+=a.cash; food+=a.food;}
    assert(returns==14 && shortfalls>0 && cash==18 && food==5);
    assert(jump.residents()[1].node==0);
    const settlement::Action busy{100,20,true,true}, late{settlement::ceiling-3,5,true,false};
    assert(busy.deadline()<0 && late.deadline()<0);
    std::printf("07C native passed, %d returns, %d shortfalls, %zu events\n",returns,shortfalls,jump.history().size());
    p.days=-1;
    Network live;
    assert(live.configure(p));
    assert(live.purchase(1,{1300,1600}));
    assert(live.store(2,1) && !live.store(2,1) && !live.store(-1,1));
    assert(live.store(0,1) && !live.store(0,1));
    for(Tick day=1;day<=90;++day){
        assert(live.advance(day*settlement::day));
        const auto image=live.checkpoint();
        assert(!image.empty() && live.bank_cash()==1 && live.bank_food()==1);
        Network restart;
        assert(restart.configure(p) && restart.resume(image));
        for(auto i:{0,1,2,3,4,5,9,10,11,18,24}){
            auto bad=image;
            bad[i]=roads::limit;
            assert(!restart.resume(bad) && restart.time()==live.time());
        }
        assert(!restart.residents()[1].retired);
        live=std::move(restart);
    }
    assert(live.store(3,1) && live.store(1,1));
    std::puts("07D native checkpoint and storage passed");
}
