# SPDX-License-Identifier: GPL-3.0-or-later
"""blender -b --factory-startup --python render.py -- ICON OUTPUT.png [SIZE] [SAMPLES]"""
import importlib
import os
import sys
import time

# Shipped icon name: (module, arguments for its build()).
ICONS = {
    'settings': ('settings', {}),
    'files': ('files', {}),
    'notes': ('notepad', {}),
    'terminal': ('terminal', {}),
    'trash-full': ('trash', {}),
    'trash-empty': ('trash', dict(fills=False)),
    'hard-disk': ('hard_drive', {}),
    'usb': ('usb', {}),
    'network': ('network', {}),
    'laptop': ('laptop', {}),
    'file-text': ('cards', dict(which='text')),
    'file-pdf': ('cards', dict(which='pdf')),
    'file-audio': ('cards', dict(which='audio')),
    'file-video': ('cards', dict(which='video')),
    'file-image': ('file_types', dict(kind='image')),
    'file-archive': ('file_types', dict(kind='archive')),
    'file-code': ('file_types', dict(kind='code')),
    'folder-home': ('places', dict(which='home')),
    'folder-downloads': ('places', dict(which='downloads')),
    'folder-documents': ('places', dict(which='documents')),
    'folder-pictures': ('places', dict(which='images')),
    'folder-music': ('places', dict(which='music')),
    'folder-videos': ('places', dict(which='videos')),
    'folder-desktop': ('places', dict(which='desktop')),
}


def main():
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.dont_write_bytecode = True
    import studio

    a = sys.argv[sys.argv.index('--') + 1:]
    icon, output = a[0], os.path.abspath(a[1])
    size_, mu = int(a[2]) if len(a) > 2 else 512, int(a[3]) if len(a) > 3 else 64
    module, arg = ICONS[icon]
    mod = importlib.import_module(module)
    root = studio.prepare(size_, mu)
    pieces = mod.build(root, **arg)
    studio.frame_view(root, pieces.get('fill', getattr(mod, 'FILL', studio.FILL)))
    mod.finish(pieces)
    t = time.time()
    studio.render_icon(output, root, pieces.get('opaque', getattr(mod, 'OPAQUE', False)))
    print(f'DONE {icon} {size_}px {mu}spp {time.time() - t:.1f}s')


if __name__ == '__main__':
    main()
