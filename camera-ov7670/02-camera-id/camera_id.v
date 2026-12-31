// camera_id.v - checks the camera and its wires
//
// The PC sends "S". The board answers with 4 bytes:
//   1. product number of the camera (should be 76 in hex)
//   2. version of the camera        (should be 73 in hex)
//   3. which of PCLK, HS, VS are moving
//   4. which of D7 to D0 are moving

module camera_id (
    input  wire       clk,         // 50 MHz clock
    input  wire       cclk,        // 1 when the USB chip is ready
    input  wire       avr_tx,      // serial line: PC -> FPGA
    output wire       avr_rx,      // serial line: FPGA -> PC
    output wire [7:0] led,

    // the camera
    output wire       cam_mclk,    // clock for the camera
    output wire       cam_reset,   // 0 = reset
    output wire       cam_pwdn,    // 1 = sleep
    output wire       cam_scl,     // settings: clock
    inout  wire       cam_sda,     // settings: data
    input  wire       cam_pclk,    // pixel clock
    input  wire       cam_hs,      // a row is being sent
    input  wire       cam_vs,      // a new picture begins
    input  wire [7:0] cam_d        // pixel data
);

    // ---------- wake up the camera ----------

    // The camera needs a clock. Divide 50 MHz by 4: 12.5 MHz.
    reg [1:0] divider = 0;
    always @(posedge clk) divider <= divider + 1;
    assign cam_mclk = divider[1];

    // Keep the camera in reset for the first 10 ms.
    reg [19:0] startup = 0;
    always @(posedge clk)
        if (!cam_reset) startup <= startup + 1;
    assign cam_reset = startup[19];
    assign cam_pwdn  = 0;

    // ---------- which wires are moving? ----------

    // A wire is alive if we have seen both 0 and 1 on it.
    reg  [2:0]  step = 0;                    // used by the main part below
    reg  [10:0] wires_a, wires_b;
    reg  [10:0] seen_0, seen_1;
    wire [10:0] alive = seen_0 & seen_1;

    always @(posedge clk) begin
        wires_a <= {cam_pclk, cam_hs, cam_vs, cam_d};
        wires_b <= wires_a;
        if (step == 0) begin
            seen_0 <= 0;
            seen_1 <= 0;
        end else begin
            seen_0 <= seen_0 | ~wires_b;
            seen_1 <= seen_1 | wires_b;
        end
    end

    // ---------- the settings of the camera ----------

    // Reading one setting takes two transfers:
    //   42, number of the setting     ("I want to know this one")
    //   43, then listen               ("tell me")
    reg        start = 0;
    wire       sccb_busy;
    wire [7:0] received;
    wire [7:0] byte1 = (step == 1 || step == 3) ? 8'h42 : 8'h43;
    wire [7:0] byte2 = (step == 1) ? 8'h0A :         // product number
                       (step == 3) ? 8'h0B : 8'hFF;  // version, or listen

    sccb my_sccb (.clk(clk), .start(start), .three(1'b0),
                  .byte1(byte1), .byte2(byte2), .byte3(8'hFF),
                  .received(received), .busy(sccb_busy),
                  .scl(cam_scl), .sda(cam_sda));

    // ---------- serial link ----------

    wire       ready;
    wire [7:0] rx_data;
    wire       rx_valid;
    wire       tx, tx_busy;
    reg  [7:0] answer;
    wire       send;

    mojo_ready my_ready (.clk(clk), .cclk(cclk), .ready(ready));
    uart_rx    my_rx    (.clk(clk), .rx(avr_tx), .data(rx_data), .valid(rx_valid));
    uart_tx    my_tx    (.clk(clk), .start(send), .data(answer), .busy(tx_busy), .tx(tx));
    assign avr_rx = ready ? tx : 1'bz;

    // ---------- main part: go through the steps ----------

    localparam WATCH_TIME = 15_000_000;      // 0.3 second

    reg        started = 0;
    reg [23:0] timer   = 0;
    reg [1:0]  number  = 0;                  // which answer byte is next
    reg [7:0]  product = 0;
    reg [7:0]  version = 0;

    always @(*)
        case (number)
            0:       answer = product;
            1:       answer = version;
            2:       answer = alive[10:8];
            default: answer = alive[7:0];
        endcase

    assign send = (step == 6) && !tx_busy;

    always @(posedge clk) begin
        start <= 0;
        case (step)
            0: begin                         // wait for the PC
                timer  <= 0;
                number <= 0;
                if (ready && rx_valid && rx_data == "S")
                    step <= 1;
            end

            1, 2, 3, 4: begin                // four transfers
                if (!started) begin
                    start   <= 1;
                    started <= 1;
                end else if (!start && !sccb_busy) begin
                    started <= 0;
                    step    <= step + 1;
                    if (step == 2) product <= received;
                    if (step == 4) version <= received;
                end
            end

            5: begin                         // watch the wires for a while
                timer <= timer + 1;
                if (timer == WATCH_TIME)
                    step <= 6;
            end

            6: if (send) begin               // send the 4 bytes
                number <= number + 1;
                if (number == 3)
                    step <= 0;
            end

            default: step <= 0;
        endcase
    end

    assign led = product;

endmodule
