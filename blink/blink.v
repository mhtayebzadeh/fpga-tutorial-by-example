// blink.v - count on the 8 LEDs of the Mojo V3 / Mojo Plus board

module blink (
    input  wire       clk,     // 50 MHz clock: 50 million ticks per second
    input  wire       rst_n,   // RESET button: 0 = pressed, 1 = not pressed
    output wire [7:0] led      // 8 LEDs: 1 = on, 0 = off
);

    // A register is memory made of flip-flops. This one holds a 32-bit number.
    reg [31:0] counter = 0;

    // This block runs on every clock tick.
    always @(posedge clk) begin
        if (rst_n == 0)
            counter <= 0;            // button pressed: start again from 0
        else
            counter <= counter + 1;  // otherwise: count up by 1
    end

    // The low bits change too fast to see, so show the top 8 bits.
    // "assign" is just a wire: the LEDs always follow the counter.
    assign led = counter[31:24];

endmodule
