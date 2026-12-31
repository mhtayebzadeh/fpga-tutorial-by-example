// test_image.v - makes a test picture and sends it to the PC
//
// The PC sends the letter "S". The board answers with one picture:
// 80 x 60 pixels, one byte per pixel (0 = black, 255 = white).

module test_image (
    input  wire       clk,       // 50 MHz clock
    input  wire       cclk,      // 1 when the USB chip is ready
    input  wire       avr_tx,    // serial line: PC -> FPGA
    output wire       avr_rx,    // serial line: FPGA -> PC
    output wire [7:0] led
);

    localparam WIDTH  = 80;
    localparam HEIGHT = 60;

    // The USB chip on the board is slow: about 2000 bytes per second.
    // So we send one pixel every 30,000 ticks (0.6 ms), to be safe.
    localparam TICKS_PER_PIXEL = 30_000;

    // ---------- serial link (the same modules as in uart-hello) ----------

    wire       ready;
    wire [7:0] rx_data;
    wire       rx_valid;
    wire       tx;
    wire       send;
    wire [7:0] pixel;

    mojo_ready my_ready (.clk(clk), .cclk(cclk), .ready(ready));
    uart_rx    my_rx    (.clk(clk), .rx(avr_tx), .data(rx_data), .valid(rx_valid));
    uart_tx    my_tx    (.clk(clk), .start(send), .data(pixel), .busy(), .tx(tx));

    assign avr_rx = ready ? tx : 1'bz;

    // ---------- the picture: a color for every x and y ----------

    reg [6:0] x      = 0;        // column: 0 to 79
    reg [5:0] y      = 0;        // row:    0 to 59
    reg [7:0] images = 0;        // how many pictures we have sent

    wire border = (x == 0) || (x == WIDTH - 1) || (y == 0) || (y == HEIGHT - 1);

    // A white frame. Inside it, diagonal stripes that move in every picture.
    assign pixel = border ? 255 : ((x + y) * 2 + images * 8);

    // ---------- send the pixels one by one ----------

    reg        sending = 0;
    reg [14:0] timer   = 0;
    assign send = sending && (timer == 0);

    always @(posedge clk) begin
        // after each pixel, count down before the next one
        if (send)
            timer <= TICKS_PER_PIXEL - 1;
        else if (timer != 0)
            timer <= timer - 1;

        if (!sending) begin
            // wait for the letter "S" from the PC
            if (ready && rx_valid && rx_data == "S")
                sending <= 1;
        end else if (send) begin
            // this pixel is on its way: go to the next one
            if (x < WIDTH - 1) begin
                x <= x + 1;
            end else begin
                x <= 0;                      // end of the row
                if (y < HEIGHT - 1) begin
                    y <= y + 1;
                end else begin
                    y       <= 0;            // end of the picture
                    sending <= 0;
                    images  <= images + 1;
                end
            end
        end
    end

    assign led = images;         // the LEDs count the pictures

endmodule
