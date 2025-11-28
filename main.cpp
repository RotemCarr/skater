#include <cstdint>
#include <cstdbool>

#include "timers.h"

// ---------------------------------------
// Register definitions
// ---------------------------------------
constexpr uintptr_t RESETS_RESET_ADDR          = 0x4000c000;
constexpr uintptr_t RESETS_RESET_DONE_ADDR     = 0x4000c008;
constexpr uintptr_t IO_BANK0_GPIO22_CTRL_ADDR  = 0x400140b4;
constexpr uintptr_t SIO_GPIO_OE_SET_ADDR       = 0xd0000024;
constexpr uintptr_t SIO_GPIO_OUT_XOR_ADDR      = 0xd000001c;

volatile uint32_t& RESETS_RESET          = *reinterpret_cast<volatile uint32_t*>(RESETS_RESET_ADDR);
volatile uint32_t& RESETS_RESET_DONE     = *reinterpret_cast<volatile uint32_t*>(RESETS_RESET_DONE_ADDR);
volatile uint32_t& IO_BANK0_GPIO22_CTRL  = *reinterpret_cast<volatile uint32_t*>(IO_BANK0_GPIO22_CTRL_ADDR);
volatile uint32_t& SIO_GPIO_OE_SET       = *reinterpret_cast<volatile uint32_t*>(SIO_GPIO_OE_SET_ADDR);
volatile uint32_t& SIO_GPIO_OUT_XOR      = *reinterpret_cast<volatile uint32_t*>(SIO_GPIO_OUT_XOR_ADDR);

// ---------------------------------------
// Main
// ---------------------------------------
int main(void)
{
    // Set GPIO 22 function to SIO
    IO_BANK0_GPIO22_CTRL = 5;

    // Enable output for GPIO 22
    SIO_GPIO_OE_SET = (1u << 22);
    RESETS_RESET &= ~(1 << 5); // Bring IO_BANK0 out of reset state
    while (!(RESETS_RESET_DONE & (1 << 5))); // Wait for peripheral to respond
    IO_BANK0_GPIO22_CTRL = 5; // Set GPIO 22 function to SIO

    while (true)
    {
        for (uint32_t i = 0; i < 100000; ++i); // Wait for some time
                // Toggle GPIO 22
        SIO_GPIO_OUT_XOR = (1u << 22);
    }

    return 0;
}