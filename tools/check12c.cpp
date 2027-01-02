#include "../engine/construction.hpp"
#include <cassert>
#include <cstdio>
#include <set>
#include <numeric>
int main(){
    using namespace construction;
    I total=0;
    for(I w=5;w<=12;++w) for(I h=5;h<=12;++h)
    for(I d=2;d<=w-2;++d) for(I a=0;a<=w-2;++a)
    for(I i=0;i<8;++i) {
        const auto plan=build({w,h,d,a,i%2,(i/2)%2,i/4});
        if(a==1){ assert(plan.parts.empty());continue; }
        std::set<I> ids;
        std::int64_t volume=0;
        for(const auto &b:plan.parts){
            assert(ids.insert(b.id).second && b.width>0 && b.depth>0 && b.height>0);
            volume+=std::int64_t{b.width}*b.depth*b.height;
            if(b.z==100*h && b.bottom<240) assert(b.x+b.width/2<=100*d-100 || b.x-b.width/2>=100*d+100);
        }
        assert(volume==std::accumulate(plan.cubic_cm.begin(),plan.cubic_cm.end(),std::int64_t{}));
        ++total;
    }
    for(I bad:{INT32_MIN,-1,13,INT32_MAX}){
        assert(build({bad,5,2,0,0,0,0}).parts.empty());
        assert(build({5,5,bad,0,0,0,0}).parts.empty());
        assert(build({5,5,2,0,bad,0,0}).parts.empty());
    }
    std::printf("Construction contracts passed %d plans\n",total);
}
