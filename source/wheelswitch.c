// WheelSwitch.dll - counts mouse wheel notches for wheelswitch.luau.
// VISE scripts cannot see the mouse wheel but can read memory, so this DLL keeps
// its counters in one page at a fixed address. It only looks at the wheel messages
// of the game's own window. Under VODKA nothing is blocked, changed or patched, so
// VODKA's own mouse handling and settings work as before.
//
// The one thing it sends: VISE turns the pages of the phone's home screen on the real
// Down and Up keys only. When the wheel goes past the last or first icon, the script writes
// "turn":"<count>:<d or u>" to its settings file, and this DLL presses that key once, if
// the game is in front and no mouse pointer is showing.
//
// Larp More Better (larp.exe) turns every notch into a D-pad press and has no setting
// for that, so one notch would do two things. There, and only while the script says it
// handles the wheel, the notch is kept from LMB. The script says so in its own settings
// file: "lmb":"<1 or 0>:<notches seen>". If it stops counting along (pause menu,
// script gone), LMB gets the wheel back.
//
// Page: 0 "WHEELSW1", 8 notches up, 12 notches down, 16 notches ignored because the
// mouse pointer was visible (a menu), 20 message hook active (1/0), 24 running in LMB (1/0),
// 28 test only: 1 = Tab held, 2 = Alt held, 32 mouse pointer: 1 hidden, 2 visible (a click is
// then for a menu, not for the phone), 36 can turn pages (1), 40 page keys pressed, 44 the last one.
#include <windows.h>
#include <string.h>
#include <stdlib.h>
#include <wchar.h>

#define SHARED_ADDR ((LPVOID)(ULONG_PTR)0x57534D000000ULL)
typedef struct { char tag[8]; volatile LONG up, down, ignored, hooked, lmb, test_keys, pointer, can_turn, turns, turn_key; } Shared;
static Shared *g_page;
static volatile LONG g_own;      // LMB: the script handles the wheel
static volatile LONG g_waiting;  // LMB: notches the script has not seen yet since ...
static volatile LONG g_since;    // ... this tick count
static wchar_t g_state[MAX_PATH + 48];
static BOOL g_test; // WHEELSWITCH_TEST=1: test host, no focus or pointer check

static BOOL game_focused(void) {
    DWORD pid = 0; HWND w = GetForegroundWindow();
    if (w) GetWindowThreadProcessId(w, &pid);
    return pid == GetCurrentProcessId();
}
static BOOL pointer_visible(void) {
    CURSORINFO ci; ZeroMemory(&ci, sizeof ci); ci.cbSize = sizeof ci;
    return GetCursorInfo(&ci) && (ci.flags & CURSOR_SHOWING) && ci.hCursor != NULL;
}

static BOOL key_held(int vk, LONG test_bit) { // asked only when the wheel turns
    return g_test ? (g_page->test_keys & test_bit) != 0 : (GetAsyncKeyState(vk) & 0x8000) != 0;
}
#define SILENT_MS 1000 // the script normally answers within 0.4 s
static BOOL script_silent(void) {
    return g_waiting && GetTickCount() - (DWORD)g_since > SILENT_MS;
}
static LONG notches_total(void) { return g_page->up + g_page->down + g_page->ignored; }

// Reads "lmb":"<own>:<seen>". An unreadable or half-written file changes nothing.
static void read_script_state(void) {
    static FILETIME last, started;
    WIN32_FILE_ATTRIBUTE_DATA a;
    if (!started.dwHighDateTime) {
        FILETIME x, y, z;
        GetProcessTimes(GetCurrentProcess(), &started, &x, &y, &z);
    }
    if (!GetFileAttributesExW(g_state, GetFileExInfoStandard, &a)) { InterlockedExchange(&g_own, 0); return; }
    if (CompareFileTime(&a.ftLastWriteTime, &started) < 0) return; // from an earlier session
    if (CompareFileTime(&a.ftLastWriteTime, &last) == 0) return;
    HANDLE f = CreateFileW(g_state, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) return;
    static char text[65537]; DWORD n = 0;
    BOOL ok = ReadFile(f, text, sizeof text - 1, &n, NULL);
    CloseHandle(f);
    if (!ok) return;
    text[n] = 0;
    char *p = strstr(text, "\"lmb\"");
    if (!p) return;
    p += 5;
    while (*p == ' ' || *p == ':' || *p == '\t') p++;
    if (p[0] != '"' || (p[1] != '0' && p[1] != '1') || p[2] != ':') return;
    char *end; unsigned long seen = strtoul(p + 3, &end, 10);
    if (end == p + 3 || *end != '"') return;
    last = a.ftLastWriteTime;
    InterlockedExchange(&g_own, p[1] == '1');
    if ((LONG)seen == notches_total()) InterlockedExchange(&g_waiting, 0);
    else InterlockedExchange(&g_since, (LONG)GetTickCount()); // it is answering, just not done
}

