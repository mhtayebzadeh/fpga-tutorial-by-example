**English** | [فارسی](03-inside.fa.md)

# What is inside an FPGA?

Still no code. We open the chip and meet its parts, one by one.

## Think of a box of building blocks

An FPGA comes from the factory full of small ready parts, but **not connected** to each other. Your design says two things:

1. what each part must do
2. which wires connect them

That is all. There is no processor inside our chip, and no list of instructions.

## The map of our chip

![Map of the XC6SLX9 with the blink design in red](images/chip-map.svg)

This is not a sketch of some FPGA. It is our chip, drawn from the data inside ISE. The sizes are simplified, the places are real.

The red parts are our [Blink](../blink/) project. Its 32-bit counter is that small red column, close to the pins of the LEDs at the top. ISE chose the place. The rest of the chip is still free.

Now let us look at each color.

## 1. The logic table: decides

![A logic table with two inputs](images/lut.svg)

A **LUT** (look-up table) does not calculate. It only **looks up the answer in a small table**. The inputs say which row, and the output is the number written there.

If you write other numbers in the table, the same part becomes AND, OR, XOR or anything else. This is the main trick of an FPGA.

Our chip has 5,720 of them, each with 6 inputs. If your logic needs more inputs, the tool joins several tables.

## 2. The register: remembers

![A register changes only on the clock tick](images/register.svg)

A table forgets: when its inputs change, its output changes too. To remember something, we need a **register**, also called a **flip-flop**. It keeps **one bit**.

It looks at its input only at the clock tick, the moment when the clock goes from 0 to 1. Until the next tick it does not care what the input does. Look at the short pulse in the picture: the register never saw it.

This is why the clock is so important. It makes thousands of registers change together, in step.

## 3. Table + register = almost everything

Put them in a loop: the table works out the **next** value, and the register keeps the **current** one.

```
      +-----------------------------+
      |                             |
      +--> [ table: +1 ] --> [ register ] --> LED
                                 ^
                               clock
```

On each tick the number goes up by one. This is a counter, and it is exactly how Blink works: 32 registers for 32 bits, and 32 tables to add one.

Counters, serial links, even whole processors are made of this same idea, only bigger.

## 4. The logic block: tables and registers in groups

![One slice with four tables and eight registers](images/slice.svg)

Tables and registers are not alone. Four tables and eight registers make a **slice**, and two slices make one **logic block** (CLB). Each blue piece on the map is one logic block.

Half of the slices also have a fast path between neighbors, the red arrows. When you add two numbers, the "carry" goes from one digit to the next through it. That is why the counter on the map stands in a straight column.

You will see the word *slice* in the reports. You do not have to choose slices yourself.

## 5. The wires: connect

The space between the blocks is not empty. It is full of wires and small electronic switches. In fact, a large part of an FPGA is wiring.

**Long wires cost time.** A signal needs a little time to cross the chip. If a path is too long for one clock tick, the circuit does not work reliably. This is why the tool tries to put connected parts close together, and why it checks the timing at the end.

## 6. The special parts

You can build everything from tables and registers, but some jobs would use too many of them. For these the chip has ready parts:

| Part | On the map | What it is good for |
|---|---|---|
| **Memory block** (Block RAM) | purple, 32 of 2 KB | keeping a lot of data: a line of a picture, sound, a letter table |
| **Multiplier** (DSP) | orange, 16 | fast multiplying and adding: filters, controllers |
| **Clock parts** (DCM, PLL) | green, 4 + 2 | making other speeds from the 50 MHz clock |

One register keeps 1 bit. One memory block keeps about 16,000 bits, but you cannot read them all at once: you give an address and get one piece, like the memory of a microcontroller.

The clock also has **its own wires**, so that a tick reaches the whole chip at almost the same moment. That is why a clock should come in on a special pin. On our board this is pin 56, and it is already connected.

## 7. The pins: talk to the world

The chip has 144 pins, but not all of them are for you:

| Pins | How many | Job |
|---|---|---|
| inputs and outputs | 102 | your signals |
| power | 21 | for the inside, and for each group of pins |
| ground (GND) | 13 | |
| fixed jobs | 8 | loading the design, JTAG |

Why so many power pins? Thousands of parts can change at the same moment, and each change needs a little current.

**You choose what each pin does.** In a microcontroller, a serial port can use only a few fixed pins. Here almost any signal can go to any free input/output pin. The `.ucf` file says which one, and it also sets the voltage type and extras like a pull-up resistor.

**The pins are in four groups, called banks.** All pins in one bank share the same output power, so one bank cannot give 3.3 V and 1.8 V at the same time. On our board you do not have to think about it: use 3.3 V.

## How does the design get into the chip, and stay there?

What is written in the tables, and which switches are on: all of this is kept in a memory called the **configuration**. The `.bit` file is exactly this information.

In our chip this memory is temporary: **it is lost when the power goes off**. After every power-on the FPGA is empty, and something must fill it again. On our board, a second chip does this job: the USB chip.

![The PC, the USB chip, the flash and the FPGA](images/loading.svg)

There are two ways to load a design:

| | Only into the FPGA | Into the flash |
|---|---|---|
| Command | `mojo-load --ram blink.bit` | `mojo-load blink.bit` |
| The way | PC → USB chip → FPGA | PC → USB chip → flash, then flash → USB chip → FPGA |
| After power-off | gone | comes back by itself |
| Good for | trying things: it is faster | a finished design |

The flash cannot run the design. It only keeps a copy of the file. The circuit always works inside the FPGA.

**Is a helper chip always needed?** The configuration must come from somewhere, but not always from a microcontroller. On many boards the FPGA reads a flash chip by itself at power-on. Spartan-6 can do that too, but on our board the USB chip does it. Some other FPGAs have the flash inside. See [other chips](04-other-chips.md).

## In short

| Part | In one sentence |
|---|---|
| Logic table | gives an answer for its inputs |
| Register | remembers one bit until the next tick |
| Wires | connect everything |
| Memory block | keeps a lot of data |
| Multiplier | multiplies fast |
| Clock parts | make the rhythm |
| Pins | connect to the outside |

**Did we see everything?** Everything you need to start. There are a few more small parts that we skipped: registers and delay lines right at the pins, for very fast signals, and a controller for big DDR memory chips, which cannot be used in our 144-pin package.

The numbers and the pin map of our board are on [the board and the chip](../board/).

**Want to see it yourself?** Build Blink in ISE. Then in **Processes** open **Implement Design > Place & Route** and double-click **Analyze Timing / Floorplan Design (PlanAhead)**. Look for the small column of the counter.

## Sources

- [Spartan-6 overview, DS160](https://docs.amd.com/v/u/en-US/ds160)
- [Spartan-6 logic blocks, UG384](https://docs.amd.com/v/u/en-US/ug384)
- The map: made with the `xdl` program of ISE 14.7, from the chip data and from our built Blink

Next: [other FPGAs, and CPLDs](04-other-chips.md)
