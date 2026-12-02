#pragma once

#include <mutex>
#include <string>
#include <vector>

namespace morpheus {

class LogStore {
public:
    void append(std::string line);
    std::vector<std::string> snapshot() const;
    bool takeScrollRequest();

private:
    mutable std::mutex mutex_;
    std::vector<std::string> lines_;
    bool scrollRequested_ = false;
};

} // namespace morpheus
