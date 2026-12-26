#pragma once
#include <array>
#include <atomic>
#include <chrono>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <functional>
#include <mutex>
#include <span>
#include <stdexcept>
#include <unordered_map>
#include <vector>

namespace sdk {
using namespace std::chrono;
using Word = std::uint64_t;
using Address = std::uint32_t;
using Vector = std::array<std::uint8_t,16>;

class Memory {
    Address base;
    std::vector<std::uint8_t> bytes;
public:
    Memory(Address start, std::size_t count) : base(start), bytes(count) {
        if (count > (Word{1} << 32) - start) throw std::invalid_argument("guest region");
    }
    std::span<std::uint8_t> at(Address p, std::size_t count) {
        const auto offset = p - base;
        if (p < base || offset > bytes.size() || count > bytes.size() - offset)
            throw std::out_of_range("guest address");
        return std::span(bytes).subspan(offset, count);
    }
    Address load(Address p) {
        Address n = 0;
        for (auto b : at(p, 4)) n = (n << 8) | b;
        return n;
    }
    void store(Address p, Address value) {
        for (auto &b : at(p, 4)) {
            b = value >> 24;
            value <<= 8;
        }
    }
    void storeVector(Address p, const Vector &v) {
        auto dst = at(p & ~15u, 16);
        for (unsigned i = 0; i < 16; ++i) dst[i] = v[i];
    }
};

inline Vector addBytes(Vector a, const Vector &b) {
    for (unsigned i = 0; i < 16; ++i) a[i] += b[i];
    return a;
}

struct Cpu {
    Word r[32]{}, lr{}, ctr{};
    Vector v[32]{};
    bool eq{};
};

// Configure before launching workers. Each worker owns a Cpu.
// Shared guest memory accesses require the caller's lock.
struct Runtime {
    Memory memory;
    std::recursive_mutex lock;
    std::atomic<bool> stop{false};
    const steady_clock::time_point epoch = steady_clock::now();
    std::unordered_map<Address, std::function<void(Cpu&)>> services;
    std::function<void(const char*)> log;
    Runtime(Address p, std::size_t length) : memory(p,length) {}
    auto micros() const {
        return duration_cast<microseconds>(steady_clock::now()-epoch).count();
    }
    void syscall(Cpu &cpu) {
        auto it = services.find(Address(cpu.r[0]));
        if (it == services.end()) {
            if (log) log("unknown syscall");
            throw std::runtime_error("unknown syscall");
        }
        it->second(cpu);
    }
};

// Only trusted host code supplies the path. Guest data cannot choose host paths.
inline void save(const std::filesystem::path &path, std::span<const std::uint8_t> data) {
    std::ofstream out;
    out.exceptions(std::ios::failbit | std::ios::badbit);
    out.open(path, std::ios::binary);
    out.write(reinterpret_cast<const char*>(data.data()), data.size());
    out.close();
}
}
