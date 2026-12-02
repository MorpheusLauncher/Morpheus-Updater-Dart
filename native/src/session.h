#pragma once

#include <atomic>
#include <memory>
#include <string>
#include <vector>

#include "log_store.h"
#include "platform.h"

namespace morpheus {

// One GUI window: owns the ImGui context, the platform window and the log.
//
// Lifecycle: start() creates everything, then renderFrame() is called in a
// loop (on a dedicated thread on Windows/Linux, from Dart via pump() on macOS)
// until the window is closed.
class Session {
public:
#ifdef __APPLE__
    static constexpr bool kRunsOnOwnThread = false; // Cocoa requires the main thread.
#else
    static constexpr bool kRunsOnOwnThread = true;
#endif

    Session(std::string title, std::vector<unsigned char> icon);

    bool open();
    void pump();
    void append(std::string line);
    bool isOpen() const { return open_; }

private:
    bool start();
    void renderLoop();
    bool renderFrame();
    void shutdown();

    std::string title_;
    std::vector<unsigned char> icon_;
    LogStore logs_;
    std::unique_ptr<Platform> platform_;
    std::atomic<bool> open_ = false;
};

} // namespace morpheus
