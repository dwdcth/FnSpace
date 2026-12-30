#include <ApplicationServices/ApplicationServices.h>
#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/file.h>
#include <unistd.h>

static const CGKeyCode kVKFunctionKey = 0x3F;
static const CGKeyCode kVKSpaceKey = 0x31;
static const char *kLockPath = "/tmp/local.fnspace.voicekey.lock";

static int PostFnSpaceSequence(void) {
    CGEventSourceRef src = CGEventSourceCreate(kCGEventSourceStatePrivate);
    if (!src) {
        return 0;
    }

    int ok = 0;
    CGEventRef fnDown = CGEventCreateKeyboardEvent(src, kVKFunctionKey, true);
    CGEventRef spaceDown = CGEventCreateKeyboardEvent(src, kVKSpaceKey, true);
    CGEventRef spaceUp = CGEventCreateKeyboardEvent(src, kVKSpaceKey, false);
    CGEventRef fnUp = CGEventCreateKeyboardEvent(src, kVKFunctionKey, false);

    if (fnDown && spaceDown && spaceUp && fnUp) {
        CGEventSetType(fnDown, kCGEventFlagsChanged);
        CGEventSetFlags(fnDown, kCGEventFlagMaskSecondaryFn);
        CGEventPost(kCGHIDEventTap, fnDown);
        usleep(30000);

        CGEventSetFlags(spaceDown, kCGEventFlagMaskSecondaryFn);
        CGEventPost(kCGHIDEventTap, spaceDown);
        usleep(40000);

        CGEventSetFlags(spaceUp, kCGEventFlagMaskSecondaryFn);
        CGEventPost(kCGHIDEventTap, spaceUp);
        usleep(30000);

        CGEventSetType(fnUp, kCGEventFlagsChanged);
        CGEventSetFlags(fnUp, 0);
        CGEventPost(kCGHIDEventTap, fnUp);
        ok = 1;
    }

    if (fnDown) CFRelease(fnDown);
    if (spaceDown) CFRelease(spaceDown);
    if (spaceUp) CFRelease(spaceUp);
    if (fnUp) CFRelease(fnUp);
    CFRelease(src);
    return ok;
}

int main(int argc, const char *argv[]) {
    int cliMode = (argc > 1 && strcmp(argv[1], "--fire") == 0) ? 1 : 0;

    int lockFd = open(kLockPath, O_CREAT | O_RDWR, 0600);
    if (lockFd >= 0) {
        if (flock(lockFd, LOCK_EX | LOCK_NB) != 0) {
            close(lockFd);
            return 0;
        }
    }

    if (!AXIsProcessTrusted()) {
        const void *keys[] = { kAXTrustedCheckOptionPrompt };
        const void *values[] = { kCFBooleanTrue };
        CFDictionaryRef opts = CFDictionaryCreate(
            kCFAllocatorDefault,
            keys,
            values,
            1,
            &kCFTypeDictionaryKeyCallBacks,
            &kCFTypeDictionaryValueCallBacks
        );
        if (opts) {
            AXIsProcessTrustedWithOptions(opts);
            CFRelease(opts);
        }
        usleep(200000);
        if (cliMode) {
            fprintf(stdout, "NOT_TRUSTED\n");
        }
        if (lockFd >= 0) {
            flock(lockFd, LOCK_UN);
            close(lockFd);
        }
        return 2;
    }

    if (!cliMode) {
        usleep(20000);
    }

    int ok = PostFnSpaceSequence();

    if (lockFd >= 0) {
        flock(lockFd, LOCK_UN);
        close(lockFd);
    }

    if (cliMode) {
        if (ok) {
            fprintf(stdout, "FIRED\n");
        } else {
            fprintf(stderr, "POST_FAILED\n");
        }
    }
    return ok ? 0 : 1;
}
