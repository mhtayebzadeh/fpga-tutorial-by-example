**English** | [فارسی](README.fa.md)

# Camera, part 2: wiring and camera ID

We connect the OV7670 camera, read its product number, and check that every wire carries a signal.

**You learn:** how to connect the camera safely, how to talk to a chip with two wires (SCCB, almost the same as I2C), and how to use a wire in both directions.

**You need:** the board, a USB cable, an OV7670 module **without FIFO** (18 pins), and jumper wires: 2 if you plug the camera into the header (way A), or 18 if you use wires for everything (way B). Do [part 1](../01-test-image/) first.

## The pins of the camera

| Pin | What it does | Direction |
|---|---|---|
| `3.3V`, `GND` | power | |
| `MCLK` | main clock for the camera | board to camera |
| `RESET` | 0 = reset | board to camera |
| `PWDN` | 1 = sleep | board to camera |
| `SCL`, `SDA` | settings | SCL: board to camera, SDA: both |
| `VS` | a new picture begins | camera to board |
| `HS` | a row is being sent | camera to board |
| `PCLK` | on every pulse, one byte is ready | camera to board |
| `D0` to `D7` | the byte | camera to board |

## Step 1: put the design on the board first

Do this **before** connecting the camera. An old design may use the same pins as outputs and fight with the camera.

This time we write to the flash (no `--ram`), because the power will be off while we connect the wires.

