// C ABI exported to Dart (see include/morpheus_ui.h and
// lib/src/ui/native/morpheus_ui_bindings.dart). Thin wrappers over Session.

#include "morpheus_ui.h"

#include <vector>

#include "session.h"

namespace {

morpheus::Session *session = nullptr;

} // namespace

int morpheus_ui_open(const char *title, const unsigned char *icon, int icon_length) {
    if (session) return session->isOpen();
    std::vector<unsigned char> iconBytes;
    if (icon && icon_length > 0) iconBytes.assign(icon, icon + icon_length);
    session = new morpheus::Session(title ? title : "", std::move(iconBytes));
    return session->open();
}

void morpheus_ui_append(const char *line) {
    if (session && line) session->append(line);
}

void morpheus_ui_pump(void) {
    if (session && !morpheus::Session::kRunsOnOwnThread) session->pump();
}

int morpheus_ui_is_open(void) {
    return session && session->isOpen();
}
