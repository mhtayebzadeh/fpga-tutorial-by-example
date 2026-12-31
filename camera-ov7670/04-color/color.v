// color.v - color pictures from the OV7670 camera, sent row by row
//
// Commands from the PC:
//   "S"                 take a picture and send the rows that have changed
//   "F"                 take a picture and send all rows (full picture)
//   "W" number value    write one setting of the camera
//
// Every row is a packet of its own:
//   AA 55, row number, 120 bytes of data, checksum
// After the last row:  AA 55 60

module color (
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

    localparam ROWS           = 60;
    localparam ROW_BYTES      = 120;         // 80 gray bytes and 40 color bytes
    localparam TICKS_PER_BYTE = 27_000;      // about 1850 bytes per second
    localparam LIMIT          = 20;          // a smaller difference is only noise

    // ---------- wake up the camera (the same as in part 3) ----------

    reg [1:0] divider = 0;
    always @(posedge clk) divider <= divider + 1;
    assign cam_mclk = divider[1];            // 12.5 MHz

    reg [19:0] startup = 0;
    always @(posedge clk)
        if (!cam_reset) startup <= startup + 1;
    assign cam_reset = startup[19];
    assign cam_pwdn  = 0;

    // ---------- listen to the camera (the same as in part 3) ----------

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

    // Bytes in a row:  red, gray, blue, gray,  red, gray, blue, gray, ...
    // We work with groups of 16 pixels (32 bytes), in one row of every 8.
    reg [4:0] column = 0;                    // counts bytes: 0 to 31, again and again
    reg [8:0] row    = 0;                    // counts rows:  0 to 479
    always @(posedge clk) begin
        if (!hs_b)         column <= 0;
        else if (new_byte) column <= column + 1;

        if (new_picture)   row <= 0;
        else if (row_end)  row <= row + 1;
    end
    wire [5:0] small_row = row[8:3];         // row in the small picture: 0 to 59

    // ---------- averages ----------

    // Gray: the average of 8 bytes, as in part 3. Ready at bytes 15 and 31.
    // Color: also the average of 8 bytes. Even rows keep red, odd rows keep
    //        blue. Ready at byte 30.
    wire is_gray  = column[0];
    wire is_color = !column[0] && (column[1] == small_row[0]);

    reg  [10:0] gray_sum    = 0;
    reg  [10:0] color_sum   = 0;
    wire [10:0] gray_total  = gray_sum + d_b;
    wire [10:0] color_total = color_sum + (is_color ? d_b : 0);

    always @(posedge clk) begin
        if (!hs_b) begin
            gray_sum  <= 0;
            color_sum <= 0;
        end else if (new_byte) begin
            if (column[3:0] == 15) gray_sum <= 0;
            else if (is_gray)      gray_sum <= gray_total;

            if (column == 30)      color_sum <= 0;
            else                   color_sum <= color_total;
        end
    end

    // So every group of 16 pixels gives 3 bytes:  gray, color, gray
    wire       ready_now = (column[3:0] == 15) || (column == 30);
    wire       keep      = new_byte && ready_now && (row[2:0] == 0);
    wire [7:0] value     = (column == 30) ? color_total / 8 : gray_total / 8;

    // ---------- memory for one picture ----------

    reg [7:0]  memory [0:8191];
    reg [12:0] address = 0;
    reg [7:0]  stored;                       // what is in the memory now
    wire       save;

    always @(posedge clk) begin
        if (save) memory[address] <= value;
        stored <= memory[address];
    end

    // Compare the new value with the old one, just before we replace it.
    wire [7:0] difference = (value > stored) ? value - stored : stored - value;

    // ---------- commands from the PC ----------

    wire       ready;
    wire [7:0] rx_data;
    wire       rx_valid;
    mojo_ready my_ready (.clk(clk), .cclk(cclk), .ready(ready));
    uart_rx    my_rx    (.clk(clk), .rx(avr_tx), .data(rx_data), .valid(rx_valid));

    reg [1:0] command = 0;                   // 1, 2 = in the middle of "W"
    reg [7:0] number  = 0;                   // which camera setting
    reg       write   = 0;                   // 1 for one tick: write the setting
    reg       ask     = 0;                   // 1 for one tick: a picture, please
    reg       full    = 0;                   // 1 = the PC wants all rows

    always @(posedge clk) begin
        write <= 0;
        ask   <= 0;
        if (ready && rx_valid)
            case (command)
                0: begin
                    if (rx_data == "W") command <= 1;
                    if (rx_data == "S" || rx_data == "F") begin
                        ask  <= 1;
                        full <= (rx_data == "F");
                    end
                end
                1: begin
                    number  <= rx_data;
                    command <= 2;
                end
                default: begin
                    write   <= 1;
                    command <= 0;
                end
            endcase
    end

    sccb my_sccb (.clk(clk), .start(write), .three(1'b1),
                  .byte1(8'h42), .byte2(number), .byte3(rx_data),
                  .received(), .busy(),
                  .scl(cam_scl), .sda(cam_sda));

    // ---------- main part: go through the states ----------

    localparam WAITING  = 0;     // wait for the PC
    localparam FIND_TOP = 1;     // wait for the next picture
    localparam CAPTURE  = 2;     // save it, and mark the rows that have changed
    localparam CHOOSE   = 3;     // does this row need to be sent?
    localparam SENDING  = 4;     // send one packet

    reg [2:0]      state    = WAITING;
    reg [ROWS-1:0] changed  = 0;             // one bit for every row
    reg [5:0]      send_row = 0;
    reg [2:0]      picture  = 0;             // counts pictures: 0 to 7
    reg [6:0]      place    = 0;             // place in the packet: 0 to 123
    reg [7:0]      checksum = 0;
    reg [14:0]     timer    = 0;

    // Every row is sent at least once in 8 pictures, even without a change.
    // This also repairs rows that were lost on the way.
    wire its_turn = (send_row[2:0] == picture);

    assign save = (state == CAPTURE) && keep;
    wire   send = (state == SENDING) && (timer == TICKS_PER_BYTE - 1);
    wire   data_part = (place >= 3) && (place < 3 + ROW_BYTES);

    // Which byte is at this place of the packet?
    reg [7:0] packet;
    always @(*)
        if      (place == 0) packet = 8'hAA;
        else if (place == 1) packet = 8'h55;
        else if (place == 2) packet = send_row;
        else if (data_part)  packet = stored;
        else                 packet = checksum;

    always @(posedge clk) begin
        case (state)
            WAITING: begin
                address  <= 0;
                send_row <= 0;
                changed  <= 0;
                if (ask) state <= FIND_TOP;
            end

            FIND_TOP: if (new_picture)
                state <= CAPTURE;

            CAPTURE: if (save) begin
                if (difference > LIMIT)
                    changed[small_row] <= 1;
                if (address == ROWS * ROW_BYTES - 1) begin
                    address <= 0;
                    state   <= CHOOSE;
                end else
                    address <= address + 1;
            end

            CHOOSE: begin
                place    <= 0;
                timer    <= 0;
                checksum <= 0;
                if (send_row == ROWS || full || changed[send_row] || its_turn)
                    state <= SENDING;
                else begin                               // skip this row
                    send_row <= send_row + 1;
                    address  <= address + ROW_BYTES;
                end
            end

            SENDING: if (!send)
                timer <= timer + 1;
            else begin
                timer <= 0;
                place <= place + 1;
                if (place >= 2) checksum <= checksum + packet;
                if (data_part)  address  <= address + 1;

                if (place == 2 && send_row == ROWS) begin
                    picture <= picture + 1;              // that was the end mark
                    state   <= WAITING;
                end
                if (place == 3 + ROW_BYTES) begin        // the checksum was the last
                    send_row <= send_row + 1;
                    state    <= CHOOSE;
                end
            end

            default: state <= WAITING;
        endcase
    end

    // ---------- send to the PC ----------

    wire tx;
    uart_tx my_tx (.clk(clk), .start(send), .data(packet), .busy(), .tx(tx));
    assign avr_rx = ready ? tx : 1'bz;

    assign led = {2'b00, send_row};          // which row are we sending?

endmodule
