/*******************************************************************************
 * ESP32-C3 Minimal OS - Hardware Register Definitions
 *
 * Ce fichier définit les adresses des registres hardware de l'ESP32-C3
 * pour l'accès direct (Memory-Mapped I/O) sans utiliser le SDK.
 *
 * Reference: ESP32-C3 Technical Reference Manual
 ******************************************************************************/

#ifndef ESP32C3_H
#define ESP32C3_H

#include <stdint.h>

/*******************************************************************************
 * Types de base
 ******************************************************************************/
typedef volatile uint32_t reg32_t;

/* Macro pour accès aux registres */
#define REG32(addr)     (*(reg32_t *)(addr))
#define REG32_SET(addr, val)    (REG32(addr) = (val))
#define REG32_GET(addr)         (REG32(addr))

/*******************************************************************************
 * Adresses de base des périphériques ESP32-C3
 ******************************************************************************/
#define UART0_BASE      0x60000000UL    /* UART0 */
#define UART1_BASE      0x60010000UL    /* UART1 */
#define SPI0_BASE       0x60002000UL    /* SPI0 (cache flash) */
#define SPI1_BASE       0x60003000UL    /* SPI1 (flash) */
#define I2C0_BASE       0x60013000UL    /* I2C0 */
#define GPIO_BASE       0x60004000UL    /* GPIO */
#define SYSTIMER_BASE   0x60023000UL    /* System Timer */
#define INTMTX_BASE     0x60010000UL    /* Interrupt Matrix */
#define SYSTEM_BASE     0x600C0000UL    /* System registers */
#define RTC_BASE        0x60008000UL    /* RTC */

/*******************************************************************************
 * UART Registers (offset from UARTx_BASE)
 ******************************************************************************/
#define UART_FIFO_OFFSET        0x00    /* RX/TX FIFO (R/W) */
#define UART_INT_RAW_OFFSET     0x04    /* Raw interrupt status */
#define UART_INT_ST_OFFSET      0x08    /* Masked interrupt status */
#define UART_INT_ENA_OFFSET     0x0C    /* Interrupt enable */
#define UART_INT_CLR_OFFSET     0x10    /* Interrupt clear */
#define UART_CLKDIV_OFFSET      0x14    /* Clock divider */
#define UART_STATUS_OFFSET      0x1C    /* UART status */
#define UART_CONF0_OFFSET       0x20    /* Configuration 0 */
#define UART_CONF1_OFFSET       0x24    /* Configuration 1 */

/* UART0 direct register access */
#define UART0_FIFO      REG32(UART0_BASE + UART_FIFO_OFFSET)
#define UART0_INT_RAW   REG32(UART0_BASE + UART_INT_RAW_OFFSET)
#define UART0_INT_ST    REG32(UART0_BASE + UART_INT_ST_OFFSET)
#define UART0_INT_ENA   REG32(UART0_BASE + UART_INT_ENA_OFFSET)
#define UART0_INT_CLR   REG32(UART0_BASE + UART_INT_CLR_OFFSET)
#define UART0_CLKDIV    REG32(UART0_BASE + UART_CLKDIV_OFFSET)
#define UART0_STATUS    REG32(UART0_BASE + UART_STATUS_OFFSET)
#define UART0_CONF0     REG32(UART0_BASE + UART_CONF0_OFFSET)
#define UART0_CONF1     REG32(UART0_BASE + UART_CONF1_OFFSET)

/* UART Status bits */
#define UART_STATUS_TXFIFO_CNT_MASK     0x000003FF  /* TX FIFO count [9:0] */
#define UART_STATUS_TXFIFO_CNT_SHIFT    0
#define UART_STATUS_RXFIFO_CNT_MASK     0x000FFC00  /* RX FIFO count [19:10] */
#define UART_STATUS_RXFIFO_CNT_SHIFT    10

/* UART CONF0 bits */
#define UART_CONF0_TXFIFO_RST   (1 << 18)   /* Reset TX FIFO */
#define UART_CONF0_RXFIFO_RST   (1 << 17)   /* Reset RX FIFO */
#define UART_CONF0_TX_FLOW_EN   (1 << 15)   /* TX flow control enable */
#define UART_CONF0_PARITY_EN    (1 << 1)    /* Parity enable */
#define UART_CONF0_PARITY       (1 << 0)    /* Parity: 0=even, 1=odd */

