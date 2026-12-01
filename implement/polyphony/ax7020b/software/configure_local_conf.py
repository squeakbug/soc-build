#!/usr/bin/env python3

import os
import sys

path, machine, image, xsa, bit, yocto_dir = sys.argv[1:]
distro = 'amd-edf'
if not os.path.exists(os.path.join(
        yocto_dir, 'sources/meta-amd-edf/meta-amd-edf-core/conf/distro/amd-edf.conf')):
    distro = 'petalinux'
with open(path) as f:
    lines = f.read().splitlines()
start = '# >>> polyphony-ax7020b >>>'
end = '# <<< polyphony-ax7020b <<<'
filtered = []
skip = False
for line in lines:
    if line == start:
        skip = True
        continue
    if line == end:
        skip = False
        continue
    if not skip:
        filtered.append(line)
lines = filtered
lines.extend([
    start,
    'MACHINE = "%s"' % machine,
    'DISTRO = "%s"' % distro,
    'HDF_BASE = "file://"',
    'HDF_PATH = "%s"' % xsa,
    'BITSTREAM_PATH = "%s"' % bit,
    'PREFERRED_PROVIDER_virtual/bitstream = "bitstream"',
    'BIF_BITSTREAM_ATTR = "bitstream"',
    'BIF_PARTITION_IMAGE[bitstream] = "${RECIPE_SYSROOT}/boot/bitstream/download-${MACHINE}.bit"',
    'IMAGE_FSTYPES += "cpio.gz.u-boot"',
    'LICENSE_FLAGS_ACCEPTED += "xilinx"',
    'SKIP_META_VIRT_SANITY_CHECK = "1"',
    'SKIP_META_SECURITY_SANITY_CHECK = "1"',
    'SKIP_META_TPM_SANITY_CHECK = "1"',
    end,
    '',
])
with open(path, 'w') as f:
    f.write('\n'.join(lines))
