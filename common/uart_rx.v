// uart_rx.v - receives one byte from the PC, bit by bit
//
// It waits for the start bit (0), then reads each bit in its middle,
// where the line is stable.

module uart_rx #(
    parameter CLKS_PER_BIT = 100    // 50 MHz / 500,000 bits per second
)(
    input  wire       clk,
    input  wire       rx,           // the serial line
    output reg  [7:0] data  = 0,    // the received byte
    output reg        valid = 0     // 1 for one tick when "data" is complete
);

    // "rx" comes from another chip, with its own clock.
    // Two registers in a row make it safe to use here.
    reg rx_a = 1;
    reg line = 1;

    reg       busy  = 0;
    reg [3:0] bit_n = 0;            // 0 = start, 1 to 8 = data, 9 = stop
    reg [7:0] timer = 0;

    always @(posedge clk) begin
        rx_a  <= rx;
        line  <= rx_a;
        valid <= 0;                 // stays 0, unless changed below

        if (!busy) begin
            if (line == 0) begin                 // a start bit begins
                busy  <= 1;
                bit_n <= 0;
                timer <= CLKS_PER_BIT / 2;       // go to the middle of it
            end
        end else if (timer != 0) begin
            timer <= timer - 1;                  // wait
        end else begin
            timer <= CLKS_PER_BIT - 1;           // next stop: one bit later
            bit_n <= bit_n + 1;

            if (bit_n == 0) begin
                if (line == 1) busy <= 0;        // just noise, not a start bit
            end else if (bit_n <= 8) begin
                data <= {line, data[7:1]};       // lowest bit arrives first
            end else begin
                busy  <= 0;
                valid <= line;                   // a good stop bit is 1
            end
        end
    end

endmodule
