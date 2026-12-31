#include "../engine/civic.hpp"
#include <cassert>
#include <cstdio>
#include <limits>
using namespace civic;
int main(){
    std::vector<Type> actors={Type::player,Type::person,Type::person,Type::property,Type::service,Type::reply,Type::chat,Type::faction,Type::faction};
    std::vector<Record> rules={{Rule::ranks,7,7,3},{Rule::ranks,8,8,2},{Rule::relation,7,8,-100},{Rule::member,1,7,2},
        {Rule::clearance,3,7,1},{Rule::witness,3,1,4},{Rule::report,1,2,-85},{Rule::promote,5,7,1},{Rule::needEvidence,6,2,1},{Rule::serviceScore,4,7,-5}};
    Community c;
    std::vector<Event> log={{Action::steal,3,0,1},{Action::steal,3,1,2}};
    assert(!c.load(actors,rules,log,2)&&!c.knows(1,1)&&c.knows(1,2)&&!c.knows(2,2)&&!c.eligible(6)&&!c.eligible(4));
    assert(c.relation(7,8)==-100&&!c.relation(8,7));
    log.push_back({Action::notify,2,2,2});
    log.push_back({Action::choice,5,0,3});
    log.push_back({Action::take,3,0,4});
    assert(!c.load(actors,rules,log,4)&&c.eligible(6)&&c.rank(0,7)==1&&c.factions().at(7).wider==-85);
    for(auto x:{std::numeric_limits<Id>::min(),-101,101,std::numeric_limits<Id>::max()}){
        auto bad=rules;bad.push_back({Rule::local,7,7,x});assert(c.load(actors,bad,{},0)!=0&&c.rank(0,7)==1);
    }
    for(auto e:{Event{Action::notify,1,2,4},Event{Action::notify,2,2,4},Event{Action::choice,5,0,4},Event{Action::steal,3,1,4},Event{Action::take,3,0,1},Event{Action::take,3,0,std::numeric_limits<Tick>::max()}}){
        auto bad=log;bad.push_back(e);assert(c.load(actors,rules,bad,4)!=0);
    }
    auto bad=rules;bad.push_back({Rule::member,1,8,1});assert(c.load(actors,bad,{},0)==-3);
    bad=rules;bad.push_back({Rule::member,1,7,3});assert(c.load(actors,bad,{},0)>0);
    bad=rules;bad.push_back({Rule::relation,7,99,1});assert(c.load(actors,bad,{},0)>0);
    log.assign(256,Event{Action::steal,3,1,0});
    assert(!c.load(actors,rules,log,0)&&c.factions().at(7).local==-100);
    log.push_back({Action::steal,3,0,1});assert(c.load(actors,rules,log,1)!=0);
    std::puts("09A typed faction replay, extreme values, conflicts and evidence passed");
}