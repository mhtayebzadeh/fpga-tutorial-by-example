// uart_hello.v - the board says "Hello!" every second,
//                and the LEDs show the last byte sent by the PC

module uart_hello (
    input  wire       clk,       // 50 MHz clock
    input  wire       cclk,      // 1 when the USB chip is ready
    input  wire       avr_tx,    // serial line: PC -> FPGA
    output wire       avr_rx,    // serial line: FPGA -> PC
    output reg  [7:0] led = 0
);

    wire ready;
    mojo_ready my_ready (.clk(clk), .cclk(cclk), .ready(ready));

    // ---------- PC -> FPGA: show the received byte on the LEDs ----------

    wire [7:0] rx_data;
    wire       rx_valid;
    uart_rx my_rx (.clk(clk), .rx(avr_tx), .data(rx_data), .valid(rx_valid));

    always @(posedge clk)
        if (ready && rx_valid)
            led <= rx_data;

    // ---------- FPGA -> PC: send the message every second ----------

    // The message: which letter is at each position?
    reg [3:0] position = 8;      // 0 to 7 = sending, 8 = finished
    reg [7:0] letter;
    always @(*)
        case (position)
            0:       letter = "H";
            1:       letter = "e";
            2:       letter = "l";
            3:       letter = "l";
            4:       letter = "o";
            5:       letter = "!";
            6:       letter = 8'd13;   // these two mean "new line"
            default: letter = 8'd10;
        endcase

    wire tx, tx_busy;
    wire send = ready && !tx_busy && (position != 8);
    uart_tx my_tx (.clk(clk), .start(send), .data(letter), .busy(tx_busy), .tx(tx));

    reg [25:0] timer = 0;
    always @(posedge clk) begin
        if (timer == 50_000_000 - 1) begin
            timer    <= 0;             // one second passed:
            position <= 0;             // start the message again
        end else begin
            timer <= timer + 1;
            if (send)
                position <= position + 1;
        end
    end

    // Until the USB chip is ready, leave this pin disconnected (z).
    assign avr_rx = ready ? tx : 1'bz;

endmodule
