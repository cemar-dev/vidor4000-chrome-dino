
module chrome_dino_top (
    input  wire       iCLK,
    input  wire       iRESETn,
    input  wire       iHDMI_HPD,
    input  wire       game_start,

    output wire [2:0] oHDMI_TX,
    output wire       oHDMI_CLK,

    inout  wire       bHDMI_SCL,
    inout  wire       bHDMI_SDA
);

    wire pixel_clk;
    wire pll_locked;
    wire serializer_pixel_clk;
    wire serializer_locked;
    wire video_reset;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;

    wire hsync;
    wire vsync;
    wire video_active;

    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;

    wire signed [10:0] cactus_x;
    wire signed [10:0] ptero_x;

    wire ptero_wing;
    wire [15:0] score;

    wire frame_tick;
    wire game_started;

    video_pll video_pll_inst (
        .refclk (iCLK),
        .rst    (1'b0),
        .outclk_0 (pixel_clk),
        .locked (pll_locked)
    );

    video_timing video_timing_inst (
        .pixel_clk (pixel_clk),
        .reset     (video_reset),
        .pixel_x   (pixel_x),
        .pixel_y   (pixel_y),
        .hsync     (hsync),
        .vsync     (vsync),
        .video_active (video_active),
        .frame_tick   (frame_tick)
    );

    dino_game dino_game_inst (
        .pixel_clk   (serializer_pixel_clk),
        .reset       (video_reset),
        .frame_tick  (frame_tick),
        .game_start  (game_start),
        .game_started(game_started),
        .cactus_x    (cactus_x),
        .ptero_x     (ptero_x),
        .ptero_wing  (ptero_wing),
        .score       (score)
    );

    video_pattern video_pattern_inst (
        .pixel_x     (pixel_x),
        .pixel_y     (pixel_y),
        .video_active(video_active),
        .cactus_x    (cactus_x),
        .ptero_x     (ptero_x),
        .ptero_wing  (ptero_wing),
        .score       (score),
        .game_started(game_started),
        .red         (red),
        .green       (green),
        .blue        (blue)
    );

    hdmi_tx hdmi_tx_inst (
        .pixel_clk (pixel_clk),
        .reset     (video_reset),
        .iHDMI_HPD (iHDMI_HPD),
        .red       (red),
        .green     (green),
        .blue      (blue),
        .hsync     (hsync),
        .vsync     (vsync),
        .video_active (video_active),
        .oHDMI_TX  (oHDMI_TX),
        .oHDMI_CLK (oHDMI_CLK),
        .bHDMI_SCL (bHDMI_SCL),
        .bHDMI_SDA (bHDMI_SDA)
    );

    assign video_reset = ~iRESETn | ~pll_locked;

endmodule
