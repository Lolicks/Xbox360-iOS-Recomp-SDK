#pragma once
#include <AudioToolbox/AudioToolbox.h>
#include <cmath>

class Tone {
    AudioQueueRef queue_ = nullptr;
    static void finished(void*, AudioQueueRef, AudioQueueBufferRef) {}
public:
    Tone() = default;
    Tone(const Tone&) = delete;
    Tone& operator=(const Tone&) = delete;
    ~Tone() { stop(); }
    void stop() {
        if (queue_) AudioQueueDispose(queue_, true);
        queue_ = nullptr;
    }
    OSStatus play() {
        stop();
        AudioStreamBasicDescription fmt{48000, kAudioFormatLinearPCM,
            kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, 4, 1, 4, 1, 32, 0};
        OSStatus result = AudioQueueNewOutput(&fmt, finished, nullptr, nullptr,
                                              nullptr, 0, &queue_);
        if (result) return result;
        constexpr unsigned count = 3840;
        AudioQueueBufferRef buf = nullptr;
        result = AudioQueueAllocateBuffer(queue_, count * sizeof(float), &buf);
        if (result) return result;
        auto samples = static_cast<float*>(buf->mAudioData);
        for (unsigned i = 0; i < count; ++i)
            samples[i] = 0.1f * (1.f - float(i)/count) * std::sin(i * 0.086394f);
        buf->mAudioDataByteSize = count * sizeof(float);
        result = AudioQueueEnqueueBuffer(queue_, buf, 0, nullptr);
        if (!result) result = AudioQueueStart(queue_, nullptr);
        if (!result) result = AudioQueueStop(queue_, false);
        return result;
    }
};
