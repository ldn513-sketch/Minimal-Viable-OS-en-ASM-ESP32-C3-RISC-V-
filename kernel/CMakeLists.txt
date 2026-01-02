#################################################################################
# ESP32-C3 Minimal OS - Kernel Component CMakeLists.txt
#
# Ce composant contient:
#   - Code de boot en assembleur RISC-V (boot.S)
#   - Noyau minimal en C (main.c)
#   - Linker script personnalisé (link.ld)
#################################################################################

# Fichiers sources du kernel
set(KERNEL_SOURCES
    "src/main.c"
)

# Fichiers assembleur
set(KERNEL_ASM_SOURCES
    "asm/boot.S"
)

# Répertoires d'include
set(KERNEL_INCLUDES
    "include"
)

#################################################################################
# Enregistrer le composant auprès d'ESP-IDF
#################################################################################
idf_component_register(
    SRCS
        ${KERNEL_SOURCES}
        ${KERNEL_ASM_SOURCES}
    INCLUDE_DIRS
        ${KERNEL_INCLUDES}
    REQUIRES
        # Dépendances minimales ESP-IDF (peuvent être retirées pour full bare-metal)
        # spi_flash
        # esp_rom
    LDFRAGMENTS
        # Fragment de linker pour placer nos sections
)

#################################################################################
# Configuration des flags de compilation
#################################################################################

# Flags pour le code C
target_compile_options(${COMPONENT_LIB} PRIVATE
    -Wall
    -Wextra
    -Werror=return-type
    -fno-builtin
    -ffreestanding
    -nostdlib
    -O2
)

# Flags pour l'assembleur
set_source_files_properties(${KERNEL_ASM_SOURCES} PROPERTIES
    COMPILE_FLAGS "-march=rv32imc -mabi=ilp32"
)

#################################################################################
# Configuration du linker (optionnel - pour full custom)
#################################################################################

# Décommenter pour utiliser notre propre linker script complet
# Au lieu du linker ESP-IDF
# target_link_options(${COMPONENT_LIB} INTERFACE
#     -T${CMAKE_CURRENT_SOURCE_DIR}/link.ld
#     -nostartfiles
#     -nostdlib
# )

# Forcer l'inclusion de notre code de boot (éviter le garbage collection)
target_link_options(${COMPONENT_LIB} INTERFACE
    -Wl,--undefined=_start
    -Wl,--undefined=_reset_vector
)

#################################################################################
# Messages de configuration
#################################################################################
message(STATUS "Kernel component configured")
message(STATUS "  Sources: ${KERNEL_SOURCES}")
message(STATUS "  ASM: ${KERNEL_ASM_SOURCES}")
