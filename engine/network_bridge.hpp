#pragma once
#include "network.hpp"

class RoadNetwork : public RefCounted {
    GDCLASS(RoadNetwork, RefCounted)
    roads::Network world;
    static bool integer(const Variant& v, roads::Tick& out) {
        if(v.get_type()!=Variant::INT) return false;
        out=static_cast<int64_t>(v);
        return out>=-1 && out<=roads::limit;
    }
protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("configure","fields"),&RoadNetwork::configure);
        ClassDB::bind_method(D_METHOD("advance","tick"),&RoadNetwork::advance);
        ClassDB::bind_method(D_METHOD("purchase","actor","x","z"),&RoadNetwork::purchase);
        ClassDB::bind_method(D_METHOD("toggle","edge"),&RoadNetwork::toggle);
        ClassDB::bind_method(D_METHOD("snapshot","offset"),&RoadNetwork::snapshot);
        ClassDB::bind_method(D_METHOD("checkpoint"),&RoadNetwork::checkpoint);
        ClassDB::bind_method(D_METHOD("resume","values"),&RoadNetwork::resume);
        ClassDB::bind_method(D_METHOD("store","direction","amount"),&RoadNetwork::store);
    }
public:
    Array checkpoint() {
        Array result;
        for(auto v:world.checkpoint()) result.push_back(v);
        return result;
    }
    bool resume(const Array& values) {
        if(values.size()>40000) return false;
        std::vector<roads::Tick> image;
        for(int64_t i=0;i<values.size();++i){
            roads::Tick v{};
            if(!integer(values[i],v)) return false;
            image.push_back(v);
        }
        return world.resume(image);
    }
    bool store(const Variant& direction,const Variant& amount) {
        roads::Tick d{},n{};
        if(!integer(direction,d) || !integer(amount,n) || d<0 || d>3 || n<1 || n>1000000) return false;
        return world.store(static_cast<roads::Count>(d),static_cast<roads::Count>(n));
    }
    bool configure(const Array& fields) {
        if(fields.size()<9 || fields.size()>395) return false;
        std::vector<roads::Count> values;
        for(int64_t i=0;i<fields.size();++i){
            roads::Tick v{};
            if(!integer(fields[i],v) || v>86400) return false;
            values.push_back(static_cast<roads::Count>(v));
        }
        const auto n=values[0],m=values[1],k=values[2];
        const auto base=9+2*n+3*m+11*k;
        const bool cycle=fields.size()==base+2+k;
        if(n<2 || m<1 || k<1 || (!cycle && fields.size()!=base)) return false;
        roads::Plan p;
        p.hunger=values[3]; p.fatigue=values[4]; p.meal=values[5];
        p.sleep=values[6]; p.service=values[7]; p.relief=values[8];
        std::size_t pos=9;
        for(roads::Id i=0;i<n;++i,pos+=2) p.nodes.push_back({values[pos],values[pos+1]});
        for(roads::Id i=0;i<m;++i,pos+=3){
            if(values[pos+2]<0 || values[pos+2]>1) return false;
            p.links.push_back({values[pos],values[pos+1],values[pos+2]==1});
        }
        for(roads::Id i=0;i<k;++i,pos+=11){
            p.shifts.push_back({values[pos],values[pos+1],values[pos+2],values[pos+3],values[pos+4],
                values[pos+5],values[pos+6],values[pos+7],values[pos+8],values[pos+9],values[pos+10]});
        }
        if(cycle){
            p.days=values[pos++]; p.pocket=values[pos++];
            if(!p.days) return false;
            for(auto& shift:p.shifts){
                if(values[pos]<0 || values[pos]>1) return false;
                shift.work=values[pos++]==1;
            }
        }
        return world.configure(p);
    }
    bool advance(const Variant& tick) {
        roads::Tick value{};
        return integer(tick,value) && world.advance(value);
    }
    bool purchase(const Variant& actor,const Variant& x,const Variant& z) {
        roads::Tick id{},px{},pz{};
        if(!integer(actor,id) || !integer(x,px) || !integer(z,pz) || id>=24 || px>20000 || pz>20000) return false;
        return world.purchase(static_cast<roads::Id>(id),{static_cast<roads::Count>(px),static_cast<roads::Count>(pz)});
    }
    bool toggle(const Variant& edge) {
        roads::Tick value{};
        return integer(edge,value) && value<24 && world.toggle(static_cast<roads::Id>(value));
    }
    Array snapshot(const Variant& offset) const {
        roads::Tick start{};
        if(!integer(offset,start) || start<0 || start>static_cast<roads::Tick>(world.history().size())) return {};
        Array result, rows, log;
        for(const auto& a:world.residents()){
            const auto p=world.position(a);
            rows.push_back(Array::make(p.x,p.z,a.cash,a.food,a.hunger,a.fatigue,a.revision,
                a.node,a.lane,a.owner,static_cast<roads::Count>(a.job),a.due,a.sold));
        }
        for(auto i=static_cast<std::size_t>(start);i<world.history().size();++i){
            const auto& e=world.history()[i];
            log.push_back(Array::make(e.tick,e.actor,static_cast<roads::Count>(e.kind),e.target,e.amount));
        }
        return Array::make(world.time(),world.eaten(),rows,log,world.coins(),world.food(),world.bank_cash(),world.bank_food());
    }
};
