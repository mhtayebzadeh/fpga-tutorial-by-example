**English** | [فارسی](README.fa.md)

# Camera, part 3: a real picture

The FPGA takes a picture with the camera, keeps it in its own memory, and sends it to the PC.

**You learn:** how a camera sends a picture, how to use the memory inside the FPGA, and how to make a big picture smaller.

**You need:** the board with the camera connected, exactly as in [part 2](../02-camera-id/). The check in part 2 must be OK.

## Why do we need memory?

The camera is fast and the USB chip is slow:

```
camera:    12,500,000 bytes per second
USB chip:       2,000 bytes per second
```

The camera does not wait. So we first save one picture in the FPGA, then send it slowly.

The FPGA has 64 KB of block memory. The full picture of the camera has 640 x 480 = 307,200 pixels, which does not fit, and would take 3 minutes to send. So we make it 80 x 60, just like in part 1.

```
camera --> make it smaller --> memory --> UART --> PC
           640x480 to 80x60    4800 bytes
```

## How does the camera send a picture?

It is the same order as in part 1: row by row, left to right. Three wires tell us where we are:

```
VS    _/‾\______________________________________/‾\_    a new picture
HS    ______/‾‾‾‾‾‾‾\___/‾‾‾‾‾‾‾\___/‾‾‾‾‾‾‾\_______    1 = a row is coming
PCLK  inside a row, every rise means: one byte is ready on D7 to D0
```

Every pixel is 2 bytes: first a color byte, then a **gray** byte (the brightness). We use only the gray bytes.

## The files

| File | What it does |
|---|---|
| [capture.v](capture.v) | the main module |
| [capture.ucf](capture.ucf) | pins, the same as in part 2 |
| [view.py](view.py) | shows the pictures on the PC |

## The code, step by step

### 1. When is a byte ready?

`pclk_b` is the clock of the camera now, and `pclk_c` is the same wire one tick ago. If it was 0 and is 1 now, it has just gone up:

```verilog
wire new_byte = pclk_b && !pclk_c && hs_b;
```

This works because our 50 MHz clock is 4 times faster than `PCLK`.

`VS` needs more care. Noise from the other wires can make very short false pulses on it, so we believe it only after it has been 1 for 63 ticks. In [part 4](../04-color/) you can read how we found this out.

### 2. Making the picture smaller

`column` counts the bytes from 0 to 15, again and again. That is 8 pixels. We add up their 8 gray bytes, which are in the odd columns, and divide by 8:

```verilog
wire [10:0] total = sum + d_b;
wire [7:0]  gray  = total / 8;
```

The average has less noise than a single pixel. Dividing by 8 costs nothing in a circuit: we only leave out the 3 lowest bits.

From every 8 rows we keep one:

```verilog
wire keep = done && (row == 0);
```

### 3. Memory

This is a table with 4800 places of 8 bits:

```verilog
reg [7:0] memory [0:PIXELS-1];

always @(posedge clk) begin
    if (save) memory[address] <= gray;
    pixel <= memory[address];
end
```

ISE sees that this is a memory and uses the ready-made memory blocks of the FPGA: 4 of 32.

### 4. The states

Now there are 6 states, so we give them names with `localparam`:

```
WAITING -- "S" --> FIND_TOP --> CAPTURE --> SENDING --> WAITING
        -- "W" --> GET_NUM  --> GET_VALUE ------------> WAITING
```

`FIND_TOP` waits for `VS`. Without it we would start in the middle of a picture.

### 5. Changing the camera settings from the PC

The PC sends `W`, the number of a setting, and its value. The FPGA passes them on to the camera. In `view.py`:

```python
write_setting(0x17, 0x13)
```

So you can try other settings without building the design again.

## Build and run

**In ISE:** open `ise/capture.xise` and run **Generate Programming File**. All the steps are on the [front page](../../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh camera-ov7670/03-capture
mojo-load --ram camera-ov7670/03-capture/build/capture.bin
```

Then run the viewer:

```bash
python3 camera-ov7670/03-capture/view.py
```

On Windows, give it the port of the board, for example `python view.py COM5`.

## What you should see

A new gray picture comes in every 3 seconds, row by row.

Press `t` for the test bars. The camera draws them itself, so they do not depend on light or the lens:

![Test bars from the camera](test-bars.png)

You should see 8 steps from white to black, each darker than the one before. If the order is wrong, some of the `D0` to `D7` wires are swapped. The thin line on the right edge is normal.

**Tips for a good picture:** use good light, keep the camera still, and turn the lens slowly to focus.

## Exercises

1. Turn the picture upside down. Hint: in the datasheet, look at setting `1E`, bits 4 and 5.
2. Remove the averaging: keep one gray byte of every 8 pixels. What happens to the noise?
3. Make the picture black and white, with no grays. Do it in the FPGA, not in Python.

<details>
<summary>Answers</summary>

1. In `view.py`, after the other settings, add `write_setting(0x1E, 0x37)`. Bit 5 mirrors the picture and bit 4 flips it. `07` is the normal value.
2. Save `d_b` instead of `gray`. The picture gets more noise, most of all in low light.
3. Send `(pixel > 100) ? 255 : 0` instead of `pixel`: write it in `.data( )` of `my_tx`.

</details>

## Problems we had

These really happened while we made this project.

### The first picture was only gray noise

- **What we saw:** no shapes at all, and all values near 128.
- **The reason:** we had kept the first byte of each pixel, but this camera sends the color first and the gray second. A color value near 128 means "no color".
- **The fix:** keep the second byte. In the code that was one number.
- **What we learned:** look at the numbers, not only at the picture. "Everything is near 128" was the clue.

### A black stripe on the left edge

- **What we saw:** the first 2 columns were always black.
- **The reason:** the sensor has some extra columns that get no light. With the normal settings, each row began a little too early and included them.
- **The fix:** three settings (`17`, `18` and `32`) that move the beginning and the end of a row.

### Black pictures after the test bars

- **What we saw:** the camera worked, but later every picture was completely black, while the test bars were still perfect.
- **How we found the reason:** we loaded the design again, which resets the camera, and the picture came back. So the wires and the lens were fine, and a setting was wrong. Short bars did no harm, but after about 20 seconds of bars it happened every time.
- **The reason:** the camera sets its brightness automatically. While it draws the bars, this seems to go down to zero and get stuck there.
- **The fix:** `view.py` stops the automatic brightness while the bars are on.
- **What we learned:** first find a way to make the bug happen again. Then change one thing, and compare.

## If it does not work

- **`Some bytes are missing`:** the design is not on the board, or the camera is not connected. Run the check in [part 2](../02-camera-id/).
- **The bars are fine, but the picture is black:** take off the lens cap and use more light.
- **The picture is blurry:** turn the lens.
- **Lines or dots in wrong places:** use shorter wires, above all for `PCLK` and `MCLK`, or plug the camera straight into the header (way A in [part 2](../02-camera-id/)).
