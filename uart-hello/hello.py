# hello.py - read messages from the board and control its LEDs
#
#   python3 hello.py                 (Linux, board on /dev/ttyACM0)
#   python3 hello.py COM5            (Windows, or another port)

import sys
import serial   # to install it: pip install pyserial

port = sys.argv[1] if len(sys.argv) > 1 else "/dev/ttyACM0"
board = serial.Serial(port, timeout=3)

# Part 1: listen. Every second the board sends "Hello!"
print("Listening to the board...")
board.reset_input_buffer()      # forget old messages
for i in range(3):
    line = board.readline()
    print("  board says:", line.decode(errors="replace").strip())

# Part 2: talk. The LEDs show the number we send, in binary.
print("Type a number from 0 to 255 for the LEDs, or q to quit.")
while True:
    text = input("LEDs = ")
    if text == "q":
        break
    if text.isdecimal() and int(text) <= 255:
        number = int(text)
        board.write(bytes([number]))
        print("  in binary:", format(number, "08b"))
    else:
        print("  please type a number from 0 to 255")

board.close()
