# view.py - take pictures with the camera and show them in a window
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

port = sys.argv[1] if len(sys.argv) > 1 else "/dev/ttyACM0"
board = serial.Serial(port, timeout=1)


def wait_until_quiet():
    # If the board is still sending an old picture, throw it away.
    while board.read(100):
        pass


def write_setting(number, value):
    # Change one setting of the camera. The numbers are in its datasheet.
    board.write(bytes([ord("W"), number, value]))
    time.sleep(0.01)


def test_bars(on):
    # Setting 0x13: stop the automatic brightness while the bars are on.
    # Otherwise the camera gets confused, and the next pictures are black.
    write_setting(0x13, 0x88 if on else 0x8F)
    # Bit 7 of setting 0x71: the camera draws bars instead of a picture.
    write_setting(0x71, 0xB5 if on else 0x35)


wait_until_quiet()

# Where a row begins and ends. Without this, the left edge is black.
write_setting(0x17, 0x13)
write_setting(0x18, 0x01)
write_setting(0x32, 0xB6)

image = np.zeros((HEIGHT, WIDTH), dtype=np.uint8)   # start with a black picture
bars = False
test_bars(bars)
time.sleep(0.5)                                     # let the camera get ready
running = True

while running:
    board.write(b"S")                               # take a picture
    new_bars = bars

    for y in range(HEIGHT):
        row = board.read(WIDTH)                     # one byte for every pixel
        if len(row) < WIDTH:
            print("Some bytes are missing. Trying again...")
            wait_until_quiet()
            break
        image[y] = np.frombuffer(row, dtype=np.uint8)

        # Show the picture 8 times bigger. It is updated row by row.
        big = cv2.resize(image, None, fx=8, fy=8, interpolation=cv2.INTER_NEAREST)
        cv2.imshow("Mojo camera", big)

        key = cv2.waitKey(1)
        if key == ord("s"):
            cv2.imwrite("image.png", image)
            print("saved image.png")
        if key == ord("t"):
            new_bars = not new_bars
            print("test bars:", new_bars, "(from the next picture)")
        if key == ord("q"):
            running = False
            break

    # The board listens to settings only between two pictures.
    if running and new_bars != bars:
        bars = new_bars
        test_bars(bars)
        time.sleep(0.2)

board.close()
cv2.destroyAllWindows()
