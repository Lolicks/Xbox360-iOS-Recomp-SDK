#include "sdk.hpp"
#include <cassert>
#include <thread>

int main() {
    sdk::Runtime rt(0x4000, 8);
    auto& m = rt.memory;
    m.store(0x4004,0xdeadbeef);
    assert(m.at(0x4004,4)[0] == 0xde && m.load(0x4004) == 0xdeadbeef);
    for (unsigned p : {0x3fffU,0x4005U,0xffffffffU}) {
        try { m.store(p,0); assert(false); }
        catch (const std::out_of_range&) {}
    }
    auto tick = [&]{
        for (int i=0; i<10000 && !rt.stop; ++i) {
            std::lock_guard guard(rt.lock);
            m.store(0x4000,m.load(0x4000)+1);
        }
    };
    auto start = rt.micros();
    std::thread a(tick), b(tick);
    a.join();
    b.join();
    assert(m.load(0x4000) == 20000 && rt.micros() >= start);
    sdk::Cpu c{};
    rt.services[0] = [](sdk::Cpu& s){ s.r[3] = 7; };
    rt.syscall(c);
    assert(c.r[3] == 7);
    c.r[0] = 1;
    bool logged = false;
    rt.log = [&](const char*) { logged = true; };
    try { rt.syscall(c); assert(false); }
    catch (const std::runtime_error&) {}
    assert(logged);
}