// The script's settings file is beside vise_core.dll, in every launcher.
static BOOL turn_file(wchar_t *path) {
    if (g_test) { wcscpy(path, g_state); return TRUE; }
    HMODULE vise = GetModuleHandleW(L"vise_core.dll");
    DWORD len = vise ? GetModuleFileNameW(vise, path, MAX_PATH) : 0;
    wchar_t *name = len && len < MAX_PATH ? wcsrchr(path, L'\\') : NULL;
    if (!name) return FALSE;
    wcscpy(name + 1, L"scripts\\.data\\wheelswitch.json");
    return TRUE;
}
static void press_key(WORD vk) {
    InterlockedExchange(&g_page->turn_key, vk);
    InterlockedIncrement(&g_page->turns);
    if (g_test) return;
    INPUT in; ZeroMemory(&in, sizeof in);
    in.type = INPUT_KEYBOARD;
    in.ki.wVk = vk;
    in.ki.wScan = (WORD)MapVirtualKeyW(vk, MAPVK_VK_TO_VSC);
    in.ki.dwFlags = KEYEVENTF_EXTENDEDKEY;
    if (SendInput(1, &in, sizeof in) != 1) return;
    Sleep(90); // VISE looks once a frame
    in.ki.dwFlags |= KEYEVENTF_KEYUP;
    SendInput(1, &in, sizeof in);
}
// A request is a new count. The one found first is from an earlier session.
static void read_turn(void) {
    static wchar_t path[MAX_PATH + 48];
    static FILETIME last;
    static unsigned long done;
    static BOOL based;
    WIN32_FILE_ATTRIBUTE_DATA a;
    if (!path[0] && !turn_file(path)) { path[0] = 0; return; }
    if (!GetFileAttributesExW(path, GetFileExInfoStandard, &a)) { based = TRUE; return; }
    if (CompareFileTime(&a.ftLastWriteTime, &last) == 0) return;
    HANDLE f = CreateFileW(path, GENERIC_READ, FILE_SHARE_READ | FILE_SHARE_WRITE | FILE_SHARE_DELETE, NULL, OPEN_EXISTING, 0, NULL);
    if (f == INVALID_HANDLE_VALUE) return;
    static char text[65537]; DWORD n = 0;
    BOOL ok = ReadFile(f, text, sizeof text - 1, &n, NULL);
    CloseHandle(f);
    if (!ok) return;
    text[n] = 0;
    last = a.ftLastWriteTime;
    char *p = strstr(text, "\"turn\"");
    if (!p) { based = based || strchr(text, '}') != NULL; return; }
    p += 6;
    while (*p == ' ' || *p == ':' || *p == '\t') p++;
    if (*p != '"') return;
    char *end; unsigned long count = strtoul(p + 1, &end, 10);
    if (end == p + 1 || end[0] != ':' || (end[1] != 'd' && end[1] != 'u') || end[2] != '"') return;
    BOOL fresh = based && count != done;
    based = TRUE;
    done = count;
    WORD vk = end[1] == 'd' ? VK_DOWN : VK_UP;
    if (fresh && (g_test || (game_focused() && !pointer_visible() && !(GetAsyncKeyState(vk) & 0x8000)))) press_key(vk);
}

