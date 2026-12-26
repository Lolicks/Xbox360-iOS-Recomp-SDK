#include "sdk.hpp"
#include <cassert>
namespace sdk { void run_guest(Runtime&,Cpu&); }
extern "C" int guest_demo();
int main() {
    sdk::Runtime rt(0x130000,32);
    sdk::Cpu c{};
    c.r[4] = 0x130000;
    sdk::run_guest(rt,c);
    rt.memory.store(0x130004,c.r[3]);
    sdk::save("build/native.bin",rt.memory.at(0x130000,32));
    assert(guest_demo() == 42);
    for (auto v : rt.memory.at(0x130010,16)) assert(v == 7);
}
