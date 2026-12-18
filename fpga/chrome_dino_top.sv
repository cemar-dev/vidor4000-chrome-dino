module chrome_dino_top (
    input  wire       iCLK,
    input  wire       iRESETn,
    input  wire       iHDMI_HPD,

    input  wire       game_start,
    input  wire       game_jump,

    output wire [2:0] oHDMI_TX,
    output wire       oHDMI_CLK,

    inout  wire       bHDMI_SCL,
    inout  wire       bHDMI_SDA
);

    wire pixel_clk;
    wire pll_locked;
    wire video_reset;

    wire serializer_pixel_clk;
    wire serializer_locked;

    wire [9:0] pixel_x;
    wire [9:0] pixel_y;

    wire hsync;
    wire vsync;
    wire video_active;
    wire frame_tick;

    wire [7:0] red;
    wire [7:0] green;
    wire [7:0] blue;

    // Tre gruppi indipendenti di cactus.
    wire signed [15:0] cactus_x0;
    wire signed [15:0] cactus_x1;
    wire signed [15:0] cactus_x2;

    wire [1:0] cactus_kind0;
    wire [1:0] cactus_kind1;
    wire [1:0] cactus_kind2;

    // Pterodattilo: posizione orizzontale e verticale.
    wire signed [10:0] ptero_x;
    wire [9:0] ptero_y;
    wire ptero_wing;

    wire signed [10:0] dino_y;
    wire dino_run_frame;

    wire [9:0] terrain_offset;

    wire [15:0] score;
    wire [15:0] high_score;

    wire game_started;
    wire game_over;

    video_pll video_pll_inst (
        .refclk     (iCLK),
        .reset_n    (iRESETn),
        .pixel_clk  (pixel_clk),
        .pll_locked (pll_locked)
    );

    assign video_reset = ~iRESETn | ~pll_locked;

    video_timing video_timing_inst (
        .pixel_clk    (pixel_clk),
        .reset        (video_reset),
        .pixel_x      (pixel_x),
        .pixel_y      (pixel_y),
        .hsync        (hsync),
        .vsync        (vsync),
        .video_active (video_active)
    );

    assign frame_tick = (pixel_x == 10'd0) &&
                        (pixel_y == 10'd0);

    dino_game dino_game_inst (
        .pixel_clk      (pixel_clk),
        .reset          (video_reset),
        .frame_tick     (frame_tick),
        .game_start     (game_start),
        .game_jump      (game_jump),
        .game_started   (game_started),
        .game_over      (game_over),

        .cactus_x0      (cactus_x0),
        .cactus_x1      (cactus_x1),
        .cactus_x2      (cactus_x2),

        .cactus_kind0   (cactus_kind0),
        .cactus_kind1   (cactus_kind1),
        .cactus_kind2   (cactus_kind2),

        .ptero_x        (ptero_x),
        .ptero_y        (ptero_y),
        .ptero_wing     (ptero_wing),

        .score          (score),
        .high_score     (high_score),

        .dino_y         (dino_y),
        .dino_run_frame (dino_run_frame),
        .terrain_offset (terrain_offset)
    );

    video_pattern video_pattern_inst (
        .pixel_x        (pixel_x),
        .pixel_y        (pixel_y),
        .video_active   (video_active),

        .cactus_x0      (cactus_x0),
        .cactus_x1      (cactus_x1),
        .cactus_x2      (cactus_x2),

        .cactus_kind0   (cactus_kind0),
        .cactus_kind1   (cactus_kind1),
        .cactus_kind2   (cactus_kind2),

        .ptero_x        (ptero_x),
        .ptero_y        (ptero_y),
        .ptero_wing     (ptero_wing),

        .score          (score),
        .high_score     (high_score),

        .game_started   (game_started),
        .game_over      (game_over),

        .dino_y         (dino_y),
        .dino_run_frame (dino_run_frame),
        .terrain_offset (terrain_offset),

        .red            (red),
        .green          (green),
        .blue           (blue)
    );

    hdmi_tx hdmi_tx_inst (
        .pixel_clk             (pixel_clk),
        .reset_n               (~video_reset),
        .red                   (red),
        .green                 (green),
        .blue                  (blue),
        .hsync                 (hsync),
        .vsync                 (vsync),
        .video_active          (video_active),
        .serializer_locked     (serializer_locked),
        .serializer_pixel_clk  (serializer_pixel_clk),
        .hdmi_data             (oHDMI_TX),
        .hdmi_clk              (oHDMI_CLK)
    );

endmodule
