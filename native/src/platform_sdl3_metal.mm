#include "platform.h"

#include <SDL3/SDL.h>
#include <SDL3/SDL_metal.h>

#import <Cocoa/Cocoa.h>
#import <Metal/Metal.h>
#import <QuartzCore/CAMetalLayer.h>

#include "imgui.h"
#include "imgui_impl_metal.h"
#include "imgui_impl_sdl3.h"
#include "ui.h"

namespace morpheus {
namespace {

SDL_HitTestResult SDLCALL hitTest(SDL_Window *window, const SDL_Point *point, void *) {
    int width = 0;
    SDL_GetWindowSize(window, &width, nullptr);
    return ui::isDragArea(point->x, point->y, width) ? SDL_HITTEST_DRAGGABLE : SDL_HITTEST_NORMAL;
}

// The helper process is not an app bundle, so the Dock would show a generic
// icon: use the updater's .ico (NSImage reads the ICO format).
void setDockIcon(std::span<const unsigned char> ico) {
    if (ico.empty()) return;
    @autoreleasepool {
        NSData *data = [NSData dataWithBytes:ico.data() length:ico.size()];
        NSImage *image = [[NSImage alloc] initWithData:data];
        if (image) [NSApp setApplicationIconImage:image];
    }
}

class Sdl3MetalPlatform final : public Platform {
public:
    bool initialize(const WindowOptions &options);
    ~Sdl3MetalPlatform() override;

    bool beginFrame() override;
    void endFrame() override;

private:
    bool createDevice();

    SDL_Window *window_ = nullptr;
    SDL_MetalView view_ = nullptr;
    id<MTLDevice> device_ = nil;
    id<MTLCommandQueue> queue_ = nil;
    CAMetalLayer *layer_ = nil;
    MTLRenderPassDescriptor *pass_ = nil;
    id<CAMetalDrawable> drawable_ = nil;
    bool backendsReady_ = false;
    bool running_ = true;
};

bool Sdl3MetalPlatform::initialize(const WindowOptions &options) {
    if (!SDL_Init(SDL_INIT_VIDEO)) return false;

    window_ = SDL_CreateWindow(options.title.c_str(), options.width, options.height, SDL_WINDOW_METAL | SDL_WINDOW_BORDERLESS | SDL_WINDOW_HIGH_PIXEL_DENSITY);
    if (!window_ || !createDevice()) return false;

    SDL_SetWindowHitTest(window_, hitTest, nullptr);
    setDockIcon(options.icon);
    ImGui_ImplSDL3_InitForMetal(window_);
    ImGui_ImplMetal_Init(device_);
    backendsReady_ = true;
    return true;
}

bool Sdl3MetalPlatform::createDevice() {
    @autoreleasepool {
        device_ = MTLCreateSystemDefaultDevice();
        if (!device_) return false;
        queue_ = [device_ newCommandQueue];
        view_ = SDL_Metal_CreateView(window_);
        if (!queue_ || !view_) return false;
        layer_ = (__bridge CAMetalLayer *)SDL_Metal_GetLayer(view_);
        if (!layer_) return false;
        layer_.device = device_;
        layer_.pixelFormat = MTLPixelFormatBGRA8Unorm;
        layer_.displaySyncEnabled = YES;
        return true;
    }
}

Sdl3MetalPlatform::~Sdl3MetalPlatform() {
    if (backendsReady_) {
        ImGui_ImplMetal_Shutdown();
        ImGui_ImplSDL3_Shutdown();
    }
    pass_ = nil;
    drawable_ = nil;
    layer_ = nil;
    if (view_) SDL_Metal_DestroyView(view_);
    queue_ = nil;
    device_ = nil;
    if (window_) SDL_DestroyWindow(window_);
    SDL_Quit();
}

bool Sdl3MetalPlatform::beginFrame() {
    SDL_Event event;
    while (SDL_PollEvent(&event)) {
        ImGui_ImplSDL3_ProcessEvent(&event);
        if (event.type == SDL_EVENT_QUIT || event.type == SDL_EVENT_WINDOW_CLOSE_REQUESTED) running_ = false;
    }
    if (!running_) return false;

    @autoreleasepool {
        int width = 0;
        int height = 0;
        SDL_GetWindowSizeInPixels(window_, &width, &height);
        drawable_ = nil;
        if (width > 0 && height > 0 && !(SDL_GetWindowFlags(window_) & SDL_WINDOW_MINIMIZED)) {
            layer_.drawableSize = CGSizeMake(width, height);
            drawable_ = [layer_ nextDrawable];
        }
        pass_ = [MTLRenderPassDescriptor renderPassDescriptor];
        pass_.colorAttachments[0].texture = drawable_.texture;
        ImGui_ImplMetal_NewFrame(pass_);
    }
    ImGui_ImplSDL3_NewFrame();
    ImGui::NewFrame();
    return true;
}

void Sdl3MetalPlatform::endFrame() {
    ImGui::Render();
    @autoreleasepool {
        if (!drawable_) return;
        pass_.colorAttachments[0].loadAction = MTLLoadActionClear;
        pass_.colorAttachments[0].storeAction = MTLStoreActionStore;
        pass_.colorAttachments[0].clearColor = MTLClearColorMake(ui::kClearColor[0], ui::kClearColor[1], ui::kClearColor[2], ui::kClearColor[3]);
        id<MTLCommandBuffer> buffer = [queue_ commandBuffer];
        id<MTLRenderCommandEncoder> encoder = [buffer renderCommandEncoderWithDescriptor:pass_];
        ImGui_ImplMetal_RenderDrawData(ImGui::GetDrawData(), buffer, encoder);
        [encoder endEncoding];
        [buffer presentDrawable:drawable_];
        [buffer commit];
        pass_ = nil;
        drawable_ = nil;
    }
}

} // namespace

std::unique_ptr<Platform> Platform::create(const WindowOptions &options) {
    auto platform = std::make_unique<Sdl3MetalPlatform>();
    if (!platform->initialize(options)) return nullptr;
    return platform;
}

} // namespace morpheus
