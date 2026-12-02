#include "log_store.h"

#include <utility>

namespace morpheus {

void LogStore::append(std::string line) {
    std::lock_guard lock(mutex_);
    lines_.push_back(std::move(line));
    scrollRequested_ = true;
}

std::vector<std::string> LogStore::snapshot() const {
    std::lock_guard lock(mutex_);
    return lines_;
}

bool LogStore::takeScrollRequest() {
    std::lock_guard lock(mutex_);
    return std::exchange(scrollRequested_, false);
}

} // namespace morpheus
