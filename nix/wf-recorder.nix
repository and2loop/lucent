# SPDX-License-Identifier: GPL-3.0-or-later
# wf-recorder paced at a constant frame rate, so screen effects record smoothly.
{ wf-recorder }:

wf-recorder.overrideAttrs (old: {
  patches = (old.patches or [ ]) ++ [ ../patches/wf-recorder-pace.patch ];
})
