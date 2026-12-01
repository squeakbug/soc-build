FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI:append = " file://platform-top.h"

do_configure:append() {
    if [ -f "${B}/.config" ]; then
        sed -i 's|^CONFIG_BOOTCOMMAND=.*|CONFIG_BOOTCOMMAND="if iminfo 0x03000000; then source 0x03000000; else run distro_bootcmd; fi"|' "${B}/.config"
    fi
}
