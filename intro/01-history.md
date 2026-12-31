**English** | [فارسی](01-history.fa.md)

# The history of FPGAs, and how the chips are named

No code on this page. After it, you will know who makes FPGAs, and what a name like `XC6SLX9-2TQG144C` tells you.

## What is an FPGA, in one minute?

Most chips have a fixed circuit, made in the factory. An **FPGA** is a chip whose circuit **you** decide, after you buy it. You can change it again as many times as you like.

The name says it: **F**ield **P**rogrammable **G**ate **A**rray. "Field" means outside the factory, on your desk. "Gate array" means many small logic parts side by side.

## A short history

![Xilinx from 1984 to 2022](images/timeline.svg)

- **1984:** Ross Freeman, Bernard Vonderschmitt and James Barnett start **Xilinx**. Making a custom chip was slow and expensive. Freeman's idea was a chip that can be changed after it is made.
- **1985:** the **XC2064**, the first commercial FPGA. It had only 64 logic blocks.
- **1998:** two families: **Spartan** for low cost, **Virtex** for high performance.
- **2009:** **Spartan-6**, the family of the chip on our board.
- **2010:** the **7 series**, still very common on learning boards.
- **2011:** **Zynq**: an ARM processor and an FPGA in one chip.
- **2019:** the first **Versal** chips: an FPGA with processors and, in some models, engines for AI.
- **2022:** AMD buys Xilinx. New documents say AMD, but people still say Xilinx.

## Other companies

| Company | Known for | Families you may see |
|---|---|---|
| **AMD (Xilinx)** | from small to very big chips | Spartan, Artix, Kintex, Virtex, Zynq, Versal |
| **Altera** | the old rival of Xilinx. Part of Intel from 2015, mostly sold to the investment company Silver Lake in 2025 | Cyclone (low cost), Arria, Stratix, Agilex |
| **Lattice** | small chips that use little power, good free and open tools | iCE40, ECP5 |
| **Microchip** | space, defense and low power. The line began at a company called Actel | PolarFire, IGLOO |
| **Gowin** | low price, used on the Tang Nano boards | LittleBee, Arora |

The ideas are the same in all of them. If you learn on one, moving to another is mostly learning new tools.

## How FPGA chips are named

This is the chip on our board:

![The parts of the name XC6SLX9-2TQG144C](images/part-number.svg)

| Part | Meaning | Other values |
|---|---|---|
| `XC` | a normal Xilinx chip | `XA`: for cars |
| `6S` | Spartan-6 | `7A`: Artix-7, `7K`: Kintex-7 |
| `LX` | logic only | `LXT`: also has very fast serial links |
| `9` | size, about 9,000 logic cells | `4` to `150` in this family |
| `-2` | speed grade. **A bigger number is faster** | `-3`: faster |
| `TQ` | package: flat, with legs you can see | `FT`, `CSG`: balls under the chip, harder to solder |
| `G` | lead-free | |
| `144` | number of pins | |
| `C` | temperature of the chip: 0 to 85 °C | `I`: -40 to 100 °C |

**The size number is only a rough guide.** A "logic cell" is a unit for comparing chips, not a real part you can count. Our chip has 5,720 logic tables. For a real comparison, look at the datasheet.

When you start a project, the tool asks for the family, device, package and speed. You read all of them from this name.

## What are they used for?

An FPGA is a good choice when you need:

- **many things at the same time:** cameras, radar, signal processing
- **exact timing and a fast answer:** motor control, measuring instruments, networks
- **an unusual connection:** a chip or screen that a microcontroller cannot talk to
- **a test before making a real chip**

It is **not** a good choice for menus, Wi-Fi, or a simple job that a cheap microcontroller can do. That is easier and cheaper with a microcontroller.

## What do they cost?

Prices change a lot, so these are only rough sizes:

| Chip | Price of one |
|---|---|
| small (Lattice, Gowin) | a few dollars |
| ours, XC6SLX9 | about 35 dollars at big distributors |
| medium | tens to hundreds of dollars |
| the biggest | thousands of dollars or more |

Other sellers offer our chip for much less. Be careful: it can be a used or fake part.

## Is our chip too old?

It is an old family, but good for learning, and AMD has promised to keep making it until at least 2030.

One thing matters: the new Xilinx software, **Vivado, does not support Spartan-6**. We use the older **ISE 14.7**. For a new product, choose a newer family.

## Sources

- Names and sizes: [Spartan-6 overview, DS160](https://docs.amd.com/v/u/en-US/ds160)
- History: [AMD, 40 years of the FPGA](https://www.amd.com/en/blogs/2025/from-invention-to-ai-acceleration--celebrating-40-years-of-fpga-.html), [Xilinx](https://en.wikipedia.org/wiki/Xilinx) and [Altera](https://en.wikipedia.org/wiki/Altera) on Wikipedia
- Until 2030: [AMD blog](https://www.amd.com/en/blogs/2023/amd-extends-spartan-6-product-lifecycle-through-at.html)
- Price: [Mouser](https://www.mouser.com/ProductDetail/AMD-Xilinx/XC6SLX9-2TQG144C?qs=rrS6PyfT74cKOj%2FX%2FYJ9TA%3D%3D), seen in December 2026

Next: [the tools and the files](02-tools.md)
