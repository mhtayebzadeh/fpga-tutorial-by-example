**English** | [فارسی](README.fa.md)

# Serial hello

The board says `Hello!` to the PC every second, and you control its LEDs from the PC.

**You learn:** serial communication (UART), building a design from smaller modules, and talking to the board from Python.

**You need:** the board, a USB cable, and Python with `pyserial`. Do [Blink](../blink/) first.

## What is serial?

We want to send one byte (8 bits) over **one wire**. So we send the bits one after another. This is called UART.

The wire rests at 1. This is how the letter `H` (binary `01001000`) is sent:

```
rest   start   d0  d1  d2  d3  d4  d5  d6  d7   stop   rest
  1      0      0   0   0   1   0   0   1   0     1      1
```

- The **start bit** (0) says: a byte is coming.
- Then come 8 data bits, the lowest bit first.
- The **stop bit** (1) says: the byte is finished.

There is no clock wire. Both sides must agree on the speed. Here it is 500,000 bits per second, so one bit takes:

```
50,000,000 / 500,000 = 100 clock ticks
```

One byte is 10 bits, so this wire can carry at most 50,000 bytes per second.

## The path to the PC

The FPGA is not connected to USB directly. A second chip on the board passes the bytes on:

```
FPGA  --avr_rx-->  USB chip  --USB-->  PC
FPGA  <--avr_tx--  USB chip  <--USB--  PC
```

**The USB chip is much slower than the wire.** On a Mojo Plus we measured only about 2,000 bytes per second from the FPGA to the PC. If you send faster for a long time, bytes are lost, and the USB chip can even hang until you unplug the board. Our short message is no problem.

The names are from the USB chip's side: `avr_rx` is what **it receives**, so for the FPGA it is an output.

## The files

| File | What it does |
|---|---|
| [uart_hello.v](uart_hello.v) | the main module: connects the others together |
| [uart_tx.v](../common/uart_tx.v) | sends one byte |
| [uart_rx.v](../common/uart_rx.v) | receives one byte |
| [mojo_ready.v](../common/mojo_ready.v) | tells when the USB chip is ready |
| [uart_hello.ucf](uart_hello.ucf) | pins |
| [hello.py](hello.py) | the program for the PC |

The files in `common` will be used again in later projects.

## The code, step by step

### 1. Using a module inside another module

```verilog
uart_tx my_tx (.clk(clk), .start(send), .data(letter), .busy(tx_busy), .tx(tx));
```

This is not a function call. It puts one `uart_tx` circuit inside our circuit and connects its pins. `.data(letter)` means: connect its pin `data` to our wire `letter`.

### 2. Sending a byte

`uart_tx` puts all 10 bits in one register and shows the lowest one on the wire:

```verilog
shift <= {1'b1, data, 1'b0};      // stop, data, start
```

The braces `{ }` join bits together. Every 100 ticks the bits move one place, so the next bit goes out:

```verilog
shift <= {1'b1, shift[9:1]};
```

### 3. Receiving a byte

`uart_rx` waits for the wire to become 0. Then it waits half a bit, so that it reads every bit **in the middle**, where the value is stable.

### 4. The message

`position` says which letter is next. The `case` block is a small table that gives that letter:

```verilog
case (position)
    0:       letter = "H";
    1:       letter = "e";
```

This block uses `always @(*)`: it has no clock and no memory, only logic. Here we use `=` instead of `<=`.

A letter is sent when all of these are true:

```verilog
wire send = ready && !tx_busy && (position != 8);
```

`position` goes back to 0 every second, and the message starts again.

### 5. Waiting for the USB chip

The USB chip uses some of these pins while it loads our design. So we leave our output disconnected until it is ready:

```verilog
assign avr_rx = ready ? tx : 1'bz;
```

`a ? b : c` means: if `a` is true then `b`, otherwise `c`. The value `z` means "not connected".

## Build and run

**In ISE:** open `ise/uart_hello.xise` and run **Generate Programming File**. All the steps are on the [front page](../README.md).

**On the Linux command line,** from the main folder of the repository:

```bash
./build.sh uart-hello
mojo-load --ram uart-hello/build/uart_hello.bin
```

Then run the PC program:

```bash
python3 uart-hello/hello.py
```

On Windows, give it the port of the board, for example `python hello.py COM5`.

If Python cannot find `serial`, install it with `pip install pyserial`.

## What you should see

```
Listening to the board...
  board says: Hello!
  board says: Hello!
  board says: Hello!
Type a number from 0 to 255 for the LEDs, or q to quit.
LEDs = 5
  in binary: 00000101
```

After you type 5, `led[0]` and `led[2]` turn on. Try 255, 0 and 170.

## Exercises

1. Change the message to `Salam!`.
2. Send the message twice per second.
3. Make the board send the received byte in place of the letter `H`. Then type 65 in the program. What will the message be?

<details>
<summary>Answers</summary>

1. Change the letters in the `case` block. `Salam!` has 6 letters, just like `Hello!`, so nothing else changes.
2. Write `25_000_000 - 1` instead of `50_000_000 - 1`.
3. Write `0: letter = led;`. The number 65 is the letter `A`, so the board sends `Aello!`. To see it, close `hello.py` and run it again.

</details>

## If it does not work

- **`could not open port`:** check the USB cable and the port name. On Linux run `ls /dev/ttyACM*`.
- **`Device or resource busy`:** another program is using the port. Close it.
- **Empty messages:** the design is not on the board. With `--ram` it is lost when the power is off, so load it again.
- **ISE warnings about "truncated":** these are normal here. `timer + 1` is one bit bigger than `timer`, and ISE says it drops the extra bit.
