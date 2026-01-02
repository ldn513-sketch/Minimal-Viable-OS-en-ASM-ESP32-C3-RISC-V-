/*******************************************************************************
 * ESP32-C3 Minimal OS - Boot Code (RISC-V Assembly)
 *
 * Architecture: RV32IMC (RISC-V 32-bit, Integer, Multiply, Compressed)
 * Fichier: boot.S
 *
 * Ce fichier contient:
 *   1. Le point d'entrée (_start) appelé au reset
 *   2. L'initialisation des registres CPU
 *   3. La configuration de la pile
 *   4. L'initialisation de la BSS
 *   5. Le saut vers kernel_main()
 *
 * Conventions RISC-V utilisées:
 *   - x0 (zero): Toujours zéro, non modifiable
 *   - x1 (ra):   Return address
 *   - x2 (sp):   Stack pointer
 *   - x3 (gp):   Global pointer (pour accès données optimisé)
 *   - x4 (tp):   Thread pointer (pour le multitâche)
 *   - x5-x7:     Temporaires (t0-t2)
 *   - x8 (s0/fp): Frame pointer / saved register
 *   - x9 (s1):   Saved register
 *   - x10-x17:   Arguments/retours (a0-a7)
 *   - x18-x27:   Saved registers (s2-s11)
 *   - x28-x31:   Temporaires (t3-t6)
 *
 * Auteur: Généré pour le projet Minimal-Viable-OS
 ******************************************************************************/

    .section .vectors, "ax"
    .global _start
    .global _reset_vector
    .type _start, @function
    .type _reset_vector, @function

/*******************************************************************************
 * Vecteur de Reset - Point d'entrée absolu
 * Adresse: 0x4037C000 (début IRAM)
 ******************************************************************************/
_reset_vector:
_start:
    /***************************************************************************
     * ÉTAPE 1: Désactiver les interruptions pendant l'initialisation
     * On modifie le CSR mstatus pour masquer les interruptions globales
     **************************************************************************/
    csrci   mstatus, 0x8        # Désactive MIE (Machine Interrupt Enable)

    /***************************************************************************
     * ÉTAPE 2: Initialiser le Global Pointer (gp)
     * Le GP permet un accès optimisé aux données globales via des
     * instructions plus courtes (relaxation du linker)
     **************************************************************************/
    .option push
    .option norelax             # Désactive la relaxation pour cette instruction
    la      gp, __global_pointer$
    .option pop

    /***************************************************************************
     * ÉTAPE 3: Initialiser le Stack Pointer (sp)
     * La pile croît vers les adresses basses en RISC-V
     * On pointe vers le haut de la zone stack définie dans le linker script
     **************************************************************************/
    la      sp, _stack_top

    # Alignement à 16 bytes (requis par l'ABI RISC-V)
    andi    sp, sp, -16

    /***************************************************************************
     * ÉTAPE 4: Initialiser le Thread Pointer (tp)
     * Utilisé pour le multitâche - pointe vers le bloc de contrôle
     * de la tâche courante. Pour l'instant, on l'initialise à 0.
     **************************************************************************/
    li      tp, 0               # Pas de tâche active au boot

    /***************************************************************************
     * ÉTAPE 5: Initialiser la section BSS (données non-initialisées à zéro)
     * On boucle de _bss_start à _bss_end en écrivant des zéros
     **************************************************************************/
    la      t0, _bss_start      # t0 = adresse début BSS
    la      t1, _bss_end        # t1 = adresse fin BSS

.bss_clear_loop:
    bgeu    t0, t1, .bss_done   # Si t0 >= t1, on a fini
    sw      zero, 0(t0)         # Écrire 0 à l'adresse t0
    addi    t0, t0, 4           # t0 += 4 (prochain mot)
    j       .bss_clear_loop     # Continuer la boucle

.bss_done:

    /***************************************************************************
     * ÉTAPE 6: Copier .data de Flash vers RAM (si nécessaire)
     * Note: Pour l'instant, nous supposons que .data est déjà en RAM
     * Cette section sera activée si on boot depuis flash
     **************************************************************************/
    # TODO: Implémenter si boot depuis flash
    # la      t0, _data_lma       # Load Memory Address (en flash)
    # la      t1, _data_start     # Virtual Memory Address (en RAM)
    # la      t2, _data_end
    # ... boucle de copie ...

    /***************************************************************************
     * ÉTAPE 7: Configuration initiale des CSRs (Control and Status Registers)
     * Prépare le CPU pour l'exécution du kernel
     **************************************************************************/

    # Configurer mtvec (Machine Trap Vector) pour les interruptions/exceptions
    la      t0, _trap_handler
    csrw    mtvec, t0

    # Configurer mie (Machine Interrupt Enable) - désactivé pour l'instant
    csrw    mie, zero

    /***************************************************************************
     * ÉTAPE 8: Appeler le kernel C
     * On saute vers kernel_main() qui ne doit jamais retourner
     **************************************************************************/
    la      t0, kernel_main     # Charger l'adresse de kernel_main
    jalr    ra, t0, 0           # Appeler kernel_main

    /***************************************************************************
     * ÉTAPE 9: Si kernel_main retourne, on entre en boucle infinie
     * Ceci ne devrait jamais arriver dans un OS bien conçu
     **************************************************************************/
