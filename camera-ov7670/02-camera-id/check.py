# check.py - is the camera connected correctly?
#
#   python3 check.py                 (Linux, board on /dev/ttyACM0)
#   python3 check.py COM5            (Windows, or another port)

import sys
import serial   # to install it: pip install pyserial

port = sys.argv[1] if len(sys.argv) > 1 else "/dev/ttyACM0"
board = serial.Serial(port, timeout=2)
board.reset_input_buffer()
board.write(b"S")
answer = board.read(4)
board.close()

if len(answer) < 4:
    print("The board does not answer. Is the design loaded?")
    sys.exit(1)

product, version, control, data = answer

print("Camera number:", format(product, "02x"), format(version, "02x"))
if product == 0x76:
    print("  OK, this is an OV7670")
else:
    print("  WRONG, it should be 76 73")
    print("  check: 3V3, GND, SDA, SCL, MCLK, RESET, PWDN")

# Each bit of "control" and "data" belongs to one wire.
wires = [("PCLK", control >> 2), ("HS", control >> 1), ("VS", control)]
for i in range(8):
    wires.append(("D" + str(i), data >> i))

print("Wires from the camera:")
for name, value in wires:
    if value & 1:
        print("  " + name + ": OK")
    else:
        print("  " + name + ": no signal, check this wire")
