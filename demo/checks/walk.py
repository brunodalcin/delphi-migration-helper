"""Use the real program as a person would, and photograph its screens.

python demo/checks/walk.py PROGRAM.exe PICTURE_FOLDER

It logs in, looks at the products, sells one and closes. The data files are created next to the
program. Only for looking: the score comes from judge.py.
"""
import ctypes
import struct
import subprocess
import sys
import time
import zlib
from ctypes import wintypes
from pathlib import Path

from judge import prepare_files

user, gdi = ctypes.WinDLL("user32"), ctypes.WinDLL("gdi32")
for name, result, args in (
        ("FindWindowExW", wintypes.HWND, [wintypes.HWND, wintypes.HWND, wintypes.LPCWSTR,
                                          wintypes.LPCWSTR]),
        ("GetWindowDC", wintypes.HDC, [wintypes.HWND]),
        ("SendMessageW", ctypes.c_ssize_t, [wintypes.HWND, wintypes.UINT, ctypes.c_size_t,
                                            ctypes.c_void_p]),
        ("PostMessageW", wintypes.BOOL, [wintypes.HWND, wintypes.UINT, ctypes.c_size_t,
                                         ctypes.c_ssize_t])):
    getattr(user, name).restype, getattr(user, name).argtypes = result, args
gdi.CreateCompatibleDC.restype, gdi.CreateCompatibleDC.argtypes = wintypes.HDC, [wintypes.HDC]
gdi.CreateDIBSection.restype = wintypes.HBITMAP
gdi.CreateDIBSection.argtypes = [wintypes.HDC, ctypes.c_char_p, wintypes.UINT,
                                 ctypes.POINTER(ctypes.c_void_p), wintypes.HANDLE, wintypes.DWORD]
gdi.BitBlt.argtypes = [wintypes.HDC, *[ctypes.c_int] * 4, wintypes.HDC, *[ctypes.c_int] * 2,
                       wintypes.DWORD]
gdi.SelectObject.argtypes = [wintypes.HDC, wintypes.HGDIOBJ]
SETTEXT, CLICK, CLOSE, CURSEL = 0x0C, 0xF5, 0x10, 0x14E


def window(process, kind, seconds=15):
    end = time.time() + seconds
    while time.time() < end:
        found = None
        while found := user.FindWindowExW(None, found, kind, None):
            owner = wintypes.DWORD()
            user.GetWindowThreadProcessId(wintypes.HWND(found), ctypes.byref(owner))
            if owner.value == process.pid and user.IsWindowVisible(wintypes.HWND(found)):
                return found
        time.sleep(0.05)
    sys.exit(f"{kind} did not open")


def children(parent, kind):
    result = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def visit(handle, _):
        name = ctypes.create_unicode_buffer(64)
        user.GetClassNameW(wintypes.HWND(handle), name, 64)
        if name.value == kind:
            text = ctypes.create_unicode_buffer(128)
            user.GetWindowTextW(wintypes.HWND(handle), text, 128)
            box = wintypes.RECT()
            user.GetWindowRect(wintypes.HWND(handle), ctypes.byref(box))
            result.append((box.top, box.left, handle, text.value))
        return True
    user.EnumChildWindows(wintypes.HWND(parent), visit, 0)
    return [(handle, text) for _, _, handle, text in sorted(result)]


def click(parent, caption):
    user.PostMessageW(next(h for h, t in children(parent, "TButton") if t == caption), CLICK, 0, 0)


def photo(handle, file):
    time.sleep(0.6)
    box = wintypes.RECT()
    user.GetWindowRect(wintypes.HWND(handle), ctypes.byref(box))
    w, h = box.right - box.left, box.bottom - box.top
    dc, bits = gdi.CreateCompatibleDC(None), ctypes.c_void_p()
    head = struct.pack("<IiiHHIIiiII", 40, w, -h, 1, 32, 0, 0, 0, 0, 0, 0)
    gdi.SelectObject(dc, gdi.CreateDIBSection(dc, head, 0, ctypes.byref(bits), None, 0))
    # Copies what the window shows. PrintWindow makes it paint again, and sometimes came out cut.
    source = user.GetWindowDC(handle)
    gdi.BitBlt(dc, 0, 0, w, h, source, 0, 0, 0x00CC0020)
    user.ReleaseDC(wintypes.HWND(handle), wintypes.HDC(source))
    gdi.GdiFlush()
    data = ctypes.string_at(bits, w * h * 4)
    # The outer 8 pixels are an invisible border, where other windows would show.
    data = b"".join(data[(y * w + 8) * 4:(y * w + w - 8) * 4] for y in range(h - 8))
    w, h = w - 16, h - 8
    rows = b"".join(b"\0" + row(data[y * w * 4:(y + 1) * w * 4]) for y in range(h))
    chunk = lambda kind, body: (struct.pack(">I", len(body)) + kind + body
                                + struct.pack(">I", zlib.crc32(kind + body)))
    file.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0,
                                                                     0, 0))
                     + chunk(b"IDAT", zlib.compress(rows, 9)) + chunk(b"IEND", b""))


def row(pixels):
    line = bytearray(len(pixels) // 4 * 3)
    line[0::3], line[1::3], line[2::3] = pixels[2::4], pixels[1::4], pixels[0::4]
    return bytes(line)


if __name__ == "__main__":
    program, pictures = Path(sys.argv[1]).resolve(), Path(sys.argv[2])
    pictures.mkdir(parents=True, exist_ok=True)
    prepare_files(program.parent)
    process = subprocess.Popen([str(program)])
    try:
        login = window(process, "TFormLogin")
        for (field, _), text in zip(children(login, "TEdit"), ("josé", "maçã2004")):
            user.SendMessageW(field, SETTEXT, 0, ctypes.c_wchar_p(text))
        photo(login, pictures / "login.png")
        click(login, "Entrar")
        time.sleep(0.5)
        if user.IsWindowVisible(wintypes.HWND(login)):
            photo(login, pictures / "login.png")
            sys.exit("the login was refused")
        main = window(process, "TFormPrincipal")
        photo(main, pictures / "main.png")
        click(main, "Alterar")      # nothing is selected, so nothing should open
        click(main, "Nova venda")
        sale = window(process, "TFormVenda")
        user.SendMessageW(children(sale, "TComboBox")[0][0], CURSEL, 2, None)
        user.SendMessageW(children(sale, "TEdit")[0][0], SETTEXT, 0, ctypes.c_wchar_p("2"))
        click(sale, "Adicionar")
        time.sleep(0.2)
        click(sale, "Finalizar venda")
        photo(sale, pictures / "sale.png")
        user.PostMessageW(sale, CLOSE, 0, 0)
        photo(main, pictures / "after-sale.png")
        user.PostMessageW(main, CLOSE, 0, 0)
        print("closed with code", process.wait(10))
    finally:
        if process.poll() is None:
            process.kill()