/* Bits de configuration stop/data */
#define UART_CONF0_STOP_BITS_SHIFT  4
#define UART_CONF0_BIT_NUM_SHIFT    2

/*******************************************************************************
 * GPIO Registers
 ******************************************************************************/
#define GPIO_OUT_REG            REG32(GPIO_BASE + 0x04)
#define GPIO_OUT_W1TS_REG       REG32(GPIO_BASE + 0x08)  /* Set bits */
#define GPIO_OUT_W1TC_REG       REG32(GPIO_BASE + 0x0C)  /* Clear bits */
#define GPIO_ENABLE_REG         REG32(GPIO_BASE + 0x20)
#define GPIO_ENABLE_W1TS_REG    REG32(GPIO_BASE + 0x24)
#define GPIO_ENABLE_W1TC_REG    REG32(GPIO_BASE + 0x28)
#define GPIO_IN_REG             REG32(GPIO_BASE + 0x3C)

/* GPIO Function Select (IO_MUX) */
#define IO_MUX_BASE             0x60009000UL
#define IO_MUX_GPIO_REG(n)      REG32(IO_MUX_BASE + 0x04 + (n) * 4)

/*******************************************************************************
 * System Timer (SYSTIMER) - Pour le scheduling
 ******************************************************************************/
#define SYSTIMER_CONF_REG       REG32(SYSTIMER_BASE + 0x00)
#define SYSTIMER_UNIT0_OP_REG   REG32(SYSTIMER_BASE + 0x04)
#define SYSTIMER_UNIT0_VALUE_LO REG32(SYSTIMER_BASE + 0x0C)
#define SYSTIMER_UNIT0_VALUE_HI REG32(SYSTIMER_BASE + 0x10)

/*******************************************************************************
 * System Registers - Clock control
 ******************************************************************************/
#define SYSTEM_SYSCLK_CONF_REG  REG32(SYSTEM_BASE + 0x00)
#define SYSTEM_CPU_PERI_CLK_EN  REG32(SYSTEM_BASE + 0x04)
#define SYSTEM_PERIP_CLK_EN0    REG32(SYSTEM_BASE + 0x10)
#define SYSTEM_PERIP_RST_EN0    REG32(SYSTEM_BASE + 0x18)

/* Clock enable bits */
#define SYSTEM_UART_CLK_EN      (1 << 2)
#define SYSTEM_UART1_CLK_EN     (1 << 5)

/*******************************************************************************
 * Memory Map Constants
 ******************************************************************************/
#define IRAM_START      0x4037C000UL
#define IRAM_SIZE       0x60000UL       /* 384 KB */
#define DRAM_START      0x3FC80000UL
#define DRAM_SIZE       0x50000UL       /* 320 KB */
#define FLASH_START     0x42000000UL

/*******************************************************************************
 * Interrupt Numbers (ESP32-C3 specific)
 ******************************************************************************/
#define INT_TIMER0      7
#define INT_TIMER1      8
#define INT_UART0       5
#define INT_GPIO        4

/*******************************************************************************
 * Inline functions for common operations
 ******************************************************************************/

/* Délai simple en boucle (non calibré) */
static inline void delay_cycles(uint32_t cycles)
{
    while (cycles--) {
        __asm__ volatile ("nop");
    }
}

/* Lecture atomique d'un registre */
static inline uint32_t atomic_read32(volatile uint32_t *addr)
{
    uint32_t val;
    __asm__ volatile (
        "lw %0, 0(%1)"
        : "=r" (val)
        : "r" (addr)
        : "memory"
    );
    return val;
}

/* Écriture atomique dans un registre */
static inline void atomic_write32(volatile uint32_t *addr, uint32_t val)
{
    __asm__ volatile (
        "sw %0, 0(%1)"
        :
        : "r" (val), "r" (addr)
        : "memory"
    );
}

#endif /* ESP32C3_H */
