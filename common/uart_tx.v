// uart_tx.v - sends one byte to the PC, bit by bit
//
// The line rests at 1. One byte is 10 bits:
//   start bit (0), 8 data bits (lowest bit first), stop bit (1)

module uart_tx #(
    parameter CLKS_PER_BIT = 100    // 50 MHz / 500,000 bits per second
)(
    input  wire       clk,
    input  wire       start,        // 1 for one tick: send "data" now
    input  wire [7:0] data,
    output wire       busy,         // 1 while sending
    output wire       tx            // the serial line
);

    reg [9:0] shift     = 10'b1111111111;  // the bits waiting to go out
    reg [3:0] bits_left = 0;
    reg [7:0] timer     = 0;

    assign tx   = shift[0];                // the lowest bit is on the line
    assign busy = (bits_left != 0);

    always @(posedge clk) begin
        if (!busy) begin
            if (start) begin
                shift     <= {1'b1, data, 1'b0};  // stop, data, start
                bits_left <= 10;
                timer     <= 0;
            end
        end else if (timer < CLKS_PER_BIT - 1) begin
            timer <= timer + 1;                   // keep this bit on the line
        end else begin
            timer     <= 0;
            shift     <= {1'b1, shift[9:1]};      // move to the next bit
            bits_left <= bits_left - 1;
        end
    end

endmodule
