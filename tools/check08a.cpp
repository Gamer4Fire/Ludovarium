#include "../engine/story.hpp"
#include <cassert>
#include <cstdio>
#include <limits>
using namespace story;
int main(){
    World w;
    w.refs={Resource::person,Resource::skill,Resource::place};
    Node ask{Kind::reply,0,1,0,Test::skill,1,4,Mark::step,Effect::pay,0,2,0};
    w.graph={Node{},Node{Kind::ending},ask};
    Machine m;
    assert(!m.configure(w));
    const Request q{{2,230,4},270,2,true};
    auto poor=q;
    poor.funds=1;
    assert(m.check(poor)==Reason::funds);
    poor=q; poor.distance_cm=271;
    assert(m.check(poor)==Reason::distant);
    poor=q; poor.entry.observation=3;
    assert(m.check(poor)==Reason::condition);
    assert(!m.execute(q,[](const Node&){return false;}) && m.history().empty());
    Id cash=0;
    auto pay=[&](const Node& n){cash+=n.amount;return true;};
    assert(m.execute(q,pay) && !m.execute(q,pay) && cash==2);
    assert(!m.restore({q.entry,q.entry},230) && m.stage()==1);
    assert(!m.restore({q.entry},229) && m.restore({q.entry},230));
    assert(!m.execute(q,pay));
    for(Id value:{-1,0,1001,std::numeric_limits<Id>::max()}){
        auto bad=w; bad.graph[2].amount=value;
        assert(m.configure(bad)>0 && m.stage()==1);
    }
    auto bad=w; bad.graph.push_back(ask);
    assert(m.configure(bad)==-3);
    bad=w; bad.graph.push_back(Node{Kind::stage});
    assert(m.configure(bad)==-4);
    bad=w; bad.graph[2].ref=2;
    assert(m.configure(bad)>0);
    bad=w; bad.network=true;
    assert(m.configure(bad)>0);
    bad=w; bad.graph[2].test=static_cast<Test>(100);
    assert(m.configure(bad)>0);
    puts("08A native story checks passed");
}
