**English** | [فارسی](README.fa.md)

# The board and the chip

This is the board we use in all projects of this repository. On it we build different examples step by step, and every example ends with a result you can see.

You do not need to remember this page. Read it once, and come back when you need a number.

![The Mojo Plus board with a camera on it](../camera-ov7670/02-camera-id/camera-on-board.jpg)

In the picture: the big black chip is the FPGA, half hidden by the camera of our [camera projects](../camera-ov7670/02-camera-id/). The square chip at the upper left is the USB chip, and the small one with 8 pins next to it is the flash. The LEDs and the RESET button are on the right.

## What is on the board?

```
            +-------------------------------------------------+
            |                    Mojo board                   |
            |                                                 |
 PC <-USB-> |  USB chip  <--serial-->  FPGA  <--->  84 pins   | <-> camera, motor, ...
            |     |                     |  |                  |
            |     +----> flash          |  +--> 8 LEDs        |
            |        (keeps a design)   |                     |
            |                 50 MHz clock, RESET button      |
            +-------------------------------------------------+
```

| Part | What it does |
|---|---|
| **FPGA** (XC6SLX9) | the main chip: our circuits are built inside it |
| **USB chip** | loads our design into the FPGA, and passes serial data to the PC |
| **Flash** (32 Mbit) | keeps a design when the power is off |
| **Clock** | 50 million ticks per second |
| **8 LEDs and a RESET button** | the simplest output and input |
| **84 pins** | for connecting other parts |
| **8 analog inputs** | read by the USB chip, because the FPGA cannot measure voltages |

## Two versions of the board

| | Mojo V3 | Mojo Plus |
|---|---|---|
| FPGA | XC6SLX9 | XC6SLX9 (the same) |
| USB chip | ATmega32U4 | STM32F103 |
| Analog inputs | 10 bits | 12 bits |
| Power | USB or 4.8 to 12 V | USB or 5 V (9 V at most) |

The clock, LEDs, button and serial link use the same FPGA pins on both. So our designs should work on both. **We have tested them on a Mojo Plus only.**

## What is inside the FPGA?

The full name of the chip is **Xilinx Spartan-6 XC6SLX9-2TQG144**:

```
XC6S   LX9    -2      TQG144
  |     |      |         |
family size  speed   package with 144 pins
```

It has no processor. It is full of small parts, and our Verilog code says how to connect them:

| Part | How many | What it does |
|---|---|---|
| Logic tables (LUTs) | 5,720 | any small logic function: and, or, compare, add, ... |
| Registers (flip-flops) | 11,440 | each one remembers one bit |
| Memory blocks | 32 | 2 KB each, 64 KB together |
| Multipliers (DSP) | 16 | fast multiplication, for filters and controllers |
| Clock parts | 4 DCM + 2 PLL | make other clock speeds from 50 MHz |
| Pins for our use | 102 | inputs and outputs, 84 of them are on the headers |

UART, I2C and motor control are not in this list. In a microcontroller they are ready-made. Here we build them ourselves, as many as we need.

### Is it big enough?

For learning, yes. Our projects use only a little of it:

| Project | Registers | LUTs | Memory blocks |
|---|---|---|---|
| Blink | 32 | 32 | 0 |
| Serial hello | 91 | 106 | 0 |
| Camera 4: color | 311 | 483 | 4 |
| **The whole chip** | **11,440** | **5,720** | **32** |

## The pins

The numbers printed next to the headers are the pin numbers of the FPGA. The same numbers go into the `.ucf` file.

Hold the board with the USB connector on the left. Top header:

```
5V  3V3 50 40 34 32 29 26 23 21 16 14 11  9  7  5  1 143 141 139 137 133 131 126 123
GND GND 51 41 35 33 30 27 24 22 17 15 12 10  8  6  2 144 142 140 138 134 132 127 124
```

Bottom header:

```
GND 3V3 SUS  58 67 75 79 81 83 85 88 93 95 98 100 102 105 112 115 117 119 121 TMS TDI RST
5V  3V3 DONE 57 66 74 78 80 82 84 87 92 94 97  99 101 104 111 114 116 118 120 TDO TCK GND
```

This is the Mojo Plus. The Mojo V3 has the same numbers in the same order, and the `5V` pin is called `RAW`. Always trust the numbers printed on your own board.

Pins that already have a job:

| Signal | FPGA pin |
|---|---|
| 50 MHz clock | 56 |
| RESET button (0 = pressed) | 38 |
| LEDs 0 to 7 | 134, 133, 132, 131, 127, 126, 124, 123 |
| Serial from the PC | 55 |
| Serial to the PC | 59 |
| "USB chip is ready" | 70 |

The LED pins are also on the top header. If you connect something there, the LEDs see it too.

## Be careful

- **The FPGA pins are for 3.3 V.** Never connect 5 V to them. It can destroy the chip.
- **Do not power things from an FPGA pin.** A pin can give only a few milliamps. Use `3V3` and `GND`. A motor always needs its own driver and power.
- **Unplug the USB cable** before you connect or move wires.
- **Never connect two outputs together.**
- **The USB chip is slow** in the direction of the PC: on the Mojo Plus we measured about 2,000 bytes per second. Too much data can make it hang until you unplug the board.

## More

- [Schematics, user guide and drawings of the boards](https://github.com/mhtayebzadeh/mojo-plus-tools/blob/main/docs/board.md)
- [Spartan-6 overview, DS160](https://docs.amd.com/v/u/en-US/ds160) (AMD)

Ready? Start with [Blink](../blink/).