.halt_loop:
    wfi                         # Wait For Interrupt (mode basse consommation)
    j       .halt_loop          # Boucle infinie

    .size _start, . - _start


/*******************************************************************************
 * Section: Gestionnaire de Traps (Interruptions et Exceptions)
 *
 * Cette section sera étendue pour gérer:
 *   - Les interruptions timer (préemption)
 *   - Les syscalls (ecall)
 *   - Les exceptions (fautes de page, instructions illégales, etc.)
 ******************************************************************************/
    .section .isr, "ax"
    .global _trap_handler
    .type _trap_handler, @function
    .align 4                    # Alignement requis pour mtvec

_trap_handler:
    /***************************************************************************
     * SAUVEGARDE DU CONTEXTE
     * Structure préparée pour le multitâche préemptif
     *
     * Layout du contexte sauvegardé (128 bytes):
     *   Offset 0x00: x1  (ra)
     *   Offset 0x04: x2  (sp) - sauvegardé séparément
     *   Offset 0x08: x3  (gp)
     *   Offset 0x0C: x4  (tp)
     *   Offset 0x10: x5  (t0)
     *   ...
     *   Offset 0x7C: x31 (t6)
     *   Offset 0x80: mepc (PC de retour)
     *   Offset 0x84: mstatus
     **************************************************************************/

    # Réserver de l'espace sur la pile pour le contexte
    addi    sp, sp, -144        # 32 regs * 4 + extras = 144 bytes

    # Sauvegarder tous les registres (sauf x0 qui est toujours 0)
    sw      x1,  0x00(sp)       # ra
    sw      x3,  0x08(sp)       # gp
    sw      x4,  0x0C(sp)       # tp
    sw      x5,  0x10(sp)       # t0
    sw      x6,  0x14(sp)       # t1
    sw      x7,  0x18(sp)       # t2
    sw      x8,  0x1C(sp)       # s0/fp
    sw      x9,  0x20(sp)       # s1
    sw      x10, 0x24(sp)       # a0
    sw      x11, 0x28(sp)       # a1
    sw      x12, 0x2C(sp)       # a2
    sw      x13, 0x30(sp)       # a3
    sw      x14, 0x34(sp)       # a4
    sw      x15, 0x38(sp)       # a5
    sw      x16, 0x3C(sp)       # a6
    sw      x17, 0x40(sp)       # a7
    sw      x18, 0x44(sp)       # s2
    sw      x19, 0x48(sp)       # s3
    sw      x20, 0x4C(sp)       # s4
    sw      x21, 0x50(sp)       # s5
    sw      x22, 0x54(sp)       # s6
    sw      x23, 0x58(sp)       # s7
    sw      x24, 0x5C(sp)       # s8
    sw      x25, 0x60(sp)       # s9
    sw      x26, 0x64(sp)       # s10
    sw      x27, 0x68(sp)       # s11
    sw      x28, 0x6C(sp)       # t3
    sw      x29, 0x70(sp)       # t4
    sw      x30, 0x74(sp)       # t5
    sw      x31, 0x78(sp)       # t6

    # Sauvegarder les CSRs importants
    csrr    t0, mepc            # PC au moment de l'interruption
    sw      t0, 0x7C(sp)
    csrr    t0, mstatus         # État du CPU
    sw      t0, 0x80(sp)
    csrr    t0, mcause          # Cause de l'interruption
    sw      t0, 0x84(sp)

    # Sauvegarder le SP original (avant la soustraction)
    addi    t0, sp, 144
    sw      t0, 0x04(sp)        # sp original

    /***************************************************************************
     * APPELER LE GESTIONNAIRE C
     * Arguments:
     *   a0 = pointeur vers le contexte sauvegardé
     *   a1 = mcause (cause de l'interruption)
     **************************************************************************/
    mv      a0, sp              # Pointeur vers le contexte
    csrr    a1, mcause          # Cause de l'interruption
    csrr    a2, mtval           # Valeur additionnelle (adresse fautive, etc.)

    # Appeler le gestionnaire C
    la      t0, trap_handler_c
    jalr    ra, t0, 0

    /***************************************************************************
     * RESTAURATION DU CONTEXTE
     * On restaure tous les registres depuis la pile
     **************************************************************************/

    # Restaurer les CSRs
    lw      t0, 0x7C(sp)
    csrw    mepc, t0
    lw      t0, 0x80(sp)
    csrw    mstatus, t0

    # Restaurer tous les registres
    lw      x1,  0x00(sp)       # ra
    lw      x3,  0x08(sp)       # gp
    lw      x4,  0x0C(sp)       # tp
    lw      x5,  0x10(sp)       # t0
    lw      x6,  0x14(sp)       # t1
    lw      x7,  0x18(sp)       # t2
    lw      x8,  0x1C(sp)       # s0/fp
    lw      x9,  0x20(sp)       # s1
    lw      x10, 0x24(sp)       # a0
    lw      x11, 0x28(sp)       # a1
    lw      x12, 0x2C(sp)       # a2
    lw      x13, 0x30(sp)       # a3
    lw      x14, 0x34(sp)       # a4
    lw      x15, 0x38(sp)       # a5
    lw      x16, 0x3C(sp)       # a6
    lw      x17, 0x40(sp)       # a7
    lw      x18, 0x44(sp)       # s2
    lw      x19, 0x48(sp)       # s3
    lw      x20, 0x4C(sp)       # s4
    lw      x21, 0x50(sp)       # s5
    lw      x22, 0x54(sp)       # s6
    lw      x23, 0x58(sp)       # s7
    lw      x24, 0x5C(sp)       # s8
    lw      x25, 0x60(sp)       # s9
    lw      x26, 0x64(sp)       # s10
    lw      x27, 0x68(sp)       # s11
    lw      x28, 0x6C(sp)       # t3
    lw      x29, 0x70(sp)       # t4
    lw      x30, 0x74(sp)       # t5
    lw      x31, 0x78(sp)       # t6

    # Restaurer la pile
    addi    sp, sp, 144

    # Retour de l'interruption
    mret                        # Machine Return

    .size _trap_handler, . - _trap_handler


