#pragma once
#include "encounter.hpp"
namespace melee {
using encounter::I;
using encounter::Tick;
enum class Command:I {observe,attack,interrupt};
enum class Event:I {none,charge,hit,chase};
struct Rule { I wind,active,recovery,memory; };
struct State { Tick start=-1,seen_until=0; bool spent=false,down=false; };
struct Input { Command command; bool ai,visible,reach,eligible,defeated; };
constexpr bool duration(I n){return n>=1 && n<=3600;}
inline bool valid(Rule r,State s,Tick t,bool ai){
 if(!duration(r.wind)||!duration(r.active)||!duration(r.recovery)||!duration(r.memory)||
    t<0||t>encounter::ceiling||s.start < -1||s.start>t||s.seen_until<0||
    s.seen_until>encounter::ceiling||s.seen_until>t+r.memory||(!ai&&s.seen_until))return false;
 if(s.down&&(s.seen_until||s.start!=-1))return false;
 if(s.start==-1)return !s.spent;
 const Tick age=t-s.start;
 return age<r.wind+r.active+r.recovery && (!s.spent||age>=r.wind);
}
inline Event advance(Rule r,State& s,Tick now,Input in){
 if(s.down||in.defeated){s={-1,0,false,true};return Event::none;}
 if(in.ai&&in.visible)s.seen_until=std::min(encounter::ceiling,now+r.memory);
 if(s.start>=0){
    const Tick age=now-s.start;
    if(age>=r.wind+r.active+r.recovery){s.start=-1;s.spent=false;}
    else {
        if(!in.eligible||in.command==Command::interrupt){
            s.start=-1;s.spent=false;
        }else if(!s.spent&&age>=r.wind&&age<r.wind+r.active&&in.reach){
            s.spent=true;
            return Event::hit;
        }
        return Event::none;
    }
 }
 if(in.command==Command::interrupt)return Event::none;
 if(in.eligible && (in.ai?(in.visible&&in.reach):in.command==Command::attack)){
    s.start=now;
    return Event::charge;
 }
 return in.ai&&now<s.seen_until&&!in.reach?Event::chase:Event::none;
}
}
