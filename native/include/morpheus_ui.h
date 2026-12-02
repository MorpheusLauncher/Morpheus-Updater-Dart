#pragma once

#ifdef _WIN32
#define MORPHEUS_UI_API __declspec(dllexport)
#else
#define MORPHEUS_UI_API __attribute__((visibility("default")))
#endif

#ifdef __cplusplus
extern "C" {
#endif

MORPHEUS_UI_API int morpheus_ui_open(const char *title, const unsigned char *icon, int icon_length);
MORPHEUS_UI_API void morpheus_ui_append(const char *line);
MORPHEUS_UI_API void morpheus_ui_pump(void);
MORPHEUS_UI_API int morpheus_ui_is_open(void);

#ifdef __cplusplus
}
#endif
