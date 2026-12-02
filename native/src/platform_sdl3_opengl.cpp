#include "platform.h"

#include <SDL3/SDL.h>
#include <SDL3/SDL_opengl.h>

#include "imgui.h"
#include "imgui_impl_opengl3.h"
#include "imgui_impl_sdl3.h"
#include "ui.h"

namespace morpheus {
namespace {

SDL_HitTestResult SDLCALL hitTest(SDL_Window *window, const SDL_Point *point, void *) {
    int width = 0;
    SDL_GetWindowSize(window, &width, nullptr);
    return ui::isDragArea(point->x, point->y, width) ? SDL_HITTEST_DRAGGABLE : SDL_HITTEST_NORMAL;
}

class Sdl3OpenGlPlatform final : public Platform {
public:
    bool initialize(const WindowOptions &options);
    ~Sdl3OpenGlPlatform() override;

    bool beginFrame() override;
    void endFrame() override;

private:
    bool createContext();

    SDL_Window *window_ = nullptr;
    SDL_GLContext context_ = nullptr;
    bool isGles_ = false;
    bool backendsReady_ = false;
    bool running_ = true;
};

bool Sdl3OpenGlPlatform::initialize(const WindowOptions &options) {
    if (!SDL_Init(SDL_INIT_VIDEO)) return false;

    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_DOUBLEBUFFER, 1);

    window_ = SDL_CreateWindow(options.title.c_str(), options.width, options.height, SDL_WINDOW_OPENGL | SDL_WINDOW_BORDERLESS | SDL_WINDOW_HIGH_PIXEL_DENSITY);
    if (!window_ || !createContext()) return false;

    SDL_SetWindowHitTest(window_, hitTest, nullptr);
    SDL_GL_SetSwapInterval(1);

    ImGui_ImplSDL3_InitForOpenGL(window_, context_);
    ImGui_ImplOpenGL3_Init(isGles_ ? "#version 300 es" : "#version 330 core");
    backendsReady_ = true;
    return true;
}

bool Sdl3OpenGlPlatform::createContext() {
    context_ = SDL_GL_CreateContext(window_);
    if (!context_) {
        SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_ES);
        SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
        SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 0);
        context_ = SDL_GL_CreateContext(window_);
        isGles_ = context_ != nullptr;
    }
    return context_ && SDL_GL_MakeCurrent(window_, context_);
}

Sdl3OpenGlPlatform::~Sdl3OpenGlPlatform() {
    if (backendsReady_) {
        ImGui_ImplOpenGL3_Shutdown();
        ImGui_ImplSDL3_Shutdown();
    }
    if (context_) SDL_GL_DestroyContext(context_);
    if (window_) SDL_DestroyWindow(window_);
    SDL_Quit();
}

bool Sdl3OpenGlPlatform::beginFrame() {
    SDL_Event event;
    while (SDL_PollEvent(&event)) {
        ImGui_ImplSDL3_ProcessEvent(&event);
        if (event.type == SDL_EVENT_QUIT || event.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) running_ = false;
    }
    if (!running_) return false;

    ImGui_ImplOpenGL3_NewFrame();
    ImGui_ImplSDL3_NewFrame();
    ImGui::NewFrame();
    return true;
}

void Sdl3OpenGlPlatform::endFrame() {
    ImGui::Render();
    int width = 0;
    int height = 0;
    SDL_GetWindowSizeInPixels(window_, &width, &height);
    glViewport(0, 0, width, height);
    glClearColor(ui::kClearColor[0], ui::kClearColor[1], ui::kClearColor[2], ui::kClearColor[3]);
    glClear(GL_COLOR_BUFFER_BIT);
    ImGui_ImplOpenGL3_RenderDrawData(ImGui::GetDrawData());
    SDL_GL_SwapWindow(window_);
}

} // namespace

std::unique_ptr<Platform> Platform::create(const WindowOptions &options) {
    auto platform = std::make_unique<Sdl3OpenGlPlatform>();
    if (!platform->initialize(options)) return nullptr;
    return platform;
}

} // namespace morpheus
