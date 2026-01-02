/*******************************************************************************
 * ESP32-C3 Minimal OS - Kernel Main
 *
 * Point d'entrée C après l'initialisation assembleur.
 * Ce fichier contient:
 *   - Initialisation UART par registres (Memory-Mapped I/O)
 *   - Fonctions de sortie texte basiques
 *   - Boucle principale du kernel
 *
 * NOTE: Aucune bibliothèque standard utilisée. Tout est bare-metal.
 ******************************************************************************/

#include "kernel.h"
#include "esp32c3.h"

/*******************************************************************************
 * Constantes
 ******************************************************************************/
#define DEFAULT_BAUDRATE    115200
#define APB_CLK_FREQ        40000000    /* 40 MHz APB clock */
#define UART_TX_FIFO_SIZE   128

/*******************************************************************************
 * Variables globales
 ******************************************************************************/
static volatile u32 tick_count = 0;     /* Compteur de ticks système */

/*******************************************************************************
 * UART - Initialisation et fonctions de base
 ******************************************************************************/

/**
 * @brief Initialise l'UART0 par accès direct aux registres
 * @param baudrate Vitesse en bauds (ex: 115200)
 */
void uart_init(u32 baudrate)
{
    /* Étape 1: Activer l'horloge UART (normalement déjà fait par le ROM bootloader) */
    /* SYSTEM_PERIP_CLK_EN0 |= SYSTEM_UART_CLK_EN; */

    /* Étape 2: Calculer le diviseur d'horloge
     * CLKDIV = APB_CLK / BAUDRATE
     * Le registre contient une partie entière et une partie fractionnaire
     */
    u32 clk_div = APB_CLK_FREQ / baudrate;

    /* Écrire le diviseur (bits [11:0] = partie entière, [23:12] = fraction) */
    UART0_CLKDIV = (clk_div & 0xFFF) | ((0 & 0xFFF) << 12);

    /* Étape 3: Configuration de base
     * - 8 bits de données (bit_num = 3 pour 8 bits)
     * - 1 bit de stop (stop_bits = 1)
     * - Pas de parité
     */
    u32 conf0 = 0;
    conf0 |= (3 << UART_CONF0_BIT_NUM_SHIFT);   /* 8 bits de données */
    conf0 |= (1 << UART_CONF0_STOP_BITS_SHIFT); /* 1 bit de stop */
    /* Pas de parité (bits déjà à 0) */

    UART0_CONF0 = conf0;

    /* Étape 4: Reset des FIFOs TX et RX */
    UART0_CONF0 |= UART_CONF0_TXFIFO_RST | UART_CONF0_RXFIFO_RST;
    UART0_CONF0 &= ~(UART_CONF0_TXFIFO_RST | UART_CONF0_RXFIFO_RST);

    /* Étape 5: Désactiver toutes les interruptions UART pour l'instant */
    UART0_INT_ENA = 0;
    UART0_INT_CLR = 0xFFFFFFFF; /* Clear all pending */
}

/**
 * @brief Envoie un caractère via UART0
 * @param c Caractère à envoyer
 */
void uart_putc(char c)
{
    /* Attendre que le FIFO TX ait de la place */
    while ((UART0_STATUS & UART_STATUS_TXFIFO_CNT_MASK) >= UART_TX_FIFO_SIZE) {
        /* Busy wait */
    }

    /* Écrire le caractère dans le FIFO */
    UART0_FIFO = (u32)c;
}

/**
 * @brief Envoie une chaîne de caractères via UART0
 * @param s Chaîne à envoyer (null-terminated)
 */
void uart_puts(const char *s)
{
    while (*s) {
        if (*s == '\n') {
            uart_putc('\r');    /* Ajouter CR avant LF pour compatibilité terminal */
        }
        uart_putc(*s++);
    }
}

/**
 * @brief Lit un caractère depuis UART0 (bloquant)
 * @return Caractère lu
 */
char uart_getc(void)
{
    /* Attendre qu'un caractère soit disponible */
    while (((UART0_STATUS >> UART_STATUS_RXFIFO_CNT_SHIFT) & 0x3FF) == 0) {
        /* Busy wait */
    }

    return (char)(UART0_FIFO & 0xFF);
}

