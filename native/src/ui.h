#pragma once

#include <string>

#include "log_store.h"

namespace morpheus::ui {

constexpr int kWindowWidth = 600;
constexpr int kWindowHeight = 400;
constexpr float kHeaderHeight = 30.0f;
constexpr float kClearColor[4] = {0.06f, 0.06f, 0.06f, 1.0f};

void applyTheme();
bool isDragArea(int x, int y, int clientWidth);
// Draws the whole window for one frame; returns false when the user closes it.
bool drawFrame(const std::string &title, LogStore &logs);

} // namespace morpheus::ui
