// Network member definitions. Only continuous calendars use the midnight codec.
    Count bank_cash() const { return stored_cash; }
    Count bank_food() const { return stored_food; }
    bool store(Count direction,Count amount) {
        if(!ongoing() || direction<0 || direction>3) return false;
        auto& carried=direction<2?wallet:provisions;
        auto& bank=direction<2?stored_cash:stored_food;
        auto& src=(direction%2)?bank:carried;
        auto& dst=(direction%2)?carried:bank;
        settlement::Posting entry;
        if(!entry.prepare(src,dst,amount)) return false;
        src=entry.debit;
        dst=entry.credit;
        return true;
    }
private:
    // Reconstruct economic state from finite, non-circulating receipts.
    bool apply_receipt(const Event& e) {
        if(!index(e.actor,actors.size()) || e.tick<0 || e.tick>now ||
           (!receipts.empty() && e.tick<receipts.back().tick)) return false;
        auto& a=actors[e.actor];
        const auto& s=plan.shifts[e.actor];
        if(e.kind==Kind::purchase || e.kind==Kind::eat){
            if(e.amount!=1 || !a.food) return false;
            if(e.kind==Kind::purchase){
                if(!wallet || e.target!=none) return false;
                --wallet; ++a.cash; ++provisions;
            } else {
                if(!index(e.target,plan.nodes.size())) return false;
                ++meals;
            }
            --a.food;
        } else {
            if(e.target!=s.buyer || s.buyer==none || e.amount!=s.price ||
               e.kind!=(s.work?Kind::wage:Kind::sale) || a.owner!=e.actor) return false;
            auto& buyer=actors[s.buyer];
            if(buyer.cash<s.price) return false;
            buyer.cash-=s.price; a.cash+=s.price;
            if(!s.work) a.owner=s.buyer;
            ++buyer.revision;
        }
        ++a.revision;
        receipts.push_back(e);
        return true;
    }
    bool read_image(const std::vector<Tick>& v) {
        constexpr std::size_t width=18;
        const auto head=5+plan.links.size()+width*actors.size();
        if(v.size()<head || v.size()>40000 || v[0]!=1 || v[1]<day || v[1]>limit-3*day ||
           v[1]%day || v[2]<0 || v[2]>512*(v[1]/day) || (v.size()-head)%5) return false;
        now=base=v[1]; changes=v[2];
        events.clear();
        for(auto value:v) if(value< -1 || value>limit) return false;
        for(auto j=head;j<v.size();j+=5){
            if(v[j+1]>24 || v[j+2]>24 || v[j+3]>19 || v[j+4]>100 ||
               !apply_receipt({v[j],static_cast<Id>(v[j+1]),static_cast<Id>(v[j+2]),
                   static_cast<Kind>(v[j+3]),static_cast<Count>(v[j+4])})) return false;
        }
        if(v[3]<0 || v[3]>wallet || v[4]<0 || v[4]>provisions) return false;
        stored_cash=static_cast<Count>(v[3]); stored_food=static_cast<Count>(v[4]);
        wallet-=stored_cash; provisions-=stored_food;
        std::size_t j=5;
        for(auto& link:plan.links){
            if(v[j]<0 || v[j]>1) return false;
            link.open=v[j++]!=0;
        }
        for(Id i=0;i<count();++i,j+=width){
            auto& a=actors[i];
            const auto& s=plan.shifts[i];
            for(std::size_t k=0;k<14;++k) if(v[j+k]>22000) return false;
            auto get=[&](std::size_t k){return static_cast<Count>(v[j+k]);};
            a.node=get(0); a.lane=get(1); a.trading=get(2);
            a.hunger=get(3); a.fatigue=get(4);
            a.from={get(5),get(6)}; a.to={get(7),get(8)};
            if(!index(a.node,plan.nodes.size()) || get(9)<0 || get(9)>static_cast<Count>(Job::await) ||
               a.hunger<0 || a.hunger>100 || a.fatigue<0 || a.fatigue>100 ||
               get(10)<0 || get(10)>127 || get(11)!=a.owner || get(12)!=a.cash || get(13)!=a.food) return false;
            a.job=static_cast<Job>(get(9));
            const auto flags=get(10);
            a.active=(flags&1)!=0; a.left=(flags&2)!=0; a.arrived=(flags&4)!=0;
            a.sold=(flags&8)!=0; a.retired=(flags&16)!=0; a.returning=(flags&32)!=0; a.empty=(flags&64)!=0;
            a.start=v[j+14]; a.due=v[j+15]; a.offset=v[j+16];
            if(v[j+17]!=a.revision || a.start<0 || a.start>now || a.offset<0 || a.offset%day ||
               a.offset>now+day || (a.retired && (s.work || s.buyer==none || a.node!=s.home || a.due)) ||
               (a.sold && (s.buyer==none || (!s.work && a.owner!=s.buyer)))) return false;
            const bool moving=a.job==Job::travel || a.job==Job::walk;
            const bool timed=moving || a.job==Job::rest || a.job==Job::eat || a.job==Job::trade;
            if((a.due!=0)!=timed || (timed && (a.due<=now || a.due>now+5000)) ||
               (a.lane!=none)!=(a.job==Job::travel) || (a.job==Job::trade && s.buyer==none) ||
               (a.trading!=none && (!index(a.trading,actors.size()) || a.job!=Job::post))) return false;
            const auto origin=plan.nodes[a.node];
            if(a.job==Job::travel){
                if(!index(a.lane,plan.links.size()) || !plan.links[a.lane].open || other(a.lane,a.node)==none ||
                   distance(a.from,origin) || distance(a.to,plan.nodes[other(a.lane,a.node)])) return false;
                for(Id k=0;k<i;++k) if(actors[k].lane==a.lane) return false;
            } else {
                for(auto point:{a.from,a.to})
                    if((point.x!=origin.x && point.x!=origin.x+100) ||
                       (point.z!=origin.z && point.z!=origin.z+100 && point.z!=origin.z+s.berth*100)) return false;
            }
            if(moving && a.from.x!=a.to.x && a.from.z!=a.to.z) return false;
            const auto length=distance(a.from,a.to);
            if(!moving && length) return false;
            if(timed && a.due-a.start!=(moving?length/4:a.job==Job::rest?plan.sleep:
                a.job==Job::eat?plan.meal:plan.service)) return false;
        }
        for(Id i=0;i<count();++i){
            const auto& a=actors[i];
            if(a.job==Job::trade && actors[plan.shifts[i].buyer].trading!=i) return false;
            if(a.trading!=none && (actors[a.trading].job!=Job::trade || plan.shifts[a.trading].buyer!=i)) return false;
        }
        return true;
    }
public:
    bool resume(const std::vector<Tick>& image) {
        Network candidate;
        if(!ongoing() || !candidate.configure(plan) || !candidate.read_image(image)) return false;
        *this=std::move(candidate);
        return true;
    }
    std::vector<Tick> checkpoint() {
        if(!ongoing() || now!=base+day) return {};
        std::vector<Tick> data{1,now,changes,stored_cash,stored_food};
        for(const auto& link:plan.links) data.push_back(link.open);
        for(const auto& a:actors){
            const Count flags=a.active+2*a.left+4*a.arrived+8*a.sold+16*a.retired+32*a.returning+64*a.empty;
            data.insert(data.end(),{a.node,a.lane,a.trading,a.hunger,a.fatigue,a.from.x,a.from.z,a.to.x,a.to.z,
                static_cast<Count>(a.job),flags,a.owner,a.cash,a.food,a.start,a.due,a.offset,a.revision});
        }
        for(const auto& e:receipts)
            data.insert(data.end(),{e.tick,e.actor,e.target,static_cast<Count>(e.kind),e.amount});
        if(!resume(data)) return {};
        return data;
    }
