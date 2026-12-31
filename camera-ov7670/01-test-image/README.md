**English** | [فارسی](README.fa.md)

# Camera, part 1: test image

Before we connect the camera, the FPGA draws a picture itself and sends it to the PC.

Why? If the real camera picture looks wrong later, we already know that the serial link and the PC program are fine.

**You learn:** what a picture is made of, how to go through it with two counters, and how to send data at a safe speed.

**You need:** the board, a USB cable, and Python. The camera is **not** connected yet. Do [Serial hello](../../uart-hello/) first.

## What is a picture?

A picture is a table of numbers. Ours has 80 columns and 60 rows. Each number is one pixel: 0 is black, 255 is white, and the numbers between are grays.

```
80 x 60 = 4800 pixels = 4800 bytes
```

We send the pixels in the order you read a page: left to right, then the next row.

```
        x = 0  1  2 ...        79
y = 0       -> -> -> -> -> -> ->
y = 1       -> -> -> -> -> -> ->
 ...
y = 59      -> -> -> -> -> -> ->
```

## Ask and answer

How does the PC know where a picture begins? It asks for it:

```
PC    -- "S" -->  FPGA
PC  <-- 4800 bytes --  FPGA
```

The first byte after the question is always the top left pixel.

## Why so small and slow?

The USB chip on the board passes only about 2,000 bytes per second to the PC (measured on a Mojo Plus). So we send one byte every 0.6 ms:

```
30,000 ticks / 50,000,000 = 0.6 ms   ->  about 1,670 bytes per second
4800 bytes x 0.6 ms = 2.9 seconds for one picture
```

A picture of 160 x 120 pixels would take about 12 seconds.

> **Do not make it much faster.** When we sent bytes without a pause, most of them were lost. After a while the USB chip hung, and we had to unplug the board.

## The files

| File | What it does |
|---|---|
| [test_image.v](test_image.v) | makes the picture and sends it |
| [test_image.ucf](test_image.ucf) | pins, the same as in Serial hello |
| [view.py](view.py) | shows the picture on the PC |

The serial modules come from [common](../../common/).

## The code, step by step

### 1. Where are we in the picture?

Two registers remember the place of the current pixel:

```verilog
reg [6:0] x = 0;        // column: 0 to 79
reg [5:0] y = 0;        // row:    0 to 59
```

After each pixel `x` goes up by one. At the end of a row it goes back to 0 and `y` goes up. These are two loops, one inside the other, made with counters.

### 2. Which color?

```verilog
wire border = (x == 0) || (x == WIDTH - 1) || (y == 0) || (y == HEIGHT - 1);
assign pixel = border ? 255 : ((x + y) * 2 + images * 8);
```

The picture is not stored anywhere. The color is calculated from `x` and `y` at the moment we need it.

- The white **frame** shows that no pixel is lost. If one were missing, the frame would be broken.
- The **stripes** move in every picture, so you can see that a new one has arrived.

`pixel` has 8 bits, so after 255 it starts again from 0. That makes the sharp edge between white and black.

### 3. The speed

After each pixel, `timer` counts down from 29,999. The next pixel is sent when it reaches 0:

```verilog
assign send = sending && (timer == 0);
```

### 4. Two states

The circuit is always in one of two states, and the register `sending` remembers which one:

```
              receives "S"
   waiting  ---------------->  sending
      ^                           |
      +---------------------------+
             last pixel sent
```

This is called a **state machine**. We will use it in almost every project.

### 5. The PC side

`view.py` sends `S`, reads the picture row by row, and updates the window after each row.

## Build and run

**In ISE:** open `ise/test_image.xise` and run **Generate Programming File**. All the steps are on the [front page](../../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh camera-ov7670/01-test-image
mojo-load --ram camera-ov7670/01-test-image/build/test_image.bin
```

Then run the viewer:

```bash
python3 camera-ov7670/01-test-image/view.py
```

On Windows, give it the port of the board, for example `python view.py COM5`.

If a library is missing: `pip install pyserial numpy opencv-python`

## What you should see

This picture really came from the board:

![Test image from the board](result.png)

- A new picture comes down row by row every 3 seconds, and the stripes move.
- The LEDs count the pictures in binary.
- Press `q` to quit, or `s` to save the picture. Click on the window first.

## Exercises

1. Make the stripes horizontal.
2. Draw a chessboard with squares of 8 x 8 pixels. Hint: `x[3]` changes every 8 pixels.
3. Put a white square in the middle of the picture.

<details>
<summary>Answers</summary>

1. Use only `y`: `(y * 4 + images * 8)`
2. `assign pixel = (x[3] ^ y[3]) ? 255 : 0;` The sign `^` is XOR: true when the two bits are different.
3. Add a wire:

```verilog
wire square = (x >= 30) && (x < 50) && (y >= 20) && (y < 40);
assign pixel = (border || square) ? 255 : ((x + y) * 2 + images * 8);
```

</details>

## Problems we had

These really happened while we made this project.

### Perfect in simulation, broken on the board

- **What we saw:** in the simulation every pixel was correct. On the board, only about 900 of 19,200 bytes arrived. (The first version was 160 x 120 pixels, with no pause between the bytes.)
- **How we found the reason:** we made a small design that only sends the numbers 0, 1, 2, ... and tried different speeds. The first 130 or so bytes were always fine. After that, most numbers were missing, and about 2,000 bytes per second got through at every speed. So a small buffer in the USB chip was filling up.
- **The fix:** a pause after every byte, and a smaller picture.
- **What we learned:** a simulation tests only what you put in it. We had simulated the FPGA, but not the USB chip.

### The board stopped answering

- **What we saw:** after several of these fast tests, even the loader got no answer.
- **The reason:** too much data had made the USB chip hang. The FPGA was fine.
- **The fix:** unplug the cable and plug it in again. After that we tested from slow to fast, not from fast to slow.

## If it does not work

- **`Some bytes are missing`:** the design is not on the board, or you made it too fast. Load it again.
- **The loader gets no answer from the board:** the USB chip has hung. Unplug the board and plug it in again.
- **`Device or resource busy`:** another program is using the port, for example `hello.py`. Close it.
