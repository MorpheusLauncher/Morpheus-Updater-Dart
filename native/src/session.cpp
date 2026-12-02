#include "session.h"

#include <chrono>
#include <future>
#include <thread>

#include "imgui.h"
#include "ui.h"

namespace morpheus {
namespace {

constexpr auto kFrameInterval = std::chrono::milliseconds(5);

} // namespace

Session::Session(std::string title, std::vector<unsigned char> icon) : title_(std::move(title)), icon_(std::move(icon)) {}

bool Session::open() {
    if (!kRunsOnOwnThread) return start();

    std::promise<bool> started;
    auto result = started.get_future();
    std::thread([this, &started] {
        started.set_value(start());
        renderLoop();
    }).detach();
    return result.get();
}

void Session::pump() {
    if (platform_ && !renderFrame()) shutdown();
}

void Session::append(std::string line) {
    logs_.append(std::move(line));
}

bool Session::start() {
    ImGui::CreateContext();
    ImGui::GetIO().IniFilename = nullptr;
    ui::applyTheme();

    platform_ = Platform::create({title_, ui::kWindowWidth, ui::kWindowHeight, icon_});
    if (!platform_) {
        ImGui::DestroyContext();
        return false;
    }
    open_ = true;
    return true;
}

void Session::renderLoop() {
    while (isOpen()) {
        pump();
        std::this_thread::sleep_for(kFrameInterval);
    }
}

bool Session::renderFrame() {
    if (!platform_->beginFrame()) return false;
    const bool keepOpen = ui::drawFrame(title_, logs_);
    platform_->endFrame();
    return keepOpen;
}

void Session::shutdown() {
    platform_.reset();
    ImGui::DestroyContext();
    open_ = false;
}

} // namespace morpheus
