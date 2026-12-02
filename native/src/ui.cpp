#include "ui.h"

#include <array>
#include <string_view>

#include "imgui.h"

namespace morpheus::ui {
namespace {

// Base accent (#E040FB), used only at low opacity for the header and
// interactive elements. Surfaces, text and borders stay neutral grey.
constexpr ImVec4 kPurpleAccent{224 / 255.0f, 64 / 255.0f, 251 / 255.0f, 1.00f};
constexpr ImVec4 kBackground{kClearColor[0], kClearColor[1], kClearColor[2], 1.00f};
constexpr ImVec4 kText{0.92f, 0.92f, 0.92f, 1.00f};
constexpr ImVec4 kTextMuted{0.55f, 0.55f, 0.55f, 1.00f};
constexpr ImVec4 kPanel{0.08f, 0.08f, 0.08f, 1.00f};
constexpr ImVec4 kBorder{1.00f, 1.00f, 1.00f, 0.08f};
// Outline around the whole OS window; raise the alpha for more contrast.
constexpr ImVec4 kWindowBorder{1.00f, 1.00f, 1.00f, 0.18f};
constexpr float kWindowBorderSize = 1.0f;
constexpr ImVec4 kErrorColor{0.99f, 0.40f, 0.42f, 1.00f};
constexpr ImVec4 kSuccessColor{0.40f, 0.92f, 0.58f, 1.00f};

constexpr float kPadding = 10.0f;
constexpr float kCloseIconSize = 8.0f;

constexpr std::array kErrorPrefixes = {
    std::string_view{"Error"},
    std::string_view{"Extraction error"},
    std::string_view{"Warning"},
    std::string_view{"Failed"},
    std::string_view{"Cannot verify"},
    std::string_view{"Update failed"},
    std::string_view{"Relocation error"},
    std::string_view{"Shortcut creation error"},
};

constexpr std::array kSuccessPrefixes = {
    std::string_view{"Completed:"},
    std::string_view{"Extracted:"},
    std::string_view{"Version is up to date!"},
    std::string_view{"Launcher started!"},
    std::string_view{"All downloads and extractions completed!"},
    std::string_view{"version.txt updated"},
    std::string_view{"Dependencies installed successfully."},
    std::string_view{"Successfully created"},
};

constexpr ImVec4 accent(float alpha) {
    return {kPurpleAccent.x, kPurpleAccent.y, kPurpleAccent.z, alpha};
}

constexpr ImVec4 withAlpha(ImVec4 color, float alpha) {
    return {color.x, color.y, color.z, alpha};
}

template <std::size_t N>
bool startsWithAny(std::string_view line, const std::array<std::string_view, N> &prefixes) {
    for (const auto prefix : prefixes) {
        if (line.starts_with(prefix)) return true;
    }
    return false;
}

void drawLine(const std::string &line) {
    if (startsWithAny(line, kErrorPrefixes) || line.ends_with("not found!")) {
        ImGui::TextColored(kErrorColor, "%s", line.c_str());
    } else if (startsWithAny(line, kSuccessPrefixes)) {
        ImGui::TextColored(kSuccessColor, "%s", line.c_str());
    } else {
        ImGui::TextUnformatted(line.c_str());
    }
}

// Custom title bar: tinted strip, accent marker, title and a close button.
// Returns false when the close button is clicked.
bool drawHeader(const std::string &title) {
    ImDrawList *draw = ImGui::GetWindowDrawList();
    const ImVec2 origin = ImGui::GetWindowPos();
    const float width = ImGui::GetWindowWidth();
    const ImVec2 end{origin.x + width, origin.y + kHeaderHeight};

    draw->AddRectFilled(origin, end, ImGui::GetColorU32(accent(0.1f)));
    draw->AddLine({origin.x, end.y - 1.0f}, {end.x, end.y - 1.0f}, ImGui::GetColorU32(accent(0.35f)));

    // Accent marker before the title.
    const float markerHeight = kHeaderHeight * 0.45f;
    const float markerTop = origin.y + (kHeaderHeight - markerHeight) * 0.5f;
    draw->AddRectFilled({origin.x + kPadding, markerTop}, {origin.x + kPadding + 3.0f, markerTop + markerHeight}, ImGui::GetColorU32(accent(0.85f)));

    const float textY = (kHeaderHeight - ImGui::GetTextLineHeight()) * 0.5f;
    ImGui::SetCursorPos({kPadding + 11.0f, textY});
    ImGui::TextUnformatted(title.c_str());

    // Close button occupies a square at the right edge (excluded from drag area).
    ImGui::SetCursorPos({width - kHeaderHeight, 0.0f});
    const bool clicked = ImGui::InvisibleButton("##close", {kHeaderHeight, kHeaderHeight - 1.0f});
    const ImVec2 min = ImGui::GetItemRectMin();
    const ImVec2 max = ImGui::GetItemRectMax();
    if (ImGui::IsItemActive()) {
        draw->AddRectFilled(min, max, ImGui::GetColorU32(withAlpha(kErrorColor, 0.55f)));
    } else if (ImGui::IsItemHovered()) {
        draw->AddRectFilled(min, max, ImGui::GetColorU32(withAlpha(kErrorColor, 0.35f)));
    }

    const ImVec2 center{(min.x + max.x) * 0.5f, (min.y + max.y) * 0.5f};
    const float half = kCloseIconSize * 0.5f;
    const ImU32 iconColor = ImGui::GetColorU32(ImGui::IsItemHovered() ? kText : kTextMuted);
    draw->AddLine({center.x - half, center.y - half}, {center.x + half, center.y + half}, iconColor, 1.5f);
    draw->AddLine({center.x + half, center.y - half}, {center.x - half, center.y + half}, iconColor, 1.5f);

    return !clicked;
}

// Drawn on the foreground list so it sits above the header and the log panel.
void drawWindowBorder() {
    const ImVec2 size = ImGui::GetIO().DisplaySize;
    ImGui::GetForegroundDrawList()->AddRect({0.0f, 0.0f}, size, ImGui::GetColorU32(kWindowBorder), 0.0f, 0, kWindowBorderSize);
}

void drawLogPanel(LogStore &logs) {
    const ImVec2 windowSize = ImGui::GetWindowSize();
    ImGui::SetCursorPos({kPadding, kHeaderHeight + kPadding});
    const ImVec2 panelSize{windowSize.x - kPadding * 2.0f, windowSize.y - kHeaderHeight - kPadding * 2.0f};

    ImGui::PushStyleVar(ImGuiStyleVar_WindowPadding, {kPadding, 8.0f});
    if (ImGui::BeginChild("##logs", panelSize, ImGuiChildFlags_Borders | ImGuiChildFlags_AlwaysUseWindowPadding)) {
        ImGui::PushTextWrapPos(0.0f);
        for (const auto &line : logs.snapshot()) {
            drawLine(line);
        }
        ImGui::PopTextWrapPos();
        if (logs.takeScrollRequest()) ImGui::SetScrollHereY(1.0f);
    }
    ImGui::EndChild();
    ImGui::PopStyleVar();
}

} // namespace

void applyTheme() {
    ImGui::StyleColorsDark();

    // Only what the updater window uses: a root window, a child panel with
    // wrapped text and its scrollbar. Everything is square-cornered.
    ImGuiStyle &style = ImGui::GetStyle();
    style.WindowPadding = {0.0f, 0.0f};
    style.WindowBorderSize = 0.0f;
    style.WindowRounding = 0.0f;
    style.ChildRounding = 0.0f;
    style.ChildBorderSize = 1.0f;
    style.ItemSpacing = {8.0f, 3.0f};
    style.ScrollbarSize = 8.0f;
    style.ScrollbarRounding = 0.0f;

    ImVec4 *colors = style.Colors;
    colors[ImGuiCol_Text] = kText;
    colors[ImGuiCol_WindowBg] = kBackground;
    colors[ImGuiCol_ChildBg] = kPanel;
    colors[ImGuiCol_Border] = kBorder;
    colors[ImGuiCol_BorderShadow] = {0.0f, 0.0f, 0.0f, 0.0f};

    colors[ImGuiCol_ScrollbarBg] = {0.0f, 0.0f, 0.0f, 0.0f};
    colors[ImGuiCol_ScrollbarGrab] = accent(0.25f);
    colors[ImGuiCol_ScrollbarGrabHovered] = accent(0.40f);
    colors[ImGuiCol_ScrollbarGrabActive] = accent(0.55f);
}

bool isDragArea(int x, int y, int clientWidth) {
    return x >= 0 && x < clientWidth - static_cast<int>(kHeaderHeight) && y >= 0 && y < static_cast<int>(kHeaderHeight);
}

bool drawFrame(const std::string &title, LogStore &logs) {
    constexpr ImGuiWindowFlags flags = ImGuiWindowFlags_NoTitleBar | ImGuiWindowFlags_NoResize | ImGuiWindowFlags_NoMove |
                                       ImGuiWindowFlags_NoCollapse | ImGuiWindowFlags_NoSavedSettings |
                                       ImGuiWindowFlags_NoScrollbar | ImGuiWindowFlags_NoScrollWithMouse |
                                       ImGuiWindowFlags_NoBringToFrontOnFocus;

    ImGui::SetNextWindowPos(ImVec2(0, 0));
    ImGui::SetNextWindowSize(ImGui::GetIO().DisplaySize);

    ImGui::Begin("##morpheus_updater", nullptr, flags);
    const bool open = drawHeader(title);
    drawLogPanel(logs);
    drawWindowBorder();
    ImGui::End();

    return open;
}

} // namespace morpheus::ui
