# ESP32-C3 Minimal OS

Micro-OS hybride bare-metal pour ESP32-C3 (RISC-V RV32IMC).

## Structure

```
├── kernel/
│   ├── asm/
│   │   └── boot.S        # Code de boot ASM RISC-V
│   ├── src/
│   │   └── main.c        # Kernel C (UART, trap handler)
│   ├── include/
│   │   ├── kernel.h      # Définitions du kernel
│   │   └── esp32c3.h     # Registres hardware ESP32-C3
│   ├── link.ld           # Linker script custom
│   └── CMakeLists.txt    # Config composant ESP-IDF
├── CMakeLists.txt        # Config projet ESP-IDF
├── Makefile              # Build standalone (sans ESP-IDF)
└── sdkconfig.defaults    # Configuration SDK par défaut
```

## Build

### Avec ESP-IDF (recommandé)
```bash
source $IDF_PATH/export.sh
idf.py set-target esp32c3
idf.py build
idf.py -p /dev/ttyUSB0 flash monitor
```

### Standalone (bare-metal)
```bash
make
make flash PORT=/dev/ttyUSB0
make monitor
```

## Architecture

- **boot.S**: Initialisation CPU (registres, pile, BSS), jump vers kernel_main()
- **main.c**: Init UART via MMIO, trap handler, boucle principale
- **link.ld**: Mapping mémoire IRAM/DRAM ESP32-C3

## Fonctionnalités prévues

- [x] Boot ASM RISC-V
- [x] UART bare-metal
- [x] Trap handler (interrupts/exceptions)
- [ ] Scheduler préemptif
- [ ] Context switching
- [ ] Syscalls
- [ ] Intégration réseau ESP-IDF
