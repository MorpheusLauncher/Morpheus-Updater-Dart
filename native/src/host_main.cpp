// macOS entry point. Cocoa only works on the process main thread, and the Dart
// VM keeps that thread for itself (main() runs on a pool thread), so on macOS
// the window lives in this helper process instead of a library loaded via FFI.
// The Dart side is lib/src/platforms/macos/process_window.dart.
//
// Usage:  morpheus_ui <title> [<icon.ico>]
// stdin:  one log line per line; '\' and newlines escaped as "\\" and "\n".
// stdout: "ready" once the window is open (exit code 1 if it cannot be).
// Exits when the window is closed or stdin ends (the updater has quit).

#include <atomic>
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <fstream>
#include <iostream>
#include <iterator>
#include <string>
#include <thread>
#include <vector>

#include "session.h"

namespace {

constexpr auto kFrameInterval = std::chrono::milliseconds(5);

std::string unescape(const std::string &line) {
    std::string result;
    result.reserve(line.size());
    for (std::size_t i = 0; i < line.size(); ++i) {
        if (line[i] == '\\' && i + 1 < line.size()) {
            const char next = line[++i];
            result += next == 'n' ? '\n' : next;
        } else {
            result += line[i];
        }
    }
    return result;
}

std::vector<unsigned char> readFile(const char *path) {
    std::ifstream file(path, std::ios::binary);
    return {std::istreambuf_iterator<char>(file), std::istreambuf_iterator<char>()};
}

} // namespace

int main(int argc, char **argv) {
    morpheus::Session session(argc > 1 ? argv[1] : "", argc > 2 ? readFile(argv[2]) : std::vector<unsigned char>{});
    if (!session.open()) return 1;
    std::cout << "ready" << std::endl;

    std::atomic<bool> inputClosed = false;
    std::thread([&session, &inputClosed] {
        std::string line;
        while (std::getline(std::cin, line)) session.append(unescape(line));
        inputClosed = true;
    }).detach();

    while (session.isOpen() && !inputClosed) {
        session.pump();
        std::this_thread::sleep_for(kFrameInterval);
    }
    // Skip static destructors: the reader thread may still be blocked on stdin.
    std::fflush(stdout);
    std::_Exit(0);
}
