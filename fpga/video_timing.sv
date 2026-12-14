
module video_timing (
    input  logic        pixel_clk,
    input  logic        reset,

    output logic [9:0]  pixel_x,
    output logic [9:0]  pixel_y,

    output logic        hsync,
    output logic        vsync,
    output logic        video_active
);

    // 640x480 @ 60 Hz
    // Pixel clock nominale: 25.175 MHz

    localparam H_VISIBLE = 640;
    localparam H_FRONT   = 16;
    localparam H_SYNC    = 96;
    localparam H_BACK    = 48;
    localparam H_TOTAL   = 800;

    localparam V_VISIBLE = 480;
    localparam V_FRONT   = 10;
    localparam V_SYNC    = 2;
    localparam V_BACK    = 33;
    localparam V_TOTAL   = 525;

    logic [9:0] h_count;
    logic [9:0] v_count;

    always_ff @(posedge pixel_clk or posedge reset) begin
        if (reset) begin
            h_count <= 10'd0;
            v_count <= 10'd0;
        end else begin

            if (h_count == H_TOTAL - 1) begin
                h_count <= 10'd0;

                if (v_count == V_TOTAL - 1)
                    v_count <= 10'd0;
                else
                    v_count <= v_count + 10'd1;

            end else begin
                h_count <= h_count + 10'd1;
            end
        end
    end

    always_comb begin

        pixel_x = h_count;
        pixel_y = v_count;

        video_active =
            (h_count < H_VISIBLE) &&
            (v_count < V_VISIBLE);

        // Sincronismi attivi bassi
        hsync = !(
            (h_count >= H_VISIBLE + H_FRONT) &&
            (h_count <  H_VISIBLE + H_FRONT + H_SYNC)
        );

        vsync = !(
            (v_count >= V_VISIBLE + V_FRONT) &&
            (v_count <  V_VISIBLE + V_FRONT + V_SYNC)
        );

    end

endmodule
