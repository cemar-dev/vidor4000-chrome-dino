
module chrome_dino_top (
    input  wire       iCLK,
    input  wire       iRESETn,
    input  wire       iHDMI_HPD,

    input  wire       game_start,
    input  wire       game_jump,
    input  wire       game_duck,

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

    wire signed [15:0] cactus_x0;
    wire signed [15:0] cactus_x1;
    wire signed [15:0] cactus_x2;

    wire [1:0] cactus_kind0;
    wire [1:0] cactus_kind1;
    wire [1:0] cactus_kind2;

    wire cactus_small0;
    wire cactus_small1;
    wire cactus_small2;

    wire signed [10:0] ptero_x;
    wire [9:0] ptero_y;
    wire ptero_wing;

    wire signed [10:0] dino_y;
    wire dino_run_frame;
    wire dino_duck;

    wire [9:0] terrain_offset;

    reg [9:0] cloud_offset;
    reg [9:0] terrain_offset_prev;
    reg [2:0] cloud_fraction;
    reg [10:0] cloud_delta_sum;
    reg [10:0] terrain_delta;

    wire [15:0] score;
    wire [15:0] high_score;
    wire        night;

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

    // Movimento delle nuvole: 1/5 dello spostamento del terreno.
    // Gestisce anche il riavvolgimento dell'offset a 640 pixel.
    always @(posedge pixel_clk) begin
        if (video_reset) begin
            cloud_offset <= 10'd0;
            terrain_offset_prev <= 10'd0;
            cloud_fraction <= 3'd0;
            cloud_delta_sum <= 11'd0;
            terrain_delta <= 11'd0;
        end
        else if (frame_tick) begin
            if (!game_started) begin
                cloud_offset <= 10'd0;
                terrain_offset_prev <= terrain_offset;
                cloud_fraction <= 3'd0;
                cloud_delta_sum <= 11'd0;
                terrain_delta <= 11'd0;
            end
            else begin
                if (terrain_offset >= terrain_offset_prev)
                    terrain_delta <= terrain_offset - terrain_offset_prev;
                else
                    terrain_delta <= terrain_offset + 10'd640 -
                                     terrain_offset_prev;

                cloud_delta_sum <= terrain_delta + cloud_fraction;

                if (cloud_delta_sum >= 11'd5) begin
                    if ((cloud_offset + (cloud_delta_sum / 11'd5)) >= 11'd640)
                        cloud_offset <= cloud_offset +
                                        (cloud_delta_sum / 11'd5) - 11'd640;
                    else
                        cloud_offset <= cloud_offset +
                                        (cloud_delta_sum / 11'd5);

                    cloud_fraction <= cloud_delta_sum % 11'd5;
                end
                else begin
                    cloud_fraction <= cloud_delta_sum[2:0];
                end

                terrain_offset_prev <= terrain_offset;
            end
        end
    end

    dino_game dino_game_inst (
        .pixel_clk      (pixel_clk),
        .reset          (video_reset),
        .frame_tick     (frame_tick),
        .game_start     (game_start),
        .game_jump      (game_jump),
        .game_duck      (game_duck),
        .game_started   (game_started),
        .game_over      (game_over),

        .cactus_x0      (cactus_x0),
        .cactus_x1      (cactus_x1),
        .cactus_x2      (cactus_x2),

        .cactus_kind0   (cactus_kind0),
        .cactus_kind1   (cactus_kind1),
        .cactus_kind2   (cactus_kind2),

        .cactus_small0  (cactus_small0),
        .cactus_small1  (cactus_small1),
        .cactus_small2  (cactus_small2),

        .ptero_x        (ptero_x),
        .ptero_y        (ptero_y),
        .ptero_wing     (ptero_wing),

        .score          (score),
        .high_score     (high_score),
        .night          (night),

        .dino_y         (dino_y),
        .dino_run_frame (dino_run_frame),
        .dino_duck      (dino_duck),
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

        .cactus_small0  (cactus_small0),
        .cactus_small1  (cactus_small1),
        .cactus_small2  (cactus_small2),

        .ptero_x        (ptero_x),
        .ptero_y        (ptero_y),
        .ptero_wing     (ptero_wing),

        .score          (score),
        .high_score     (high_score),
        .night          (night),

        .game_started   (game_started),
        .game_over      (game_over),

        .dino_y         (dino_y),
        .dino_run_frame (dino_run_frame),
        .dino_duck      (dino_duck),
        .terrain_offset (terrain_offset),
        .cloud_offset   (cloud_offset),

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
