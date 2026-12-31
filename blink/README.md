**English** | [فارسی](README.fa.md)

# Blink

The first project: the 8 LEDs on the board count in binary.

**You learn:** clock, register, counter, and how code is connected to real pins.

**You need:** only the board and a USB cable.

## How is an FPGA different from a microcontroller?

A microcontroller has a processor that runs instructions one after another. An FPGA has no processor. It is full of small logic parts, and we connect them together.

So Verilog code is not a program. It **describes a circuit**, and all parts of the circuit work at the same time.

## The idea

The board has a 50 MHz clock: 50 million ticks per second. If an LED blinked that fast, we could not see it.

So we **count** the ticks. In a binary number, each bit changes half as often as the bit before it. The top bits of a big counter are slow enough to see.

```
clock 50 MHz --> [ 32-bit counter ] --> top 8 bits --> 8 LEDs
                         ^
RESET button ------------+
```

## The code, step by step

Full file: [blink.v](blink.v)

### 1. Inputs and outputs

```verilog
module blink (
    input  wire       clk,
    input  wire       rst_n,
    output wire [7:0] led
);
```

A `module` is a piece of circuit with some pins. `[7:0]` means 8 wires side by side, numbered 0 to 7.

The `n` in `rst_n` means the signal is inverted: it is **0** while the button is pressed.

### 2. Memory

```verilog
reg [31:0] counter = 0;
```

This is a 32-bit register: 32 memory cells of one bit each.

### 3. Counting

```verilog
always @(posedge clk) begin
    if (rst_n == 0)
        counter <= 0;
    else
        counter <= counter + 1;
end
```

`posedge clk` is the moment the clock goes from 0 to 1. On every tick the counter goes up by one, or back to 0 if the button is pressed.

`<=` means "store the new value on this tick". One rule is enough for now: inside `always @(posedge clk)`, always use `<=`.

### 4. Connecting the LEDs

```verilog
assign led = counter[31:24];
```

`assign` is like soldering a wire: the LEDs always show the top 8 bits of the counter.

## How fast are the LEDs?

Bit 24 changes once every 2^24 ticks:

```
2^24 / 50,000,000 = 0.34 second
```

| LED | Changes every |
|---|---|
| `led[0]` | 0.34 s |
| `led[1]` | 0.67 s |
| `led[2]` | 1.3 s |
| `led[3]` | 2.7 s |
| `led[4]` | 5.4 s |
| `led[5]` | 11 s |
| `led[6]` | 21 s |
| `led[7]` | 43 s |

## The pin file

The code does not know which pin of the chip is `clk` or `led`. The file [blink.ucf](blink.ucf) says so:

```
NET "clk"    LOC = P56  | IOSTANDARD = LVTTL;
```

This means: the signal `clk` is on pin 56 and uses 3.3 V levels.

## Build and run

**In ISE:** open `ise/blink.xise` and run **Generate Programming File**. All the steps are on the [front page](../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh blink
mojo-load --ram blink/build/blink.bin
```

`--ram` loads the design temporarily: it is gone when the power is off. To keep it, run the same command without `--ram`.

## What you should see

- `led[0]` blinks fastest. Each next LED is half as fast.
- While you hold RESET, all LEDs are off.
- When you release it, counting starts again from 0.

## How big is the circuit?

| Part | Used | In the chip |
|---|---|---|
| Registers | 32 | 11,440 |
| Logic tables (LUTs) | 32 | 5,720 |

The 32 registers are exactly the 32 bits of `counter`.

## Exercises

1. Write `counter[29:22]` instead of `counter[31:24]`. How many times faster are the LEDs?
2. Make the counter count down.
3. Invert the LEDs: on becomes off, off becomes on. Hint: `~` inverts every bit.

<details>
<summary>Answers</summary>

1. Four times. We moved down two bits, and each bit is twice as fast as the next one.
2. Write `counter - 1` instead of `counter + 1`.
3. Write `assign led = ~counter[31:24];`

</details>

## If it does not work

- **`ISE not found`:** your ISE is in another folder. Set `XILINX_SETTINGS` to the path of your `settings64.sh`.
- **`permission denied` when loading:** run this, then log out and log in again.

```bash
sudo usermod -aG dialout $USER
```
