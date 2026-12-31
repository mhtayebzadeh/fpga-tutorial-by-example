**English** | [فارسی](04-other-chips.fa.md)

# Other FPGAs, and CPLDs

We learn on one chip. How different are the others? And if you learn this one, can you use the rest?

## What is the same everywhere?

Logic tables, registers, wires between them, and pins. Every FPGA has these, from every company. The ideas of the [last page](03-inside.md) work everywhere.

## How do FPGAs differ?

| Difference | Example |
|---|---|
| **Size** | from a few hundred tables to millions |
| **Inputs of each table** | 6 in our chip, 4 in Lattice iCE40, Gowin GW1N and Microchip PolarFire |
| **Memory and multipliers** | small chips may have no multiplier at all |
| **Fast serial links** | for PCI Express or fast networks. Our chip has none |
| **A ready processor** | Zynq has ARM processors next to the FPGA part |
| **Where the design is kept** | see below |
| **Speed and power** | some are made for a small battery, some for a data center |
| **Pins and package** | from a few dozen pins to more than a thousand |
| **Tools** | the program, its price, and how well it works on your computer |

So when you choose a chip, do not look only at the number of logic cells. First ask: how many pins, how much memory, any special part?

### Where is the design kept?

| Kind | At power-off | Example |
|---|---|---|
| **Temporary memory (SRAM)** | the chip is empty. It needs a flash or another chip to load it | our Spartan-6, most big FPGAs |
| **Flash inside** | the design stays in the chip. No extra chip is needed | Gowin GW1N |
| **The switches themselves keep it** | the design stays, and works right after power-on | Microchip PolarFire |

The first kind is the most common, because it can be changed any number of times and can be made with the newest factories.

## What is a CPLD?

A **CPLD** is a smaller and simpler relative of the FPGA. You also write Verilog for it, and it also becomes a circuit.

| | CPLD | FPGA |
|---|---|---|
| Size | small: tens to hundreds of registers | thousands to millions |
| Inside | a few big AND/OR blocks around one central connection | many small tables in a sea of wires |
| Design at power-off | stays | usually lost |
| After power-on | works almost at once | must be loaded first |
| Signal delay | easy to know before | depends on the place and the wires |
| Memory, multipliers | none | yes |
| Good for | joining chips together, power-on order, small control jobs | almost everything else |

A handy way to think of it: a CPLD is a small notebook that is always open at the right page, an FPGA is a big empty whiteboard.

**Today the border is not clear.** Classic CPLDs, like the Xilinx XC9500 and CoolRunner, are no longer made. New chips for the same jobs, like Lattice MachXO2 or Altera MAX 10, have tables inside like an FPGA, and keep the design inside like a CPLD.

## If I learn one, do I know the others?

**Most of it, yes.**

| Moves with you | New for each company |
|---|---|
| the Verilog language | the program: ISE, Vivado, Quartus, ... |
| thinking in circuits, not in steps | the pin file |
| registers, clocks, state machines | the names and details of memory, multiplier and clock parts |
| simulation | the way to load the chip |
| finding timing problems | the datasheets |

The pin file always says the same thing in different words:

| Company | Program | Pin file |
|---|---|---|
| Xilinx, older chips (ours) | ISE | `.ucf` |
| Xilinx (AMD), newer chips | Vivado | `.xdc` |
| Altera | Quartus | `.qsf` |
| Lattice | Radiant or Diamond | `.pdc` or `.lpf` |
| Gowin | Gowin EDA | `.cst` |

Take our Blink as an example. On another board, the counter code can stay almost the same. You write a new pin file, and if the clock is not 50 MHz the LEDs blink at another speed.

It is harder when a design uses the special parts directly, for example a Xilinx clock part. That piece must be changed. This is one reason our projects use plain Verilog wherever they can.

It is a little like microcontrollers: if you know C on an STM32, you can learn another one quickly, but you still have to read its manual.

## Sources

- [Lattice iCE40 datasheet](https://www.mouser.com/catalog/specsheets/Lattice_12-03-2025_Ice40.pdf), [Gowin GW1N datasheet](https://cdn.gowinsemi.com.cn/DS100E.pdf), [PolarFire overview](https://ww1.microchip.com/downloads/aemDocuments/documents/FPGA/ProductDocuments/ProductBrief/PolarFire-FPGA-Product-Overview-60001657.pdf)
- [CPLD and FPGA compared](https://fpgacenter.com/blog/cpld-vs-fpga)
- [The end of the Xilinx CPLDs](https://www.eejournal.com/article/amd-discontinues-coolrunner-and-xc9500-cplds-and-spartan-ii-and-3-fpgas-buy-em-while-you-can/)

Next: [the languages, and why we use Verilog](05-languages.md)
