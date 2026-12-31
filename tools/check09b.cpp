#include "../engine/growth.hpp"
#include <cassert>
#include <limits>
#include <cstdio>
int main(){
    using namespace growth;
    using K=Kind;using T=Type;
    Plan p;View v;
    std::vector<Type> keys{T::skill,T::pool,T::level,T::perk,T::reward,T::chat,T::chat,T::chat};
    std::vector<Row> r{{K::skill,0,0,2},{K::pool,1,1,10},{K::term,1,0,2},{K::curve,2,2,100},
        {K::limit,2,2,1000},{K::award,4,2,1000000},{K::perk,3,3,1},{K::learn,5,3,1},
        {K::modifier,3,0,3},{K::need,3,2,2},{K::practice,6,0,2},{K::train,7,0,3},{K::spend,6,1,1}};
    std::vector<I> zero(r.size());
    assert(!p.configure(keys,r)&&p.evaluate(zero,-1,v)&&v.stats[2]==1&&v.stats[1]==14);
    assert(!p.evaluate(zero,5,v)&&p.evaluate(zero,4,v)&&v.stats[2]==1000&&v.points==999);
    assert(!p.evaluate(v.uses,4,v)&&p.evaluate(v.uses,5,v)&&v.stats[1]==20&&v.points==998);
    assert(!p.evaluate(v.uses,5,v)&&p.evaluate(v.uses,6,v)&&v.stats[0]==5&&v.drain==1);
    assert(p.evaluate(v.uses,6,v)&&v.stats[0]==6&&p.evaluate(v.uses,7,v)&&v.fee==3);
    for(auto x:{0,-1,1001,std::numeric_limits<I>::min(),std::numeric_limits<I>::max()}){
        auto bad=r;bad[4].value=x;assert(p.configure(keys,bad));
    }
    for(auto line:{Row{K::need,3,3,1},Row{K::need,3,0,1001},Row{K::cap,0,0,1},Row{K::limit,2,2,5},Row{K::spend,7,1,1000000},Row{K::award,99,2,5}}){
        auto bad=r;bad.push_back(line);assert(p.configure(keys,bad));
    }
    auto bad=r;bad[6].value=1000;assert(p.configure(keys,bad));
    bad=r;bad[4].value=1;bad[6].value=0;bad[9].value=1;
    assert(!p.configure(keys,bad)&&p.evaluate(zero,4,v)&&v.stats[2]==1&&v.xp==0);
    bad=r;bad[2].value=100;bad[1].value=1000000;assert(p.configure(keys,bad));
    zero[10]=std::numeric_limits<I>::max();assert(!p.evaluate(zero,-1,v));
    std::puts("09B native progression bounds and rollback passed");
}
