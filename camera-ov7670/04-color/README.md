**English** | [فارسی](README.fa.md)

# Camera, part 4: color, and sending less

Color pictures from the camera. To save time, the FPGA sends only the rows that have changed.

**You learn:** how color is stored, how to send data in packets with a checksum, and how to be faster without a faster cable.

**You need:** the same setup as in [part 3](../03-capture/). Do part 3 first.

## How is color stored?

You may know red, green and blue. This camera uses another way:

- one **gray** value: how bright is it?
- two **color** values: how blue is it, and how red is it? 128 means "no color".

Our eyes see brightness much better than color. So we can keep the color at half the size, and nobody notices. JPEG and video do the same.

```
gray:  80 x 60 = 4800 bytes
blue:  40 x 30 = 1200 bytes
red:   40 x 30 = 1200 bytes
                 7200 bytes   (instead of 80 x 60 x 3 = 14,400)
```

## How can it be faster?

The USB chip passes only about 2,000 bytes per second, and no setting on the PC changes that. So we cannot send faster, but we can **send less**:

| | Rows sent | Time |
|---|---|---|
| Everything has changed | 60 | 4.1 s |
| Nothing has changed | 8 | 0.6 s |

(Measured on a Mojo Plus.)

## Packets

Every row travels alone, in its own packet:

```
AA 55   row number   120 bytes of data   checksum
```

- **`AA 55`** marks the start of a packet.
- **The row number** says where the data belongs. So we can leave out rows.
- **The checksum** is the sum of the row number and the data. The PC adds them up too. If the results differ, the packet is damaged and is thrown away.

When one packet is lost, only one or two rows stay old for a moment. The rest of the picture is fine.

## The files

| File | What it does |
|---|---|
| [color.v](color.v) | the main module |
| [color.ucf](color.ucf) | pins, the same as in part 3 |
| [view.py](view.py) | puts the rows together and shows the picture |

## The code, step by step

### 1. Color bytes

The camera sends 2 bytes per pixel, in this order:

```
red, gray, blue, gray,  red, gray, blue, gray, ...
```

In even rows we keep red, in odd rows we keep blue:

```verilog
wire is_color = !column[0] && (column[1] == small_row[0]);
```

Every 16 pixels of the camera become 3 bytes: gray, color, gray.

### 2. Has this row changed?

Before a new value replaces the old one in the memory, we compare them:

```verilog
wire [7:0] difference = (value > stored) ? value - stored : stored - value;

if (difference > LIMIT)
    changed[small_row] <= 1;
```

`changed` has one bit for every row. Small differences are only noise, so there is a `LIMIT`.

### 3. Which rows do we send?

```verilog
if (send_row == ROWS || full || changed[send_row] || its_turn)
```

`its_turn` is true once in 8 pictures for every row. So every row is repeated now and then, even without a change. This repairs lost rows, and small changes that stayed under the limit.

### 4. Building a packet

`place` counts from 0 to 123 and chooses the byte:

```verilog
if      (place == 0) packet = 8'hAA;
else if (place == 1) packet = 8'h55;
else if (place == 2) packet = send_row;
else if (data_part)  packet = stored;
else                 packet = checksum;
```

### 5. The states

```
WAITING -> FIND_TOP -> CAPTURE -> CHOOSE -> SENDING
   ^                                ^          |
   |                                +-- next --+
   +------------ after the last row -----------+
```

### 6. Color settings

With its normal settings the camera gives very weak colors. So `view.py` first writes a list of settings:

- **`B0`**: not explained in the datasheet, but it brings the colors back.
- **White balance**: a white wall should look white in any light.
- **Color mix** (`4F` to `54`): bigger numbers give stronger colors.

The values come from the [OV7670 driver of Linux](https://github.com/torvalds/linux/blob/master/drivers/media/i2c/ov7670.c). We do not need to build the design again to change them.

## Build and run

**In ISE:** open `ise/color.xise` and run **Generate Programming File**. All the steps are on the [front page](../../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh camera-ov7670/04-color
mojo-load --ram camera-ov7670/04-color/build/color.bin
```

Then run the viewer:

```bash
python3 camera-ov7670/04-color/view.py
```

On Windows, give it the port of the board, for example `python view.py COM5`.

## What you should see

Color pictures. In the terminal you see how many rows were sent and how long it took. Move something in front of the camera and watch the number of rows.

Press `t` for the test bars. The order must be white, yellow, cyan, green, magenta, red, blue, black:

![Color bars from the camera](test-bars.png)

The thin line on the right edge is normal, as in part 3.

## Exercises

1. Set `LIMIT` to 5, then to 60. What happens to the number of rows, and to the picture?
2. Make a gray picture in `view.py`, without changing the FPGA.
3. Break it on purpose: in `view.py`, throw away every 10th packet. How does the picture look?

4. Make the colors stronger: use numbers about 1.5 times as big for `4F`, `50` and `52` to `54`.

<details>
<summary>Answers</summary>

1. With 5, noise counts as a change, so more rows are sent. With 60, weak changes are missed, and the picture has old rows until it is their turn.
2. In `store_row`, do not store the color. `red` and `blue` stay at 128, which means no color.
3. The lost rows show the old picture for a while and are then repaired.

4. For example `(0x4F, 0xC0), (0x50, 0xC0), (0x52, 0x33), (0x53, 0x8D), (0x54, 0xC0)`. If you go too far, the colors look like a cartoon.

</details>

## Problems we had

These really happened while we made this project.

### Yellow was cyan, and red was blue

- **What we saw:** the first color picture of a gray floor looked fine. But in the test bars, the second bar was cyan, and it should be yellow.
- **The reason:** we thought the camera sends blue first. It sends red first.
- **The fix:** swap the two in `view.py`.
- **What we learned:** test with something you know. A gray floor looks right even when the colors are swapped.

### The colors were almost gray

- **What we saw:** the test bars were perfect, but in real pictures everything was nearly gray.
- **How we found the reason:** the bars proved that the way from the camera to the PC was fine. So the camera itself gave weak colors. We added settings in small groups and took a picture of the same place after each one.
- **The fix:** the list `COLOR_SETTINGS` in `view.py`.

### The test bars broke, after we moved the camera

- **What we saw:** wrong colors and mixed rows in the test bars. Real pictures were fine. The same design had worked before.
- **How we found the reason:** first we looked at the raw bytes: correct. Then we recorded the row counter. In real pictures it always counted 480 rows. With the bars, it went back to 0 after every row.
- **The reason:** short false pulses on `VS`. The bars make many data wires change at the same moment, and this probably disturbs the `VS` wire next to them.
- **The fix:** believe `VS` only after it has been 1 for 63 ticks. A real pulse is thousands of ticks long. We changed part 3 in the same way.
- **What we learned:** a wire is not perfect. And when you do not know where the error is, look at one point after another, from the start to the end.

### The USB chip hung again

- **What we saw:** the loader got no answer, the same as in part 1.
- **The reason:** we wanted to know if a PC setting makes the USB chip faster, and sent it too much data in many short tests. Short tests were still too much.
- **The fix:** unplug the cable and plug it in again. And accept the limit: the answer was to send less.

## If it does not work

- **Many lost packets:** make `TICKS_PER_BYTE` bigger, for example 30,000.
- **The colors look wrong, but the bars are right:** use more light, and wait a few seconds. The camera adjusts its colors automatically.
- **No picture at all:** run the check in [part 2](../02-camera-id/).
