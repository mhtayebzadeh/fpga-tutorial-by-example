// capture.v - takes a picture with the OV7670 camera and sends it to the PC
//
// The PC can send two commands:
//   "S"                 take a picture; the board answers with 80 x 60 bytes
//   "W" number value    write one setting of the camera

module capture (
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
    input  wire       cam_hs,      // 1 while a row is being sent
    input  wire       cam_vs,      // 1 between two pictures
    input  wire [7:0] cam_d        // pixel data
);

    localparam PIXELS = 80 * 60;
    localparam TICKS_PER_PIXEL = 30_000;     // slow, for the USB chip

    // ---------- wake up the camera (the same as in part 2) ----------

    reg [1:0] divider = 0;
    always @(posedge clk) divider <= divider + 1;
    assign cam_mclk = divider[1];            // 12.5 MHz

    reg [19:0] startup = 0;
    always @(posedge clk)
        if (!cam_reset) startup <= startup + 1;
    assign cam_reset = startup[19];
    assign cam_pwdn  = 0;

    // ---------- listen to the camera ----------

    // These wires come from another chip: pass them through registers.
    reg       pclk_a, pclk_b, pclk_c;
    reg       hs_a, hs_b, hs_c;
    reg       vs_a, vs_b;
    reg [7:0] d_a, d_b;
    always @(posedge clk) begin
        pclk_a <= cam_pclk;   pclk_b <= pclk_a;   pclk_c <= pclk_b;
        hs_a   <= cam_hs;     hs_b   <= hs_a;     hs_c   <= hs_b;
        vs_a   <= cam_vs;     vs_b   <= vs_a;
        d_a    <= cam_d;      d_b    <= d_a;
    end

    // Noise from the other wires can make very short pulses on VS. A real
    // pulse is long, so believe it only after it has been 1 for 63 ticks.
    reg [5:0] vs_time = 0;
    always @(posedge clk)
        if (!vs_b)             vs_time <= 0;
        else if (vs_time < 63) vs_time <= vs_time + 1;
    wire new_picture = (vs_time == 63);

    // A byte is ready when PCLK goes from 0 to 1 inside a row.
    wire new_byte = pclk_b && !pclk_c && hs_b;
    wire row_end  = hs_c && !hs_b;

    // The camera sends 640 x 480 pixels. That is too much for us, so we make
    // one pixel from every 8, in one row of every 8: 80 x 60 pixels.
    // A pixel is 2 bytes (color, gray), so 8 pixels are 16 bytes.
    reg [3:0] column = 0;                    // counts bytes: 0 to 15, again and again
    reg [2:0] row    = 0;                    // counts rows:  0 to 7,  again and again
    always @(posedge clk) begin
        if (!hs_b)         column <= 0;
        else if (new_byte) column <= column + 1;

        if (new_picture)   row <= 0;
        else if (row_end)  row <= row + 1;
    end

    // Add up the 8 gray bytes (the odd columns), then divide by 8.
    // The average has less noise than a single pixel.
    reg  [10:0] sum   = 0;
    wire [10:0] total = sum + d_b;
    wire [7:0]  gray  = total / 8;
    wire        done  = new_byte && (column == 15);   // the last byte of 8 pixels
    always @(posedge clk) begin
        if (!hs_b || done)              sum <= 0;
        else if (new_byte && column[0]) sum <= total;
    end

    wire keep = done && (row == 0);

    // ---------- memory for one picture ----------

    reg [7:0]  memory [0:PIXELS-1];
    reg [12:0] address = 0;
    reg [7:0]  pixel;
    wire       save;

    always @(posedge clk) begin
        if (save) memory[address] <= gray;
        pixel <= memory[address];
    end

    // ---------- serial link and camera settings ----------

    wire       ready;
    wire [7:0] rx_data;
    wire       rx_valid;
    wire       tx;
    wire       send;

    mojo_ready my_ready (.clk(clk), .cclk(cclk), .ready(ready));
    uart_rx    my_rx    (.clk(clk), .rx(avr_tx), .data(rx_data), .valid(rx_valid));
    uart_tx    my_tx    (.clk(clk), .start(send), .data(pixel), .busy(), .tx(tx));
    assign avr_rx = ready ? tx : 1'bz;

    wire      command = ready && rx_valid;   // a byte came from the PC
    reg [7:0] number  = 0;                   // which setting
    reg       write   = 0;

    sccb my_sccb (.clk(clk), .start(write), .three(1'b1),
                  .byte1(8'h42), .byte2(number), .byte3(rx_data),
                  .received(), .busy(),
                  .scl(cam_scl), .sda(cam_sda));

    // ---------- main part: go through the states ----------

    localparam WAITING   = 0;    // wait for a command from the PC
    localparam GET_NUM   = 1;    // "W" came: get the number of the setting
    localparam GET_VALUE = 2;    //           then its value
    localparam FIND_TOP  = 3;    // "S" came: wait for the next picture
    localparam CAPTURE   = 4;    //           save it in the memory
    localparam SENDING   = 5;    //           send it to the PC

    reg [2:0]  state = WAITING;
    reg [14:0] timer = 0;

    assign save = (state == CAPTURE) && keep;
    assign send = (state == SENDING) && (timer == TICKS_PER_PIXEL - 1);

    always @(posedge clk) begin
        write <= 0;
        case (state)
            WAITING: begin
                address <= 0;
                timer   <= 0;
                if (command && rx_data == "S") state <= FIND_TOP;
                if (command && rx_data == "W") state <= GET_NUM;
            end

            GET_NUM: if (command) begin
                number <= rx_data;
                state  <= GET_VALUE;
            end

            GET_VALUE: if (command) begin
                write <= 1;
                state <= WAITING;
            end

            FIND_TOP: if (new_picture)
                state <= CAPTURE;

            CAPTURE: if (save) begin
                if (address == PIXELS - 1) begin
                    address <= 0;
                    state   <= SENDING;
                end else
                    address <= address + 1;
            end

            SENDING: if (send) begin
                timer <= 0;
                if (address == PIXELS - 1)
                    state <= WAITING;
                else
                    address <= address + 1;
            end else
                timer <= timer + 1;

            default: state <= WAITING;
        endcase
    end

    assign led = pixel;          // the LEDs flicker while sending

endmodule