/*******************************************************************************
 * Section: Context Switch (pour le multitâche préemptif)
 *
 * Cette fonction sera appelée par le scheduler pour changer de tâche
 * Signature C: void context_switch(task_context_t* old, task_context_t* new)
 ******************************************************************************/
    .section .context_switch, "ax"
    .global context_switch
    .type context_switch, @function

context_switch:
    /***************************************************************************
     * SAUVEGARDE DU CONTEXTE DE LA TÂCHE COURANTE
     * a0 = pointeur vers la structure de sauvegarde de l'ancienne tâche
     * a1 = pointeur vers la structure de la nouvelle tâche
     **************************************************************************/

    # Sauvegarder les registres callee-saved (s0-s11, ra, sp)
    # Les registres caller-saved sont déjà sauvegardés par l'appelant
    sw      ra,  0x00(a0)
    sw      sp,  0x04(a0)
    sw      s0,  0x08(a0)
    sw      s1,  0x0C(a0)
    sw      s2,  0x10(a0)
    sw      s3,  0x14(a0)
    sw      s4,  0x18(a0)
    sw      s5,  0x1C(a0)
    sw      s6,  0x20(a0)
    sw      s7,  0x24(a0)
    sw      s8,  0x28(a0)
    sw      s9,  0x2C(a0)
    sw      s10, 0x30(a0)
    sw      s11, 0x34(a0)

    /***************************************************************************
     * RESTAURATION DU CONTEXTE DE LA NOUVELLE TÂCHE
     **************************************************************************/

    # Restaurer les registres callee-saved
    lw      ra,  0x00(a1)
    lw      sp,  0x04(a1)
    lw      s0,  0x08(a1)
    lw      s1,  0x0C(a1)
    lw      s2,  0x10(a1)
    lw      s3,  0x14(a1)
    lw      s4,  0x18(a1)
    lw      s5,  0x1C(a1)
    lw      s6,  0x20(a1)
    lw      s7,  0x24(a1)
    lw      s8,  0x28(a1)
    lw      s9,  0x2C(a1)
    lw      s10, 0x30(a1)
    lw      s11, 0x34(a1)

    # Retourner à la nouvelle tâche
    ret

    .size context_switch, . - context_switch


/*******************************************************************************
 * Fonctions utilitaires pour la manipulation des CSRs (depuis le C)
 ******************************************************************************/
    .section .text, "ax"

    .global enable_interrupts
    .type enable_interrupts, @function
enable_interrupts:
    csrsi   mstatus, 0x8        # Set MIE bit
    ret
    .size enable_interrupts, . - enable_interrupts

    .global disable_interrupts
    .type disable_interrupts, @function
disable_interrupts:
    csrci   mstatus, 0x8        # Clear MIE bit
    ret
    .size disable_interrupts, . - disable_interrupts

    .global read_mtime
    .type read_mtime, @function
read_mtime:
    # Lire le timer machine (adresse spécifique ESP32-C3)
    li      t0, 0x60008000      # SYSTIMER base
    lw      a0, 0x04(t0)        # Lire la valeur basse
    ret
    .size read_mtime, . - read_mtime
