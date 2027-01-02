cmake_minimum_required(VERSION 3.24)

# Oldest macOS the UI helper runs on: the Dart runtime itself needs 14.0.
# Without it clang targets the build machine's SDK. Must be set before project().
# Also the minimum of the whole updater: scripts/macos/common.sh reads it from here.
set(CMAKE_OSX_DEPLOYMENT_TARGET "14.0" CACHE STRING "Minimum macOS version")

project(morpheus_ui LANGUAGES C CXX)

if(APPLE)
    enable_language(OBJCXX)
endif()

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_MSVC_RUNTIME_LIBRARY "MultiThreaded$<$<CONFIG:Debug>:Debug>")

include(FetchContent)

FetchContent_Declare(
    imgui
    URL https://github.com/ocornut/imgui/archive/refs/tags/v1.92.4.zip
    DOWNLOAD_EXTRACT_TIMESTAMP FALSE
)
FetchContent_MakeAvailable(imgui)

# macOS: a helper executable, because Cocoa needs the main thread that the Dart
# VM keeps for itself (see src/host_main.cpp). Elsewhere: a library for FFI.
if(APPLE)
    add_executable(morpheus_ui src/host_main.cpp)
else()
    add_library(morpheus_ui SHARED src/api.cpp)
endif()
target_sources(morpheus_ui PRIVATE
    src/session.cpp
    src/log_store.cpp
    src/ui.cpp
    ${imgui_SOURCE_DIR}/imgui.cpp
    ${imgui_SOURCE_DIR}/imgui_draw.cpp
    ${imgui_SOURCE_DIR}/imgui_tables.cpp
    ${imgui_SOURCE_DIR}/imgui_widgets.cpp
)
set_target_properties(morpheus_ui PROPERTIES
    PREFIX ""
    RUNTIME_OUTPUT_DIRECTORY $<1:${CMAKE_BINARY_DIR}/out>
    LIBRARY_OUTPUT_DIRECTORY $<1:${CMAKE_BINARY_DIR}/out>
)
target_include_directories(morpheus_ui PRIVATE include src ${imgui_SOURCE_DIR} ${imgui_SOURCE_DIR}/backends)
target_compile_definitions(morpheus_ui PRIVATE MORPHEUS_UI_BUILD IMGUI_DISABLE_DEMO_WINDOWS IMGUI_DISABLE_DEBUG_TOOLS)

if(WIN32)
    target_sources(morpheus_ui PRIVATE
        src/platform_win32_dx11.cpp
        ${imgui_SOURCE_DIR}/backends/imgui_impl_win32.cpp
        ${imgui_SOURCE_DIR}/backends/imgui_impl_dx11.cpp
    )
    target_compile_definitions(morpheus_ui PRIVATE UNICODE _UNICODE NOMINMAX WIN32_LEAN_AND_MEAN)
    target_link_libraries(morpheus_ui PRIVATE d3d11 dxgi d3dcompiler dwmapi)
else()
    set(SDL_SHARED OFF CACHE BOOL "" FORCE)
    set(SDL_STATIC ON CACHE BOOL "" FORCE)
    set(SDL_TEST_LIBRARY OFF CACHE BOOL "" FORCE)
    set(SDL_TESTS OFF CACHE BOOL "" FORCE)
    set(SDL_INSTALL OFF CACHE BOOL "" FORCE)
    set(SDL_AUDIO OFF CACHE BOOL "" FORCE)
    set(SDL_CAMERA OFF CACHE BOOL "" FORCE)
    set(SDL_HAPTIC OFF CACHE BOOL "" FORCE)
    set(SDL_HIDAPI OFF CACHE BOOL "" FORCE)
    set(SDL_JOYSTICK OFF CACHE BOOL "" FORCE)
    set(SDL_SENSOR OFF CACHE BOOL "" FORCE)
    set(SDL_X11_XSCRNSAVER OFF CACHE BOOL "" FORCE)
    set(SDL_WAYLAND_LIBDECOR OFF CACHE BOOL "" FORCE)
    FetchContent_Declare(
        SDL3
        URL https://github.com/libsdl-org/SDL/archive/refs/tags/release-3.4.14.zip
        DOWNLOAD_EXTRACT_TIMESTAMP FALSE
    )
    FetchContent_MakeAvailable(SDL3)

    target_sources(morpheus_ui PRIVATE ${imgui_SOURCE_DIR}/backends/imgui_impl_sdl3.cpp)
    target_link_libraries(morpheus_ui PRIVATE SDL3::SDL3-static)

    if(APPLE)
        target_sources(morpheus_ui PRIVATE src/platform_sdl3_metal.mm ${imgui_SOURCE_DIR}/backends/imgui_impl_metal.mm)
        target_compile_options(morpheus_ui PRIVATE $<$<COMPILE_LANGUAGE:OBJCXX>:-fobjc-arc>)
        target_link_libraries(morpheus_ui PRIVATE "-framework Metal" "-framework QuartzCore" "-framework Cocoa")
    else()
        target_sources(morpheus_ui PRIVATE src/platform_sdl3_opengl.cpp ${imgui_SOURCE_DIR}/backends/imgui_impl_opengl3.cpp)
        find_package(OpenGL REQUIRED)
        target_link_libraries(morpheus_ui PRIVATE OpenGL::GL ${CMAKE_DL_LIBS} -static-libstdc++ -static-libgcc)
    endif()
endif()
