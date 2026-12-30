#include "../engine/network.hpp"
#include <cstdio>
#include <limits>

int main() {
    using namespace roads;
    settlement::Posting balance;
    assert(balance.prepare(11,5,10) && balance.debit==1 && balance.credit==15);
    assert(!balance.prepare(11,999999,2) && !balance.prepare(1,0,2));
    assert(balance.debit==1 && balance.credit==15);
    assert(settlement::need_score(35,false)==350 && settlement::need_score(35,true)==0);
    Plan p;
    p.nodes={{1200,1200},{8400,1200},{1200,6000},{8400,6000}};
    p.links={{0,1,false},{0,2,true},{2,3,true},{3,1,true}};
    p.shifts={{1,1,none,180,86400,0,20,1,35,5,3},
              {0,1,0,300,86400,9,3,2,15,5,4},
              {0,1,0,300,86400,10,3,2,30,5,5}};
    p.hunger=120; p.fatigue=180; p.meal=85; p.sleep=540; p.service=60; p.relief=70;
    Network n;
    assert(n.configure(p));
    assert(n.advance(600));
    const auto count=n.history().size();
    assert(!n.toggle(1) && !n.toggle(-1) && !n.toggle(4));
    assert(!n.advance(599) && !n.advance(std::numeric_limits<Tick>::max()));
    assert(n.time()==600 && n.history().size()==count);
    for(Count i=0;i<7;++i){
        Plan invalid=p;
        switch(i){
            case 0: invalid.shifts[1].price=-1; break;
            case 1: invalid.links[0].a=400; break;
            case 2: invalid.nodes[0].x=std::numeric_limits<Count>::max(); break;
            case 3: invalid.shifts[2].buyer=2; break;
            case 4: invalid.meal=0; break;
            case 5: invalid.shifts[0].end=86401; break;
            default: invalid.shifts[0].cash=101; break;
        }
        assert(!n.configure(invalid) && n.time()==600);
    }
    Network single;
    assert(single.configure(p));
    for(Tick t=1;t<=10000;++t){
        assert(single.advance(t));
        for(const auto& a:single.residents()){
            const auto q=single.position(a);
            assert(q.x>=1200 && q.x<=8500 && q.z>=1200 && q.z<=6500);
        }
    }
    assert(n.advance(10000));
    assert(n.residents()[0].cash==1 && n.residents()[1].cash==12 && n.residents()[2].cash==13);
    assert(n.residents()[1].owner==0 && n.residents()[2].owner==0);
    assert(n.history().size()==single.history().size());
    for(std::size_t i=0;i<n.history().size();++i){
        const auto& a=n.history()[i];
        const auto& b=single.history()[i];
        assert(a.tick==b.tick && a.amount==b.amount && a.kind==b.kind && a.actor==b.actor && a.target==b.target);
    }
    assert(n.advance(limit));
    std::printf("Native network checks passed, events=%zu actor_bytes=%zu\n",n.history().size(),sizeof(Actor));
}
