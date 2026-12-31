**English** | [فارسی](README.fa.md)

# Learn FPGA with the Mojo V3 board

A step-by-step tutorial for a quick start with FPGAs. We build different examples on one real board, and every example ends with a result you can see: a blinking LED, a message on the PC, a picture from a camera.

![The Mojo Plus board with an OV7670 camera on it](camera-ov7670/02-camera-id/camera-on-board.jpg)

Each folder is one project, with a tutorial and simple code.

**The board:** Mojo V3 or Mojo Plus, with a Spartan-6 XC6SLX9 chip. → **[Meet the board and the chip](board/)**

**How it was made:** this tutorial was made with the help of AI (Claude). Every project was built and tested on a real Mojo Plus board.

## Start here

New to FPGAs? Read these five short pages first. You do not need to write any code yet.

1. [The history of FPGAs, and how the chips are named](intro/01-history.md)
2. [The tools and the files](intro/02-tools.md)
3. [What is inside an FPGA?](intro/03-inside.md)
4. [Other FPGAs, and CPLDs](intro/04-other-chips.md)
5. [The languages, and why we use Verilog](intro/05-languages.md)

## Projects

| Project | What you learn | Level | Do this first |
|---|---|---|---|
| [Blink](blink/) | clock, register, counter | beginner | nothing |
| [Serial hello](uart-hello/) | serial (UART), using modules, talking to a PC | beginner | Blink |
| [Camera 1: test image](camera-ov7670/01-test-image/) | pixels, state machine, showing a picture on the PC | beginner | Serial hello |
| [Camera 2: wiring and ID](camera-ov7670/02-camera-id/) | connecting a chip safely, SCCB (I2C), two-way wires | intermediate | Camera 1 |
| [Camera 3: a real picture](camera-ov7670/03-capture/) | reading a camera, memory inside the FPGA, averaging | intermediate | Camera 2 |
| [Camera 4: color](camera-ov7670/04-color/) | color, packets with a checksum, sending only what has changed | intermediate | Camera 3 |

More projects will be added here.

Some tutorials have a part called **Problems we had**: real bugs, how we found them, and what we learned.

## What you need

- The board and a USB cable
- **Xilinx ISE 14.7** (the free WebPACK edition is enough)
- **mojo-load** or **MojoLoader**, to load a design onto the board. Both are in [mojo-plus-tools](https://github.com/mhtayebzadeh/mojo-plus-tools)

## Way 1: use ISE

Every project has a ready ISE project in its `ise` folder.

1. In ISE choose **File > Open Project** and open, for example, `blink/ise/blink.xise`.
2. In the **Hierarchy** panel, double-click a file to edit it.
3. Click the main module (`blink`) once to select it.
4. In the **Processes** panel, double-click **Generate Programming File**.
5. When it finishes, the result is `blink/ise/blink.bit`. Load it with MojoLoader, or:

```bash
mojo-load --ram blink/ise/blink.bit
```

On Linux you can start ISE like this:

```bash
bash -c 'source /opt/Xilinx/14.7/ISE_DS/settings64.sh; ise blink/ise/blink.xise'
```

## Way 2: use the command line (Linux)

```bash
./build.sh blink
mojo-load --ram blink/build/blink.bin
```

The first command turns the code into a file for the FPGA. The second one loads it onto the board.

## Folders

- `intro/`: the introduction, without code
- `common/`: small modules shared by several projects
- the other folders: one project each. Big projects have numbered steps inside

## License

[MIT](LICENSE): you can use, change and share the code freely.
