#include "platform.h"

#include <windows.h>

#include <d3d11.h>
#include <dwmapi.h>
#include <wrl/client.h>

#include <cstdint>

#include "imgui.h"
#include "imgui_impl_dx11.h"
#include "imgui_impl_win32.h"
#include "ui.h"

extern IMGUI_IMPL_API LRESULT ImGui_ImplWin32_WndProcHandler(HWND window, UINT message, WPARAM wParam, LPARAM lParam);

namespace morpheus {
namespace {

using Microsoft::WRL::ComPtr;

constexpr wchar_t kClassName[] = L"MorpheusInstallerWindow";
constexpr DWORD kSquareCorners = 1; // DWMWCP_DONOTROUND
constexpr DWORD kCornerPreferenceAttribute = 33;

HMODULE currentModule() {
    HMODULE module = nullptr;
    GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, reinterpret_cast<LPCWSTR>(&currentModule), &module);
    return module;
}

std::wstring widen(const std::string &utf8) {
    const int length = MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), nullptr, 0);
    std::wstring wide(length, L'\0');
    MultiByteToWideChar(CP_UTF8, 0, utf8.data(), static_cast<int>(utf8.size()), wide.data(), length);
    return wide;
}

void enableDpiAwareness() {
    const HMODULE user32 = GetModuleHandleW(L"user32.dll");
    using SetContextFn = BOOL(WINAPI *)(HANDLE);
    if (const auto setContext = reinterpret_cast<SetContextFn>(GetProcAddress(user32, "SetProcessDpiAwarenessContext"))) {
        constexpr LONG_PTR perMonitorAwareV2 = -4;
        if (setContext(reinterpret_cast<HANDLE>(perMonitorAwareV2))) return;
    }
    SetProcessDPIAware();
}

HICON iconFromIco(std::span<const unsigned char> ico, int size) {
    constexpr std::size_t headerSize = 6;
    constexpr std::size_t entrySize = 16;
    if (ico.size() < headerSize + entrySize) return nullptr;

    const auto read32 = [&](std::size_t offset) {
        return static_cast<std::uint32_t>(ico[offset]) | static_cast<std::uint32_t>(ico[offset + 1]) << 8 | static_cast<std::uint32_t>(ico[offset + 2]) << 16 |
               static_cast<std::uint32_t>(ico[offset + 3]) << 24;
    };
    const std::uint32_t length = read32(headerSize + 8);
    const std::uint32_t offset = read32(headerSize + 12);
    if (static_cast<std::size_t>(offset) + length > ico.size()) return nullptr;

    auto *image = const_cast<PBYTE>(ico.data() + offset);
    return CreateIconFromResourceEx(image, length, TRUE, 0x00030000, size, size, LR_DEFAULTCOLOR);
}

class Win32Dx11Platform final : public Platform {
public:
    bool initialize(const WindowOptions &options);
    ~Win32Dx11Platform() override;

    bool beginFrame() override;
    void endFrame() override;

private:
    static LRESULT CALLBACK windowProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam);
    LRESULT handleMessage(HWND window, UINT message, WPARAM wParam, LPARAM lParam);

    bool createWindow(const WindowOptions &options);
    bool createDevice();
    void createRenderTarget();
    void resizeBuffers(UINT width, UINT height);
    LRESULT hitTest(LPARAM lParam) const;

    HMODULE module_ = currentModule();
    HWND window_ = nullptr;
    HICON bigIcon_ = nullptr;
    HICON smallIcon_ = nullptr;
    ComPtr<ID3D11Device> device_;
    ComPtr<ID3D11DeviceContext> context_;
    ComPtr<IDXGISwapChain> swapChain_;
    ComPtr<ID3D11RenderTargetView> renderTarget_;
    bool backendsReady_ = false;
    bool running_ = true;
};

bool Win32Dx11Platform::initialize(const WindowOptions &options) {
    enableDpiAwareness();
    if (!createWindow(options) || !createDevice()) return false;

    ImGui_ImplWin32_Init(window_);
    ImGui_ImplDX11_Init(device_.Get(), context_.Get());
    backendsReady_ = true;

    ShowWindow(window_, SW_SHOWDEFAULT);
    UpdateWindow(window_);
    return true;
}

Win32Dx11Platform::~Win32Dx11Platform() {
    if (backendsReady_) {
        ImGui_ImplDX11_Shutdown();
        ImGui_ImplWin32_Shutdown();
    }
    renderTarget_.Reset();
    swapChain_.Reset();
    context_.Reset();
    device_.Reset();
    if (window_) DestroyWindow(window_);
    UnregisterClassW(kClassName, module_);
    if (bigIcon_) DestroyIcon(bigIcon_);
    if (smallIcon_) DestroyIcon(smallIcon_);
}

