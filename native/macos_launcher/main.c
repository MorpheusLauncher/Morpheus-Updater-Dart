// Universal (Intel + Apple Silicon) executable of the macOS app bundle.
//
// `dart compile exe` output cannot be merged with lipo: the Dart runtime finds
// its AOT snapshot by file offset, which moves inside a fat file, so a lipo'd
// updater starts as a bare Dart VM instead. The bundle therefore carries one
// thin updater per architecture next to this launcher, which runs the one that
// matches the slice the system picked. Built by the macos-app job of
// .github/workflows/build.yml; the names must match packages.dart.
#include <limits.h>
#include <mach-o/dyld.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#if defined(__arm64__)
#define UPDATER_ARCH "arm64"
#elif defined(__x86_64__)
#define UPDATER_ARCH "x64"
#else
#error "Unsupported architecture"
#endif

int main(int argc, char **argv) {
    (void)argc;
    char self[PATH_MAX];
    uint32_t size = sizeof self;
    char resolved[PATH_MAX];
    if (_NSGetExecutablePath(self, &size) != 0 || realpath(self, resolved) == NULL) {
        fputs("morpheus_updater: cannot locate own executable\n", stderr);
        return 127;
    }

    char *slash = strrchr(resolved, '/');
    if (slash == NULL) return 127;
    *slash = '\0';

    char target[PATH_MAX];
    if (snprintf(target, sizeof target, "%s/morpheus_updater-" UPDATER_ARCH, resolved) >= (int)sizeof target) return 127;

    argv[0] = target;
    execv(target, argv);
    perror(target);
    return 127;
}