/**
 * @brief Vérifie si des données sont disponibles en réception
 * @return Nombre de caractères disponibles
 */
int uart_available(void)
{
    return (UART0_STATUS >> UART_STATUS_RXFIFO_CNT_SHIFT) & 0x3FF;
}

/*******************************************************************************
 * Fonctions utilitaires d'impression
 ******************************************************************************/

/**
 * @brief Convertit un nombre en chaîne hexadécimale et l'affiche
 */
static void print_hex(u32 val)
{
    static const char hex_chars[] = "0123456789ABCDEF";
    char buf[9];
    int i;

    for (i = 7; i >= 0; i--) {
        buf[i] = hex_chars[val & 0xF];
        val >>= 4;
    }
    buf[8] = '\0';

    uart_puts("0x");
    uart_puts(buf);
}

/**
 * @brief Convertit un nombre en décimal et l'affiche
 */
static void print_dec(u32 val)
{
    char buf[12];
    int i = 10;

    buf[11] = '\0';

    if (val == 0) {
        uart_putc('0');
        return;
    }

    while (val > 0 && i >= 0) {
        buf[i--] = '0' + (val % 10);
        val /= 10;
    }

    uart_puts(&buf[i + 1]);
}

/**
 * @brief Printf minimaliste pour le kernel
 * Supporte: %s, %c, %x, %d, %p, %%
 */
void kprintf(const char *fmt, ...)
{
    __builtin_va_list ap;
    __builtin_va_start(ap, fmt);

    while (*fmt) {
        if (*fmt == '%') {
            fmt++;
            switch (*fmt) {
                case 's': {
                    const char *s = __builtin_va_arg(ap, const char *);
                    uart_puts(s ? s : "(null)");
                    break;
                }
                case 'c': {
                    char c = (char)__builtin_va_arg(ap, int);
                    uart_putc(c);
                    break;
                }
                case 'x':
                case 'X':
                case 'p': {
                    u32 val = __builtin_va_arg(ap, u32);
                    print_hex(val);
                    break;
                }
                case 'd':
                case 'u': {
                    u32 val = __builtin_va_arg(ap, u32);
                    print_dec(val);
                    break;
                }
                case '%':
                    uart_putc('%');
                    break;
                default:
                    uart_putc('%');
                    uart_putc(*fmt);
                    break;
            }
        } else {
            if (*fmt == '\n') {
                uart_putc('\r');
            }
            uart_putc(*fmt);
        }
        fmt++;
    }

    __builtin_va_end(ap);
}

/*******************************************************************************
 * Gestionnaire de traps (appelé depuis l'assembleur)
 ******************************************************************************/

/**
 * @brief Gestionnaire C pour les interruptions et exceptions
 * @param frame Pointeur vers le contexte sauvegardé
 * @param mcause Cause de l'interruption/exception
 * @param mtval Valeur additionnelle (adresse fautive, etc.)
 */
void trap_handler_c(trap_frame_t *frame, u32 mcause, u32 mtval)
{
    /* Bit 31 de mcause indique si c'est une interruption (1) ou exception (0) */
    bool_t is_interrupt = (mcause >> 31) & 1;
    u32 cause_code = mcause & 0x7FFFFFFF;

    if (is_interrupt) {
        /* Traitement des interruptions */
        switch (cause_code) {
            case 7:  /* Machine Timer Interrupt */
                tick_count++;
                /* TODO: Appeler le scheduler pour la préemption */
                break;
            case 11: /* Machine External Interrupt */
                /* TODO: Gérer les interruptions périphériques */
                break;
            default:
                kprintf("[IRQ] Unknown interrupt: %d\n", cause_code);
                break;
        }
    } else {
        /* Traitement des exceptions */
        kprintf("\n!!! EXCEPTION !!!\n");
        kprintf("Cause: %d\n", cause_code);
        kprintf("MEPC:  %x\n", frame->mepc);
        kprintf("MTVAL: %x\n", mtval);

        switch (cause_code) {
            case 0:
                kprintf("Instruction address misaligned\n");
                break;
            case 1:
                kprintf("Instruction access fault\n");
                break;
            case 2:
                kprintf("Illegal instruction\n");
                break;
            case 3:
                kprintf("Breakpoint\n");
                break;
            case 4:
                kprintf("Load address misaligned\n");
                break;
            case 5:
                kprintf("Load access fault\n");
                break;
            case 6:
                kprintf("Store address misaligned\n");
                break;
            case 7:
                kprintf("Store access fault\n");
                break;
            case 8:
            case 9:
            case 11:
                kprintf("Environment call (syscall)\n");
                /* TODO: Dispatcher les syscalls */
                /* Avancer PC de 4 pour passer l'instruction ecall */
                frame->mepc += 4;
                return;
            default:
                kprintf("Unknown exception\n");
                break;
        }

        /* Pour les exceptions fatales, on s'arrête */
        panic("Unhandled exception");
    }
}

