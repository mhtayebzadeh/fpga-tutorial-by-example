# view.py - ask the board for pictures and show them in a window
#
#   python3 view.py                 (Linux, board on /dev/ttyACM0)
#   python3 view.py COM5            (Windows, or another port)
#
# Keys (click on the picture first): q = quit, s = save as image.png
# To install the libraries: pip install pyserial numpy opencv-python

import sys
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


image = np.zeros((HEIGHT, WIDTH), dtype=np.uint8)   # start with a black picture
running = True
wait_until_quiet()

while running:
    board.write(b"S")                               # ask for a picture

    for y in range(HEIGHT):
        row = board.read(WIDTH)                     # one byte for every pixel
        if len(row) < WIDTH:
            print("Some bytes are missing. Trying again...")
            wait_until_quiet()
            break
        image[y] = np.frombuffer(row, dtype=np.uint8)

        # Show the picture 8 times bigger. It is updated row by row.
        big = cv2.resize(image, None, fx=8, fy=8, interpolation=cv2.INTER_NEAREST)
        cv2.imshow("Mojo", big)

        key = cv2.waitKey(1)
        if key == ord("s"):
            cv2.imwrite("image.png", image)
            print("saved image.png")
        if key == ord("q"):
            running = False
            break

board.close()
cv2.destroyAllWindows()
