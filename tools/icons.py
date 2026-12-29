# SPDX-License-Identifier: GPL-3.0-or-later
"""Lay out the Lucent3D icon themes: 24 rendered icons under their freedesktop names.

Usage: icons.py <icons/png> <share/icons>
"""
import os
import pathlib
import shutil
import sys

# theme context -> rendered icon -> freedesktop names that use it
NAMES = {
    "apps": {
        "files": ("system-file-manager", "org.gnome.Nautilus"),
        "terminal": ("utilities-terminal", "foot", "terminal", "openterm"),
        "settings": ("lucent-settings",),
        "notes": ("accessories-text-editor", "text-editor", "org.gnome.TextEditor"),
        # Only the generic name: every browser keeps its own icon.
        "network": ("web-browser", "internet-web-browser"),
    },
    "places": {
        "files": ("folder", "inode-directory", "folder-blue"),
        "trash-full": ("user-trash-full", "trash-full"),
        "trash-empty": ("user-trash", "trash-empty", "emptytrash"),
        "network": ("network-workgroup", "network-server", "folder-network", "folder-remote"),
        "folder-home": ("user-home", "folder-home", "go-home"),
        "folder-downloads": ("folder-downloads", "folder-download"),
        "folder-documents": ("folder-documents",),
        "folder-pictures": ("folder-pictures", "folder-images", "folder-image"),
        "folder-music": ("folder-music", "folder-sound"),
        "folder-videos": ("folder-videos", "folder-video"),
        "folder-desktop": ("user-desktop", "desktop", "folder-desktop"),
    },
    "devices": {
        "hard-disk": ("drive-harddisk", "drive-harddisk-system", "drive-harddisk-root", "harddrive"),
        "usb": ("drive-removable-media", "drive-removable-media-usb", "media-flash", "media-removable"),
        "laptop": ("computer", "computer-laptop"),
    },
    "mimetypes": {
        "file-text": ("text-plain", "text-x-generic", "text-markdown", "application-x-zerosize"),
        "file-pdf": ("application-pdf", "application-x-pdf"),
        "file-image": (
            "image-x-generic", "image-png", "image-jpeg", "image-webp", "image-gif", "image-bmp",
            "image-svg+xml"),
        "file-audio": (
            "audio-x-generic", "audio-mpeg", "audio-flac", "audio-ogg", "audio-wav", "audio-mp4",
            "audio-aac"),
        "file-video": (
            "video-x-generic", "video-mp4", "video-x-matroska", "video-webm", "video-quicktime",
            "video-x-msvideo"),
        "file-archive": (
            "package-x-generic", "application-zip", "application-x-tar", "application-x-compressed-tar",
            "application-x-7z-compressed", "application-x-rar", "application-gzip",
            "application-zstd", "application-x-xz"),
        "file-code": (
            "text-x-script", "text-x-python", "text-x-csrc", "text-x-chdr", "text-x-c++src",
            "application-json", "application-javascript", "text-javascript", "text-html", "text-css",
            "application-x-shellscript", "text-x-nix", "text-rust"),
    },
}
CONTEXTS = {"apps": "Applications", "devices": "Devices", "mimetypes": "MimeTypes", "places": "Places"}
SIZES = (16, 22, 24, 32, 48, 256, 512)


def size_type(size):
    """The two large sizes cover everything in between."""
    if size == 256:
        return "Type=Scalable\nMinSize=49\nMaxSize=256\n"
    if size == 512:
        return "Type=Scalable\nMinSize=257\nMaxSize=512\n"
    return "Type=Fixed\n"


def index(title, fallback):
    folders = [(size, context) for size in SIZES for context in sorted(NAMES)]
    text = (f"[Icon Theme]\nName={title}\nComment=Lucent glass icons\nInherits={fallback},Adwaita,hicolor\n"
            f"Directories={','.join(f'{s}x{s}/{c}' for s, c in folders)}\n")
    for size, context in folders:
        text += f"\n[{size}x{size}/{context}]\nSize={size}\nContext={CONTEXTS[context]}\n{size_type(size)}"
    return text


def main(png, target):
    day, night = (pathlib.Path(target) / name for name in ("Lucent3D", "Lucent3D-dark"))
    for size in SIZES:
        for context, icons in NAMES.items():
            folder = day / f"{size}x{size}" / context
            folder.mkdir(parents=True)
            for icon, (first, *aliases) in icons.items():
                shutil.copyfile(f"{png}/{icon}-{size}.png", folder / f"{first}.png")
                for alias in aliases:
                    os.symlink(f"{first}.png", folder / f"{alias}.png")
        night.mkdir(exist_ok=True)
        os.symlink(f"../Lucent3D/{size}x{size}", night / f"{size}x{size}")
    (day / "index.theme").write_text(index("Lucent3D", "breeze"), encoding="utf-8")
    (night / "index.theme").write_text(index("Lucent3D-dark", "breeze-dark"), encoding="utf-8")


if __name__ == "__main__":
    main(*sys.argv[1:])