/*******************************************************************************
 * Fonctions de contrôle du kernel
 ******************************************************************************/

/**
 * @brief Arrêt d'urgence du système
 * @param msg Message d'erreur à afficher
 */
void panic(const char *msg)
{
    disable_interrupts();

    kprintf("\n\n");
    kprintf("*****************************\n");
    kprintf("*** KERNEL PANIC ***\n");
    kprintf("*****************************\n");
    kprintf("Reason: %s\n", msg);
    kprintf("\nSystem halted.\n");

    /* Boucle infinie */
    while (1) {
        __asm__ volatile ("wfi");
    }
}

/*******************************************************************************
 * Point d'entrée du kernel
 ******************************************************************************/

/**
 * @brief Point d'entrée C, appelé depuis boot.S après initialisation hardware
 * Cette fonction ne doit JAMAIS retourner.
 */
void kernel_main(void)
{
    /* =========================================================================
     * PHASE 1: Initialisation matérielle de base
     * ========================================================================= */

    /* Initialiser l'UART pour la communication série */
    uart_init(DEFAULT_BAUDRATE);

    /* Message de démarrage */
    kprintf("\n\n");
    kprintf("========================================\n");
    kprintf("  ESP32-C3 Minimal OS\n");
    kprintf("  Architecture: RISC-V (RV32IMC)\n");
    kprintf("========================================\n\n");

    kprintf("[BOOT] OS BOOTED\n");
    kprintf("[BOOT] UART initialized at %d baud\n", DEFAULT_BAUDRATE);

    /* Afficher quelques informations système */
    kprintf("[INFO] Stack pointer: %x\n", (u32)&msg);  /* Approximation */
    kprintf("[INFO] BSS start: %x\n", (u32)&tick_count);

    /* =========================================================================
     * PHASE 2: Initialisation du kernel
     * ========================================================================= */

    kprintf("\n[INIT] Kernel initialization...\n");

    /* TODO: Initialiser le gestionnaire de mémoire */
    kprintf("[INIT] Memory manager: TODO\n");

    /* TODO: Initialiser le scheduler */
    kprintf("[INIT] Scheduler: TODO\n");

    /* TODO: Initialiser le timer pour la préemption */
    kprintf("[INIT] System timer: TODO\n");

    /* =========================================================================
     * PHASE 3: Boucle principale (temporaire - sera remplacée par le scheduler)
     * ========================================================================= */

    kprintf("\n[READY] Kernel ready. Entering main loop.\n");
    kprintf("[DEBUG] Type characters to test UART echo...\n\n");

    /* Boucle d'écho simple pour tester l'UART */
    while (1) {
        if (uart_available()) {
            char c = uart_getc();

            /* Écho avec modification pour montrer que ça fonctionne */
            kprintf("Received: '%c' (0x%x)\n", c, (u32)c);

            /* Commandes simples de debug */
            switch (c) {
                case 'h':
                    kprintf("\nCommands:\n");
                    kprintf("  h - This help\n");
                    kprintf("  t - Show tick count\n");
                    kprintf("  m - Memory info\n");
                    kprintf("  r - Reboot (not implemented)\n");
                    break;
                case 't':
                    kprintf("Tick count: %d\n", tick_count);
                    break;
                case 'm':
                    kprintf("Memory regions:\n");
                    kprintf("  IRAM: 0x4037C000 - 384KB\n");
                    kprintf("  DRAM: 0x3FC80000 - 320KB\n");
                    break;
                case 'r':
                    kprintf("Reboot not implemented yet.\n");
                    break;
            }
        }

        /* Petite pause pour ne pas saturer le CPU */
        delay_cycles(1000);
    }
}
