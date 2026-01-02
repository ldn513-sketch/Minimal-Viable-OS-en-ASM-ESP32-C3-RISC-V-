/*******************************************************************************
 * ESP32-C3 Minimal OS - Linker Script
 *
 * Architecture: RISC-V 32-bit (RV32IMC)
 * Target: ESP32-C3
 *
 * Memory Map ESP32-C3:
 *   - IRAM (Instruction RAM): 0x4037C000, 400KB (partagé avec cache)
 *   - DRAM (Data RAM):        0x3FC80000, 400KB
 *   - Flash (XIP):            0x42000000, jusqu'à 16MB
 *   - RTC FAST:               0x50000000, 8KB
 *
 * Note: Ce linker script est conçu pour un boot personnalisé sans
 * le bootloader standard ESP-IDF. Le code démarre en IRAM.
 ******************************************************************************/

/* Point d'entrée du programme - notre routine de boot ASM */
ENTRY(_start)

/* Définition des régions mémoire ESP32-C3 */
MEMORY
{
    /* IRAM - Instruction RAM (exécution rapide, pas de cache miss) */
    /* Utilisé pour le code critique: boot, interrupts, scheduler */
    iram (rwx) : ORIGIN = 0x4037C000, LENGTH = 0x60000   /* 384KB */

    /* DRAM - Data RAM pour les données */
    dram (rw)  : ORIGIN = 0x3FC80000, LENGTH = 0x50000   /* 320KB */

    /* RTC FAST Memory - Survit au deep sleep */
    rtc_fast (rw) : ORIGIN = 0x50000000, LENGTH = 0x2000 /* 8KB */
}

/* Taille de la pile principale (8KB pour le kernel) */
__stack_size = 0x2000;

/* Taille du tas (heap) - 64KB initial */
__heap_size = 0x10000;

SECTIONS
{
    /***************************************************************************
     * SECTION .text - Code exécutable
     * Placé en IRAM pour exécution directe sans latence flash
     **************************************************************************/
    .text : ALIGN(4)
    {
        _text_start = .;

        /* Vecteur de reset - DOIT être au début */
        KEEP(*(.vectors))
        KEEP(*(.vectors.*))

        /* Code de boot ASM - critique, en premier */
        KEEP(*(.boot))
        KEEP(*(.boot.*))
        *boot*.o(.text .text.*)

        /* Code du scheduler et context switch (critique pour le temps réel) */
        *(.scheduler)
        *(.context_switch)

        /* Gestionnaires d'interruptions */
        *(.isr)
        *(.isr.*)
        KEEP(*(.interrupt_handlers))

        /* Reste du code */
        *(.text)
        *(.text.*)

        /* Code en lecture seule */
        *(.rodata)
        *(.rodata.*)

        . = ALIGN(4);
        _text_end = .;
    } > iram

    /***************************************************************************
     * SECTION .data - Données initialisées
     * Placé en DRAM
     **************************************************************************/
    .data : ALIGN(4)
    {
        _data_start = .;

        /* Global pointer pour accès optimisé (relaxation RISC-V) */
        __global_pointer$ = . + 0x800;

        /* Données initialisées */
        *(.data)
        *(.data.*)
        *(.sdata)
        *(.sdata.*)

        . = ALIGN(4);
        _data_end = .;
    } > dram

    /***************************************************************************
     * SECTION .bss - Données non-initialisées (zeroed)
     **************************************************************************/
    .bss (NOLOAD) : ALIGN(4)
    {
        _bss_start = .;

        *(.bss)
        *(.bss.*)
        *(.sbss)
        *(.sbss.*)
        *(COMMON)

        . = ALIGN(4);
        _bss_end = .;
    } > dram

    /***************************************************************************
     * SECTION .heap - Tas pour allocation dynamique
     **************************************************************************/
    .heap (NOLOAD) : ALIGN(8)
    {
        _heap_start = .;
        . = . + __heap_size;
        _heap_end = .;
    } > dram

    /***************************************************************************
     * SECTION .stack - Pile principale du kernel
     * Placée à la fin de la DRAM, croît vers le bas
     **************************************************************************/
    .stack (NOLOAD) : ALIGN(16)
    {
        _stack_bottom = .;
        . = . + __stack_size;
        _stack_top = .;
    } > dram

    /***************************************************************************
     * SECTION .rtc - Données persistantes (survive deep sleep)
     **************************************************************************/
    .rtc (NOLOAD) : ALIGN(4)
    {
        _rtc_start = .;
        *(.rtc.data)
        *(.rtc.bss)
        _rtc_end = .;
    } > rtc_fast

    /***************************************************************************
     * Zone réservée pour la sauvegarde des contextes (multitâche)
     * Chaque contexte = 32 registres * 4 bytes = 128 bytes
     * Prévoir 16 tâches max = 2KB
     **************************************************************************/
    .task_contexts (NOLOAD) : ALIGN(16)
    {
        _task_ctx_start = .;
        . = . + (128 * 16);  /* 16 contextes de 128 bytes */
        _task_ctx_end = .;
    } > dram

    /* Symboles pour le code de démarrage */
    _end = .;

    /* Vérification que tout tient en mémoire */
    ASSERT(_stack_top <= ORIGIN(dram) + LENGTH(dram),
           "Erreur: La pile dépasse la DRAM disponible!")
}

/*******************************************************************************
 * Symboles exportés pour le code ASM et C
 ******************************************************************************/
PROVIDE(_stack_ptr = _stack_top);
PROVIDE(_global_pointer = __global_pointer$);
PROVIDE(_iram_start = ORIGIN(iram));
PROVIDE(_iram_end = ORIGIN(iram) + LENGTH(iram));
PROVIDE(_dram_start = ORIGIN(dram));
PROVIDE(_dram_end = ORIGIN(dram) + LENGTH(dram));
