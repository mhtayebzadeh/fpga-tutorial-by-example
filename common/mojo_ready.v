// mojo_ready.v - tells when the USB chip on the board is ready to talk
//
// The USB chip first loads our design into the FPGA. When it is finished, it
// keeps the "cclk" pin at 1. We wait until the pin has been 1 for 512 ticks.

module mojo_ready (
    input  wire clk,
    input  wire cclk,
    output wire ready
);

    reg       cclk_a = 0;       // two registers: cclk comes from another chip
    reg       cclk_b = 0;
    reg [9:0] count  = 0;

    always @(posedge clk) begin
        cclk_a <= cclk;
        cclk_b <= cclk_a;

        if (cclk_b == 0)
            count <= 0;
        else if (!ready)
            count <= count + 1;
    end

    assign ready = count[9];    // becomes 1 when count reaches 512

endmodule
