#pragma once

#include <memory>
#include <span>
#include <string>

namespace morpheus {

struct WindowOptions {
    std::string title;
    int width;
    int height;
    std::span<const unsigned char> icon;
};

class Platform {
public:
    static std::unique_ptr<Platform> create(const WindowOptions &options);

    virtual ~Platform() = default;

    virtual bool beginFrame() = 0;
    virtual void endFrame() = 0;
};

} // namespace morpheus
