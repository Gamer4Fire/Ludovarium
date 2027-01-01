#include "../engine/encounter.hpp"
#include <cassert>
#include <cstdio>
#include <limits>
int main(){
 using namespace encounter;
 std::vector<I> plan;
 assert(debit({2,4},5,plan)&&plan[0]==2&&plan[1]==3);
 for(I n:{0,-1,7,1000001,std::numeric_limits<I>::max()})assert(!debit({2,4},n,plan)&&plan[1]==3);
 assert(debit({1000000},1000000,plan)&&plan[0]==1000000);
 assert(!debit({1,0},1,plan)&&!debit({1000001},1,plan));
 Transition t{};
 assert(sample(Phase::enter,30,5,{false,0},true,t)&&t.fire&&t.contact.next==35);
 assert(sample(Phase::enter,30,10,t.contact,true,t)&&!t.fire);
 assert(sample(Phase::stay,30,30,t.contact,true,t)&&!t.fire);
 assert(sample(Phase::stay,30,35,t.contact,true,t)&&t.fire);
 assert(sample(Phase::exit,5,65,t.contact,false,t)&&t.fire);
 assert(sample(Phase::enter,1000000,ceiling-5,{false,0},true,t)&&t.contact.next==ceiling);
 for(I v:{-1,0,4,6,1000001})assert(!sample(Phase::stay,v,10,{false,0},true,t));
 std::puts("10C native debit and contacts passed");
}
