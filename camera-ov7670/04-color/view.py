# view.py - show color pictures from the camera
#
#   python3 view.py                 (Linux, board on /dev/ttyACM0)
#   python3 view.py COM5            (Windows, or another port)
#
# Keys (click on the picture first):
#   t = test bars on or off,  s = save as image.png,  q = quit
# To install the libraries: pip install pyserial numpy opencv-python

import sys
import time
import cv2
import numpy as np
import serial

WIDTH = 80
HEIGHT = 60

# Color settings of the camera: (number, value). Without them, the colors are
# almost gray. The values come from the OV7670 driver of Linux.
COLOR_SETTINGS = [
    # not explained in the datasheet, but colors are very weak without it
    (0xB0, 0x84),
    # white balance: a white wall should look white in any light
    (0x43, 0x0A), (0x44, 0xF0), (0x45, 0x34), (0x46, 0x58),
    (0x47, 0x28), (0x48, 0x3A), (0x59, 0x88), (0x5A, 0x88),
    (0x5B, 0x44), (0x5C, 0x67), (0x5D, 0x49), (0x5E, 0x0E),
    (0x6C, 0x0A), (0x6D, 0x55), (0x6E, 0x11), (0x6F, 0x9F),
    (0x6A, 0x40), (0x01, 0x40), (0x02, 0x60), (0x41, 0x38),
    # how to mix red, green and blue: bigger numbers give stronger colors
    (0x4F, 0x80), (0x50, 0x80), (0x51, 0x00), (0x52, 0x22),
    (0x53, 0x5E), (0x54, 0x80), (0x58, 0x9E), (0x3D, 0xC0),
]

# The gray picture has all pixels. The two color pictures have half the size.
gray = np.zeros((HEIGHT, WIDTH), dtype=np.uint8)
blue = np.full((HEIGHT // 2, WIDTH // 2), 128, dtype=np.uint8)   # 128 = no color
red = np.full((HEIGHT // 2, WIDTH // 2), 128, dtype=np.uint8)


def write_setting(number, value):
    # Change one setting of the camera. The numbers are in its datasheet.
    board.write(bytes([ord("W"), number, value]))
    time.sleep(0.01)


def test_bars(on):
    # Stop the automatic brightness and color while the bars are on (see part 3).
    write_setting(0x13, 0x88 if on else 0x8F)
    write_setting(0x71, 0xB5 if on else 0x35)


def read_packet():
    # Returns (row number, data). Row 60 means: end of the picture.
    # Returns None if a packet is damaged, or if nothing comes.
    while True:
        byte = board.read(1)
        if byte == b"":
            return None
        if byte == b"\xAA" and board.read(1) == b"\x55":     # start of a packet
            break

    row = board.read(1)
    if row == bytes([HEIGHT]):
        return HEIGHT, b""

    data = board.read(120)
    checksum = board.read(1)
    if len(checksum) < 1 or row[0] > HEIGHT:
        return None
    if (row[0] + sum(data)) % 256 != checksum[0]:
        return None
    return row[0], data


def store_row(row, data):
    # The bytes are: gray, color, gray,  gray, color, gray, ...
    groups = np.frombuffer(data, dtype=np.uint8).reshape(40, 3)
    gray[row, 0::2] = groups[:, 0]
    gray[row, 1::2] = groups[:, 2]
    if row % 2 == 0:
        red[row // 2] = groups[:, 1]
    else:
        blue[row // 2] = groups[:, 1]


def make_color_picture():
    size = (WIDTH, HEIGHT)
    parts = [gray, cv2.resize(red, size), cv2.resize(blue, size)]
    return cv2.cvtColor(cv2.merge(parts), cv2.COLOR_YCrCb2BGR)


port = sys.argv[1] if len(sys.argv) > 1 else "/dev/ttyACM0"
board = serial.Serial(port, timeout=1)

# If the board is still sending an old picture, throw it away.
while board.read(100):
    pass

# Where a row begins and ends (see part 3).
write_setting(0x17, 0x13)
write_setting(0x18, 0x01)
write_setting(0x32, 0xB6)

for number, value in COLOR_SETTINGS:
    write_setting(number, value)

bars = False
test_bars(bars)
time.sleep(2)                         # let the camera adjust to the light

command = b"F"                        # the first picture: all rows
running = True

while running:
    start = time.time()
    rows = 0
    lost = 0
    board.write(command)
    command = b"S"                    # after that: only what has changed

    while running:
        packet = read_packet()
        if packet is None:
            lost += 1
            if board.in_waiting == 0:
                break                 # nothing more comes: ask again
            continue

        row, data = packet
        if row == HEIGHT:
            break                     # end of the picture
        store_row(row, data)
        rows += 1

        big = cv2.resize(make_color_picture(), None, fx=8, fy=8,
                         interpolation=cv2.INTER_NEAREST)
        cv2.imshow("Mojo camera", big)

        key = cv2.waitKey(1)
        if key == ord("s"):
            cv2.imwrite("image.png", big)
            print("saved image.png")
        if key == ord("t"):
            bars = not bars
            test_bars(bars)
        if key == ord("q"):
            running = False

    print("rows:", rows, " lost:", lost, " time:", round(time.time() - start, 1), "s")

board.close()
cv2.destroyAllWindows()
