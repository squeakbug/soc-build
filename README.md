# soc-build

## Example 1


```sh
# Export environment variables
source site-setup.sh
## Забавно, что шрифты нужны для запуска gw_sh
export LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libfreetype.so
export LD_LIBRARY_PATH=~/Gowin/Gowin_V1.9.12.04/IDE/lib
# Build environment
./build.sh env create
source ${SYNTH}/venv/bin/activate
./build.sh install-tool litex
./build.sh install-tool verilator
# Download IP-block source
./build.sh install-core polyphony
# Run SoC sumulation with litex CLI
./build.sh litex-sim polyphony

# After litex CLI loaded, data from configuration address space can be read:
mem_read 0x80010050 0x8
```

## Example 2

```sh
source site-setup.sh
./build.sh install-tool yocto-xilinx
cd implement
./build.sh polyphony ax7020b all
```

## Sources

### SoC build env examples 

- https://github.com/gvsoc/gvsoc
- https://github.com/danodus/xgsoc

### Datasheets

- https://github.com/alinxalinx/AX7Z020B_2023.1

### Tools

- https://github.com/fossi-foundation/nix-eda
