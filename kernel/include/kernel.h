/*******************************************************************************
 * ESP32-C3 Minimal OS - Kernel Header
 *
 * Déclarations communes pour le noyau
 ******************************************************************************/

#ifndef KERNEL_H
#define KERNEL_H

#include <stdint.h>
#include <stddef.h>

/*******************************************************************************
 * Types fondamentaux
 ******************************************************************************/
typedef uint8_t   u8;
typedef uint16_t  u16;
typedef uint32_t  u32;
typedef int8_t    i8;
typedef int16_t   i16;
typedef int32_t   i32;

typedef u32 bool_t;
#define TRUE  1
#define FALSE 0

/*******************************************************************************
 * Structure de contexte pour le multitâche
 * Doit correspondre exactement au layout utilisé dans boot.S
 ******************************************************************************/
typedef struct {
    u32 ra;             /* x1  - Return address */
    u32 sp;             /* x2  - Stack pointer */
    u32 s0;             /* x8  - Saved register / Frame pointer */
    u32 s1;             /* x9  - Saved register */
    u32 s2;             /* x18 - Saved register */
    u32 s3;             /* x19 - Saved register */
    u32 s4;             /* x20 - Saved register */
    u32 s5;             /* x21 - Saved register */
    u32 s6;             /* x22 - Saved register */
    u32 s7;             /* x23 - Saved register */
    u32 s8;             /* x24 - Saved register */
    u32 s9;             /* x25 - Saved register */
    u32 s10;            /* x26 - Saved register */
    u32 s11;            /* x27 - Saved register */
} task_context_t;

/*******************************************************************************
 * Structure de contexte complet (pour les interruptions)
 ******************************************************************************/
typedef struct {
    u32 regs[32];       /* x0-x31 (x0 toujours 0 mais réservé pour alignement) */
    u32 mepc;           /* PC de retour */
    u32 mstatus;        /* Status CPU */
    u32 mcause;         /* Cause de l'interruption */
} trap_frame_t;

/*******************************************************************************
 * États des tâches
 ******************************************************************************/
typedef enum {
    TASK_READY = 0,
    TASK_RUNNING,
    TASK_BLOCKED,
    TASK_SLEEPING,
    TASK_TERMINATED
} task_state_t;

/*******************************************************************************
 * Bloc de contrôle de tâche (TCB)
 ******************************************************************************/
#define TASK_NAME_MAX   16
#define MAX_TASKS       16

typedef struct task_tcb {
    u32             id;                     /* ID unique de la tâche */
    char            name[TASK_NAME_MAX];    /* Nom de la tâche */
    task_state_t    state;                  /* État courant */
    u32             priority;               /* Priorité (0 = plus haute) */
    task_context_t  context;                /* Contexte sauvegardé */
    u32             *stack_base;            /* Base de la pile */
    u32             stack_size;             /* Taille de la pile */
    u32             wake_time;              /* Temps de réveil (si sleeping) */
    struct task_tcb *next;                  /* Tâche suivante dans la liste */
} task_tcb_t;

/*******************************************************************************
 * Fonctions exportées par l'assembleur (boot.S)
 ******************************************************************************/
extern void context_switch(task_context_t *old_ctx, task_context_t *new_ctx);
extern void enable_interrupts(void);
extern void disable_interrupts(void);
extern u32 read_mtime(void);

/*******************************************************************************
 * Fonctions du kernel
 ******************************************************************************/

/* Initialisation UART */
void uart_init(u32 baudrate);
void uart_putc(char c);
void uart_puts(const char *s);
char uart_getc(void);
int  uart_available(void);

/* Impression formatée basique */
void kprintf(const char *fmt, ...);

/* Gestion des tâches (à implémenter) */
int  task_create(const char *name, void (*entry)(void), u32 priority, u32 stack_size);
void task_yield(void);
void task_exit(void);
void task_sleep(u32 ms);

/* Scheduler */
void scheduler_init(void);
void scheduler_start(void);
void schedule(void);

/* Gestionnaire de traps */
void trap_handler_c(trap_frame_t *frame, u32 mcause, u32 mtval);

/* Panic - Arrêt d'urgence */
void panic(const char *msg);

#endif /* KERNEL_H */