bool Win32Dx11Platform::createWindow(const WindowOptions &options) {
    bigIcon_ = iconFromIco(options.icon, GetSystemMetrics(SM_CXICON));
    smallIcon_ = iconFromIco(options.icon, GetSystemMetrics(SM_CXSMICON));

    WNDCLASSEXW windowClass{};
    windowClass.cbSize = sizeof(windowClass);
    windowClass.style = CS_CLASSDC;
    windowClass.lpfnWndProc = windowProc;
    windowClass.hInstance = module_;
    windowClass.hIcon = bigIcon_;
    windowClass.hIconSm = smallIcon_;
    windowClass.hCursor = LoadCursorW(nullptr, IDC_ARROW);
    windowClass.lpszClassName = kClassName;
    RegisterClassExW(&windowClass);

    const int x = (GetSystemMetrics(SM_CXSCREEN) - options.width) / 2;
    const int y = (GetSystemMetrics(SM_CYSCREEN) - options.height) / 2;
    window_ = CreateWindowExW(0, kClassName, widen(options.title).c_str(), WS_POPUP | WS_MINIMIZEBOX | WS_SYSMENU, x, y, options.width, options.height, nullptr, nullptr, module_,
                              this);
    if (!window_) return false;

    DwmSetWindowAttribute(window_, kCornerPreferenceAttribute, &kSquareCorners, sizeof(kSquareCorners));
    return true;
}

bool Win32Dx11Platform::createDevice() {
    DXGI_SWAP_CHAIN_DESC description{};
    description.BufferCount = 2;
    description.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
    description.BufferDesc.RefreshRate = {60, 1};
    description.Flags = DXGI_SWAP_CHAIN_FLAG_ALLOW_MODE_SWITCH;
    description.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
    description.OutputWindow = window_;
    description.SampleDesc.Count = 1;
    description.Windowed = TRUE;
    description.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;

    constexpr D3D_FEATURE_LEVEL featureLevels[] = {D3D_FEATURE_LEVEL_11_0, D3D_FEATURE_LEVEL_10_0};
    D3D_FEATURE_LEVEL featureLevel{};
    for (const auto driver : {D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP}) {
        const HRESULT result = D3D11CreateDeviceAndSwapChain(nullptr, driver, nullptr, 0, featureLevels, 2, D3D11_SDK_VERSION, &description, &swapChain_, &device_, &featureLevel,
                                                             &context_);
        if (SUCCEEDED(result)) {
            createRenderTarget();
            return true;
        }
    }
    return false;
}

void Win32Dx11Platform::createRenderTarget() {
    ComPtr<ID3D11Texture2D> backBuffer;
    swapChain_->GetBuffer(0, IID_PPV_ARGS(&backBuffer));
    device_->CreateRenderTargetView(backBuffer.Get(), nullptr, &renderTarget_);
}

void Win32Dx11Platform::resizeBuffers(UINT width, UINT height) {
    if (!swapChain_) return;
    renderTarget_.Reset();
    swapChain_->ResizeBuffers(0, width, height, DXGI_FORMAT_UNKNOWN, 0);
    createRenderTarget();
}

bool Win32Dx11Platform::beginFrame() {
    MSG message;
    while (PeekMessageW(&message, nullptr, 0, 0, PM_REMOVE)) {
        TranslateMessage(&message);
        DispatchMessageW(&message);
        if (message.message == WM_QUIT) running_ = false;
    }
    if (!running_) return false;

    ImGui_ImplDX11_NewFrame();
    ImGui_ImplWin32_NewFrame();
    ImGui::NewFrame();
    return true;
}

void Win32Dx11Platform::endFrame() {
    ImGui::Render();
    ID3D11RenderTargetView *targets[] = {renderTarget_.Get()};
    context_->OMSetRenderTargets(1, targets, nullptr);
    context_->ClearRenderTargetView(renderTarget_.Get(), ui::kClearColor);
    ImGui_ImplDX11_RenderDrawData(ImGui::GetDrawData());
    swapChain_->Present(1, 0);
}

LRESULT Win32Dx11Platform::hitTest(LPARAM lParam) const {
    POINT point{static_cast<short>(LOWORD(lParam)), static_cast<short>(HIWORD(lParam))};
    ScreenToClient(window_, &point);
    RECT client{};
    GetClientRect(window_, &client);
    return ui::isDragArea(point.x, point.y, client.right) ? HTCAPTION : HTCLIENT;
}

LRESULT CALLBACK Win32Dx11Platform::windowProc(HWND window, UINT message, WPARAM wParam, LPARAM lParam) {
    if (message == WM_NCCREATE) {
        const auto *create = reinterpret_cast<CREATESTRUCTW *>(lParam);
        SetWindowLongPtrW(window, GWLP_USERDATA, reinterpret_cast<LONG_PTR>(create->lpCreateParams));
    }
    if (ImGui_ImplWin32_WndProcHandler(window, message, wParam, lParam)) return TRUE;

    auto *platform = reinterpret_cast<Win32Dx11Platform *>(GetWindowLongPtrW(window, GWLP_USERDATA));
    return platform ? platform->handleMessage(window, message, wParam, lParam) : DefWindowProcW(window, message, wParam, lParam);
}

LRESULT Win32Dx11Platform::handleMessage(HWND window, UINT message, WPARAM wParam, LPARAM lParam) {
    switch (message) {
    case WM_NCHITTEST:
        return hitTest(lParam);
    case WM_NCLBUTTONDBLCLK:
        return 0;
    case WM_SIZE:
        if (wParam != SIZE_MINIMIZED) resizeBuffers(LOWORD(lParam), HIWORD(lParam));
        return 0;
    case WM_SYSCOMMAND:
        if ((wParam & 0xFFF0) == SC_KEYMENU) return 0;
        break;
    case WM_DESTROY:
        running_ = false;
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcW(window, message, wParam, lParam);
}

} // namespace

std::unique_ptr<Platform> Platform::create(const WindowOptions &options) {
    auto platform = std::make_unique<Win32Dx11Platform>();
    if (!platform->initialize(options)) return nullptr;
    return platform;
}

} // namespace morpheus
