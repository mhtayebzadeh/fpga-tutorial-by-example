// sccb.v - talks to the settings of the camera (SCCB is almost the same as I2C)
//
// Two wires:  scl = clock,  sda = data (used in both directions)
// One transfer is:  start, 2 or 3 bytes, stop.
// After every byte there is a 9th bit, where the other side may answer.
//
// sda is only ever pulled to 0 or let go. When nobody pulls it down, a
// resistor makes it 1. So to READ a byte we "send" 8'hFF (let go) and listen.

module sccb (
    input  wire       clk,         // 50 MHz
    input  wire       start,       // 1 for one tick: begin a transfer
    input  wire       three,       // 1 = send 3 bytes, 0 = send 2 bytes
    input  wire [7:0] byte1,
    input  wire [7:0] byte2,
    input  wire [7:0] byte3,
    output wire [7:0] received,    // what we heard during byte 2
    output reg        busy = 0,
    output reg        scl  = 1,
    inout  wire       sda
);

    // Every bit has 4 quarters of 125 ticks: 100,000 bits per second.
    localparam TICKS = 125;

    reg [6:0]  timer   = 0;
    reg [1:0]  quarter = 0;
    reg [4:0]  slot    = 0;        // 0 = start, then the bits, then stop
    reg [4:0]  last    = 0;        // the slot number of "stop"
    reg [26:0] shift   = 0;        // bits go out on the left, come in on the right
    reg        sda_out = 1;

    assign sda      = sda_out ? 1'bz : 1'b0;
    assign received = shift[8:1];

    // sda comes from another chip: pass it through two registers
    reg sda_a = 1;
    reg sda_b = 1;
    always @(posedge clk) begin
        sda_a <= sda;
        sda_b <= sda_a;
    end

    // The shape of the two wires in each quarter
    always @(posedge clk) begin
        if (!busy) begin
            scl     <= 1;
            sda_out <= 1;
        end else if (slot == 0) begin          // start: sda falls while scl is 1
            scl     <= (quarter != 3);
            sda_out <= (quarter == 0);
        end else if (slot == last) begin       // stop: sda rises while scl is 1
            scl     <= (quarter != 0);
            sda_out <= (quarter >= 2);
        end else begin                         // a bit: sda is stable while scl is 1
            scl     <= (quarter == 1) || (quarter == 2);
            sda_out <= shift[26];
        end
    end

    // Go through the quarters and the slots
    reg heard = 0;
    always @(posedge clk) begin
        if (!busy) begin
            if (start) begin
                busy    <= 1;
                shift   <= {byte1, 1'b1, byte2, 1'b1, byte3, 1'b1};
                last    <= three ? 28 : 19;
                slot    <= 0;
                quarter <= 0;
                timer   <= 0;
            end
        end else if (timer < TICKS - 1) begin
            timer <= timer + 1;
        end else begin
            timer   <= 0;
            quarter <= quarter + 1;

            if (quarter == 1)
                heard <= sda_b;                // listen in the middle of the bit
            if (quarter == 3) begin
                if (slot == last)
                    busy <= 0;
                else
                    slot <= slot + 1;
                if (slot != 0 && slot != last)
                    shift <= {shift[25:0], heard};
            end
        end
    end

endmodule
