**English** | [فارسی](02-tools.fa.md)

# The tools and the files

How does code become a circuit in the chip? Which program does it, and what are all those files? You do not need to write code yet.

## The big picture

![From blink.v and blink.ucf to blink.bit](images/flow.svg)

You write only the two yellow files: the circuit and the pins. The tool does the rest.

| Step | What happens | Like, for a microcontroller |
|---|---|---|
| **Simulate** | runs the circuit on the PC, with no board, and draws the signals over time | testing in a debugger |
| **Synthesize** | reads the code and finds the logic tables and registers it needs | compiling |
| **Implement** | gives each part a place in the chip and connects them | linking |
| **Generate** | writes the final file | making the `.hex` file |
| **Load** | sends the file to the board | flashing |

The comparison is only to help you remember. The final file is **not a program**. It has no instructions. It says what is in each table and which wires are connected.

Simulation is not needed to build. It is a way to find mistakes early.

### Implement has three small steps

You will see these names in the tool:

1. **Translate:** puts the circuit and the pin file together
2. **Map:** fits the logic into the real parts of this chip
3. **Place & Route:** chooses the places and the wires, and checks if the circuit is fast enough for the clock

## The programs

**ISE** is the main program from Xilinx for our chip. Its window is called *Project Navigator*. These come with it:

| Program | Job | Do you need it now? |
|---|---|---|
| **ISE (Project Navigator)** | edit code, run all the steps, read the reports | yes |
| **PlanAhead** | shows the pins and the inside of the chip as pictures | nice to look at |
| **CORE Generator** | makes ready parts by asking you questions: clocks, memories | later |
| **ISim** | simulation | later |
| **ChipScope** | shows signals inside the chip while it runs | later, needs a JTAG cable |
| **iMPACT** | loads the chip with a JTAG cable | no, we use `mojo-load` |

**Do you know STM32CubeMX?** There is no exact copy of it here. PlanAhead is like its pin page, and the Clocking Wizard in CORE Generator is like its clock page. But nothing makes a starting project for you, because the chip has no ready UART or timer to turn on.

**ISim on a new Linux:** ISE is from 2013, and ISim can fail with `Failed to compile one of the generated C files`. On our PC the cause was the new `gcc` (version 15). Building for the board still works. For simulation you can use the free program [Icarus Verilog](https://github.com/steveicarus/iverilog).

## The ISE window

| Panel | Where | What it is for |
|---|---|---|
| **Hierarchy** | top left | the chip and your modules. Click a module once to select it |
| **Processes** | under it | the steps for the selected module. Double-click to run |
| **Design Summary** | right | reports. Empty until you build |
| **Console** | bottom | messages, errors and warnings |

If you run a later step, ISE first runs the steps it needs. So for a normal build, just double-click **Generate Programming File**.

**See your circuit as a picture:** open the **+** next to **Synthesize - XST** and double-click **View RTL Schematic**. **View Technology Schematic** shows the same circuit with the real parts of the chip.

## Two ways to build

Both ways run the same Xilinx tools. Choose the one you like.

### Way 1: in ISE

1. **File > Open Project**, and open `blink/ise/blink.xise`.
2. In **Hierarchy**, click `blink` once.
3. In **Processes**, double-click **Generate Programming File**.
4. Wait for the green marks. The result is `blink/ise/blink.bit`.

ISE makes only the `.bit` file, and that is enough for our board. If you want a `.bin` too: right-click **Generate Programming File**, choose **Process Properties**, and turn on **Create Binary Configuration File**.

### Way 2: in the terminal (Linux)

From the main folder of this repository:

```bash
./build.sh blink
```

It takes about 15 seconds on our PC, and makes `blink.bit` and `blink.bin` in `blink/build`.

The script is short. It runs five Xilinx programs, one after another:

| Program | Step | Reads | Makes |
|---|---|---|---|
| `xst` | Synthesize | `.v` | `.ngc` |
| `ngdbuild` | Translate | `.ngc`, `.ucf` | `.ngd` |
| `map` | Map | `.ngd` | `map.ncd` |
| `par` | Place & Route | `map.ncd` | `blink.ncd` |
| `bitgen` | Generate | `blink.ncd` | `.bit`, `.bin` |

You can read it: [build.sh](../build.sh). If a step fails, it stops and shows the end of the messages.

### Which one?

| | ISE | Terminal |
|---|---|---|
| Good for | seeing the reports and the circuit picture | building quickly, again and again |
| Results in | `ise/` | `build/` |

To load the result onto the board, see the [Blink tutorial](../blink/).

## The folders of a project

```
blink/
├── blink.v           the circuit          you write it
├── blink.ucf         the pins             you write it
├── README.md         the tutorial
├── ise/
│   ├── blink.xise    the ISE project      ISE writes it
│   └── ...           results from ISE
└── build/            results from build.sh
common/               modules shared by several projects
```

There is no rule for folders. Many people use a `src` folder. You do not need an `inc` folder either: a module needs no header file. It is enough that its `.v` file is in the project.

## File types

**The ones you need:**

| File | What it is |
|---|---|
| `.v` | Verilog code: the circuit |
| `.ucf` | pins, voltage and clock speed |
| `.xise` | ISE project: the list of files and the settings |
| `.bit` | the final file for the chip |
| `.bin` | the same, without the information at the start |

You may also meet `.vhd` (code in VHDL, another language) and `.vh` (shared constants for Verilog).

**Reports, good to read when something is wrong:**

| File | Answers this question |
|---|---|
| `.syr` | how did the tool understand my code? |
| `.mrp` | how much of the chip did I use? |
| `.par` | is the circuit fast enough? |
| `_pad.txt` | which signal is on which pin? |

**Files between the steps, no need to open:** `.ngc` (after Synthesize), `.ngd` (after Translate), `.ncd` (after Map, and after Place & Route), `.pcf`, `.prj`, `.xst` and many more.

One small build of `blink` makes more than 40 files. Do not worry about them. You can delete the `build` folder at any time and build again. Keep only what you wrote and the `.xise` file. This is also what we keep in this repository.

Next: [what is inside an FPGA?](03-inside.md)
