#################################################################################
# ESP32-C3 Minimal OS - Standalone Makefile (Sans ESP-IDF)
#
# Ce Makefile permet de compiler le projet en mode bare-metal complet,
# sans dépendance à ESP-IDF. Utile pour le développement et le debug.
#
# Usage:
#   make              - Compile le projet
#   make flash        - Flash vers l'ESP32-C3
#   make monitor      - Ouvre un terminal série
#   make clean        - Nettoie les fichiers compilés
#   make dump         - Affiche le désassemblage
#
# Prérequis:
#   - Toolchain: riscv32-esp-elf-gcc (ou riscv32-unknown-elf-gcc)
#   - esptool.py pour le flash
#################################################################################

#################################################################################
# Configuration de la toolchain
#################################################################################
# Préfixe de la toolchain (adapter si nécessaire)
TOOLCHAIN_PREFIX ?= riscv32-esp-elf-

CC      = $(TOOLCHAIN_PREFIX)gcc
AS      = $(TOOLCHAIN_PREFIX)as
LD      = $(TOOLCHAIN_PREFIX)ld
OBJCOPY = $(TOOLCHAIN_PREFIX)objcopy
OBJDUMP = $(TOOLCHAIN_PREFIX)objdump
SIZE    = $(TOOLCHAIN_PREFIX)size

# Outil de flash ESP32
ESPTOOL ?= esptool.py
PORT    ?= /dev/ttyUSB0
BAUD    ?= 460800

#################################################################################
# Répertoires
#################################################################################
BUILD_DIR  = build
KERNEL_DIR = kernel
SRC_DIR    = $(KERNEL_DIR)/src
ASM_DIR    = $(KERNEL_DIR)/asm
INC_DIR    = $(KERNEL_DIR)/include

#################################################################################
# Fichiers sources
#################################################################################
C_SOURCES   = $(wildcard $(SRC_DIR)/*.c)
ASM_SOURCES = $(wildcard $(ASM_DIR)/*.S)

# Fichiers objets
C_OBJECTS   = $(patsubst $(SRC_DIR)/%.c,$(BUILD_DIR)/%.o,$(C_SOURCES))
ASM_OBJECTS = $(patsubst $(ASM_DIR)/%.S,$(BUILD_DIR)/%.o,$(ASM_SOURCES))
OBJECTS     = $(ASM_OBJECTS) $(C_OBJECTS)

# Linker script
LDSCRIPT = $(KERNEL_DIR)/link.ld

# Sortie
TARGET     = $(BUILD_DIR)/minimal_os
TARGET_ELF = $(TARGET).elf
TARGET_BIN = $(TARGET).bin

#################################################################################
# Flags de compilation
#################################################################################
# Architecture RISC-V pour ESP32-C3
ARCH_FLAGS = -march=rv32imc -mabi=ilp32

# Flags communs
COMMON_FLAGS = $(ARCH_FLAGS) \
               -ffreestanding \
               -fno-builtin \
               -nostdlib \
               -ffunction-sections \
               -fdata-sections

# Flags C
CFLAGS = $(COMMON_FLAGS) \
         -std=gnu11 \
         -Wall \
         -Wextra \
         -Werror=return-type \
         -O2 \
         -g \
         -I$(INC_DIR)

# Flags assembleur
ASFLAGS = $(ARCH_FLAGS) \
          -g

# Flags linker
LDFLAGS = $(ARCH_FLAGS) \
          -T$(LDSCRIPT) \
          -nostartfiles \
          -nostdlib \
          -Wl,--gc-sections \
          -Wl,-Map=$(TARGET).map

#################################################################################
# Règles de compilation
#################################################################################

.PHONY: all clean flash monitor dump size idf-build

# Règle par défaut
all: $(BUILD_DIR) $(TARGET_BIN) size

# Créer le répertoire de build
$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

# Compiler les fichiers C
$(BUILD_DIR)/%.o: $(SRC_DIR)/%.c | $(BUILD_DIR)
	@echo "CC  $<"
	@$(CC) $(CFLAGS) -c $< -o $@

# Compiler les fichiers assembleur
$(BUILD_DIR)/%.o: $(ASM_DIR)/%.S | $(BUILD_DIR)
	@echo "AS  $<"
	@$(CC) $(ASFLAGS) -c $< -o $@

# Linker
$(TARGET_ELF): $(OBJECTS) $(LDSCRIPT)
	@echo "LD  $@"
	@$(CC) $(LDFLAGS) $(OBJECTS) -o $@

# Créer le binaire
$(TARGET_BIN): $(TARGET_ELF)
	@echo "BIN $@"
	@$(OBJCOPY) -O binary $< $@

#################################################################################
# Commandes utilitaires
#################################################################################

# Afficher la taille
size: $(TARGET_ELF)
	@echo ""
	@echo "=== Memory Usage ==="
	@$(SIZE) $(TARGET_ELF)
	@echo ""

# Désassembler
dump: $(TARGET_ELF)
	@$(OBJDUMP) -d -S $(TARGET_ELF) > $(TARGET).lst
	@echo "Disassembly written to $(TARGET).lst"

# Flash vers l'ESP32-C3
# Note: Pour un boot custom, il faut adapter les adresses
flash: $(TARGET_BIN)
	@echo "Flashing to ESP32-C3..."
	$(ESPTOOL) --chip esp32c3 --port $(PORT) --baud $(BAUD) \
		write_flash 0x0 $(TARGET_BIN)

# Moniteur série
monitor:
	@echo "Opening serial monitor on $(PORT)..."
	@python3 -m serial.tools.miniterm $(PORT) 115200

# Nettoyer
clean:
	@echo "Cleaning..."
	@rm -rf $(BUILD_DIR)

#################################################################################
# Build via ESP-IDF (recommandé pour un système complet)
#################################################################################

# Build avec ESP-IDF
idf-build:
	@echo "Building with ESP-IDF..."
	idf.py build

# Flash avec ESP-IDF
idf-flash:
	idf.py -p $(PORT) flash

# Monitor avec ESP-IDF
idf-monitor:
	idf.py -p $(PORT) monitor

# Flash et monitor avec ESP-IDF
idf-flash-monitor:
	idf.py -p $(PORT) flash monitor

#################################################################################
# Aide
#################################################################################
help:
	@echo "ESP32-C3 Minimal OS Build System"
	@echo ""
	@echo "Standalone build (bare-metal):"
	@echo "  make          - Build the project"
	@echo "  make clean    - Clean build files"
	@echo "  make flash    - Flash binary to ESP32-C3"
	@echo "  make monitor  - Open serial monitor"
	@echo "  make dump     - Generate disassembly"
	@echo "  make size     - Show memory usage"
	@echo ""
	@echo "ESP-IDF build (recommended):"
	@echo "  make idf-build         - Build with ESP-IDF"
	@echo "  make idf-flash         - Flash with ESP-IDF"
	@echo "  make idf-monitor       - Monitor with ESP-IDF"
	@echo "  make idf-flash-monitor - Flash and monitor"
	@echo ""
	@echo "Variables:"
	@echo "  PORT=$(PORT)  - Serial port"
	@echo "  BAUD=$(BAUD)  - Flash baud rate"