// Runs on the window's own thread, for messages it takes from its queue.
static LRESULT CALLBACK on_message(int code, WPARAM removed, LPARAM lp) {
    static int rest; // part of a notch, for free-spinning wheels
    MSG *m = (MSG *)lp;
    if (code == HC_ACTION && removed == PM_REMOVE && m->message == WM_MOUSEWHEEL && (g_test || game_focused())) {
        int delta = (short)HIWORD(m->wParam);
        BOOL pointer = !g_test && pointer_visible(), keep = FALSE;
        if (g_page->lmb) {
            if (key_held(VK_MENU, 2)) return CallNextHookEx(NULL, code, removed, lp); // LMB: trigger pressure
            keep = g_own && !pointer && !script_silent() && !key_held(VK_TAB, 1);
        }
        if ((delta > 0) != (rest > 0)) rest = 0;
        rest += delta;
        int n = rest / WHEEL_DELTA;
        rest -= n * WHEEL_DELTA;
        if (n != 0) {
            LONG count = n > 0 ? n : -n;
            if (g_page->lmb && !g_waiting) {
                InterlockedExchange(&g_since, (LONG)GetTickCount());
                InterlockedExchange(&g_waiting, 1);
            }
            if (pointer) InterlockedExchangeAdd(&g_page->ignored, count);
            else InterlockedExchangeAdd(n > 0 ? &g_page->up : &g_page->down, count);
        }
        if (keep) m->message = WM_NULL;
    }
    return CallNextHookEx(NULL, code, removed, lp);
}

typedef struct { HWND wnd; LONG area; } Found;
static BOOL CALLBACK pick_window(HWND w, LPARAM lp) {
    Found *f = (Found *)lp; DWORD pid = 0; RECT r;
    GetWindowThreadProcessId(w, &pid);
    if (pid != GetCurrentProcessId() || !IsWindowVisible(w) || !GetClientRect(w, &r)) return TRUE;
    if (GetWindowLongW(w, GWL_EXSTYLE) & (WS_EX_TRANSPARENT | WS_EX_NOACTIVATE)) return TRUE; // overlays
    LONG area = r.right * r.bottom;
    if (area > f->area && r.right >= 300) { f->wnd = w; f->area = area; }
    return TRUE;
}

static DWORD WINAPI worker(LPVOID unused) {
    (void)unused;
    char v[4];
    g_test = GetEnvironmentVariableA("WHEELSWITCH_TEST", v, sizeof v) > 0;
    g_page = (Shared *)VirtualAlloc(SHARED_ADDR, 4096, MEM_RESERVE | MEM_COMMIT, PAGE_READWRITE);
    if (!g_page) return 1;
    wchar_t *name = NULL;
    DWORD len = GetModuleFileNameW(NULL, g_state, MAX_PATH);
    if (len && len < MAX_PATH) name = wcsrchr(g_state, L'\\');
    if (name && _wcsnicmp(name + 1, L"larp", 4) == 0) g_page->lmb = 1;
    if (name) wcscpy(name + 1, L"scripts\\.data\\wheelswitch.json"); // beside the game program in both
    g_page->can_turn = 1;
    memcpy(g_page->tag, "WHEELSW1", 8);
    DWORD looked = GetTickCount() - 10000;
    HHOOK hook = NULL; DWORD hooked_thread = 0; HWND wnd = NULL;
    for (;;) {
        if (g_page->lmb) read_script_state();
        read_turn();
        InterlockedExchange(&g_page->pointer, !g_test && pointer_visible() ? 2 : 1);
        if (GetTickCount() - looked >= (g_test ? 100u : 1000u) && (looked = GetTickCount(), !wnd || !IsWindow(wnd))) { // start, or the game made a new window
            Found f = {NULL, 0};
            EnumWindows(pick_window, (LPARAM)&f);
            wnd = f.wnd;
            DWORD thread = wnd ? GetWindowThreadProcessId(wnd, NULL) : 0;
            if (thread && thread != hooked_thread) {
                if (hook) UnhookWindowsHookEx(hook);
                hook = SetWindowsHookExW(WH_GETMESSAGE, on_message, NULL, thread);
                hooked_thread = hook ? thread : 0;
                if (!hook) wnd = NULL;
                InterlockedExchange(&g_page->hooked, hook != NULL);
            }
        }
        Sleep(100);
    }
}

BOOL WINAPI DllMain(HINSTANCE inst, DWORD reason, LPVOID reserved) {
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(inst);
        HANDLE t = CreateThread(NULL, 0, worker, NULL, 0, NULL);
        if (t) CloseHandle(t);
    }
    return TRUE;
}