**In ISE:** open `ise/camera_id.xise`, run **Generate Programming File**, and load the `.bit` file with MojoLoader in *Flash* mode. All the steps are on the [front page](../../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh camera-ov7670/02-camera-id
mojo-load camera-ov7670/02-camera-id/build/camera_id.bin
```

## Step 2: connect the wires

**Unplug the USB cable first.** This table is for both ways:

| Camera | Board | Camera | Board |
|---|---|---|---|
| `GND` | `GND` next to `TCK` | `3.3V` | `3V3` |
| `SDA` | 81 | `SCL` | 80 |
| `HS` | 83 | `VS` | 82 |
| `MCLK` | 85 | `PCLK` | 84 |
| `D6` | 88 | `D7` | 87 |
| `D4` | 93 | `D5` | 92 |
| `D2` | 95 | `D3` | 94 |
| `D0` | 98 | `D1` | 97 |
| `PWDN` | 100 | `RESET` | 99 |

The numbers are printed on the board, next to the bottom header.

### Way A: plug the camera into the header (better)

![The camera plugged into the bottom header, with two wires for power](camera-on-board.jpg)

The pins in the table were chosen so that the camera fits straight into the bottom header. No long wires means less noise. Only the power needs two wires:

1. Hold the board as in the picture, with the USB connector on the left.
2. Put the camera into the bottom header so that `SCL` is in 80 and `RESET` is in 99. The row with `GND`, `SDA`, `HS` is the upper row.
3. The `3.3V` and `GND` pins of the camera are now in 78 and 79. **These are normal FPGA pins. They do not give power.**
4. So connect power with two wires: `3.3V` of the camera to `3V3` (red in the picture), and `GND` of the camera to `GND` next to `TCK` (brown). In the picture the wires are soldered to the camera.

**Never use 78 and 79 as outputs while the camera sits there.** They touch its 3.3 V and GND, so an output would make a short circuit. Our designs do not use them, and ISE makes unused pins inputs.

Count the pins twice. If the camera is one place too far to the side, everything is wrong.

### Way B: use wires for everything

Connect all 18 pins with wires from the table. Keep them as short as you can, 10 to 20 cm. The camera pins come out at the back, where left and right are mirrored, so follow the printed names.

### Before you plug in the USB cable

Look again:

- **Nothing goes to `5V` (or `RAW`).** It is right next to `3V3` and can destroy the camera.
- `3.3V` and `GND` of the camera are not swapped.

If the camera or the board gets hot, unplug it at once.

## Step 3: check

```bash
python3 camera-ov7670/02-camera-id/check.py
```

You should see:

```
Camera number: 76 73
  OK, this is an OV7670
Wires from the camera:
  PCLK: OK
  HS: OK
  VS: OK
  D0: OK
  ...
  D7: OK
```

`OK` means the wire is moving between 0 and 1. The check cannot see **swapped** wires, for example `D3` and `D5`. So compare them with the table too.

## How does SCCB work?

The camera has about 200 settings, each with a number. We read and write them with two wires: `SCL` is the clock and `SDA` carries the data.

```
SDA  ‾‾\____ bit ____ bit ____ ... ____/‾‾
SCL  ‾‾‾‾\____/‾‾\____/‾‾\____ ... __/‾‾‾‾
       start    1       2              stop
```

- **Start:** `SDA` falls while `SCL` is 1.
- **Bits:** `SDA` changes only while `SCL` is 0, and is read while `SCL` is 1.
- **Stop:** `SDA` rises while `SCL` is 1.
- After every 8 bits there is a 9th bit, where the other side may answer.

To read the product number (setting `0A`) we need two transfers:

```
42  0A      "I want to know setting 0A"
43  ..      "tell me"  ->  the camera answers 76
```

`42` is the address of the camera for writing, and `43` for reading. All these numbers are hexadecimal.

## The code, step by step

| File | What it does |
|---|---|
| [camera_id.v](camera_id.v) | the main module |
| [sccb.v](../../common/sccb.v) | one SCCB transfer |
| [camera_id.ucf](camera_id.ucf) | pins, now with the camera |
| [check.py](check.py) | shows the result on the PC |

### 1. A clock for the camera

The camera does nothing without a clock, not even SCCB. A 2-bit counter divides 50 MHz by 4:

```verilog
always @(posedge clk) divider <= divider + 1;
assign cam_mclk = divider[1];      // 12.5 MHz
```

### 2. One wire, two directions

Both sides use `SDA`. If one side sent 1 and the other 0, they would fight. So nobody ever sends 1. We either pull the wire to 0 or let it go:

```verilog
assign sda = sda_out ? 1'bz : 1'b0;
```

When nobody pulls, a resistor makes the wire 1. That is what `PULLUP` in the `.ucf` file is for.

So to read a byte, we "send" eight 1s, which means letting go, and listen.

### 3. Which wires are alive?

For each wire we remember if we have seen a 0, and if we have seen a 1. Alive means both:

```verilog
seen_0 <= seen_0 | ~wires_b;
seen_1 <= seen_1 | wires_b;
wire [10:0] alive = seen_0 & seen_1;
```

One line works on all 11 wires at the same time.

### 4. A longer state machine

In part 1 there were two states. Here the register `step` goes from 0 to 6:

```
0 wait for "S"  ->  1, 2 read number  ->  3, 4 read version
      ^                                          |
      +---- 6 send 4 bytes  <-  5 watch wires <--+
```

## Exercises

1. The LEDs show the product number after a check. Which LEDs are on for `76`? Work it out, then look.
2. Setting `1C` holds the first part of the maker's number. Read it instead of the version. What do you get?
3. (Way B only) Unplug the USB cable, take out the `D3` wire, plug the cable in again and run the check.

<details>
<summary>Answers</summary>

1. `76` is `01110110` in binary, so `led[1]`, `led[2]`, `led[4]`, `led[5]` and `led[6]` are on.
2. Change `8'h0B` to `8'h1C`. According to the datasheet you get `7f`.
3. The check should say `D3: no signal`.

</details>

## If it does not work

- **`ff ff`:** the camera does not answer. Check power, `SDA`, `SCL`, `MCLK`, `RESET` and `PWDN`. `SDA` and `SCL` are easy to swap.
- **Number OK, but one wire has no signal:** that wire is loose or in the wrong place. In way A, check that the camera sits straight. Unplug the USB cable before you touch it.
- **`The board does not answer`:** the design is not on the board. Repeat step 1.
