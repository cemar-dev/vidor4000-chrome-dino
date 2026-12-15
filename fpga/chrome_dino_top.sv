
module chrome_dino_top (
    input  wire       iCLK,
    input  wire       iRESETn,
    input  wire       iHDMI_HPD,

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

    // Clock di riferimento a 25,2 MHz
    video_pll video_pll_inst (
        .refclk     (iCLK),
        .reset_n    (iRESETn),
        .pixel_clk  (pixel_clk),
        .pll_locked (pll_locked)
    );

    // Trasmettitore HDMI TMDS
    hdmi_tx hdmi_tx_inst (
        .pixel_clk           (pixel_clk),
        .reset_n             (iRESETn & pll_locked),

        .red                 (red),
        .green               (green),
        .blue                (blue),

        .hsync               (hsync),
        .vsync               (vsync),
        .video_active        (video_active),

        .serializer_locked   (serializer_locked),
        .serializer_pixel_clk(serializer_pixel_clk),

        .hdmi_data           (oHDMI_TX),
        .hdmi_clk            (oHDMI_CLK)
    );

    // Il timing video attende il lock di entrambe le PLL
    assign video_reset =
        ~iRESETn | ~pll_locked | ~serializer_locked;

    // Timing video 640x480
    video_timing video_timing_inst (
        .pixel_clk    (serializer_pixel_clk),
        .reset        (video_reset),
        .pixel_x      (pixel_x),
        .pixel_y      (pixel_y),
        .hsync        (hsync),
        .vsync        (vsync),
        .video_active (video_active)
    );

    // Pattern di test
    video_pattern video_pattern_inst (
        .pixel_x      (pixel_x),
        .pixel_y      (pixel_y),
        .video_active (video_active),
        .red          (red),
        .green        (green),
        .blue         (blue)
    );

    // DDC non ancora implementato
    assign bHDMI_SCL = 1'bz;
    assign bHDMI_SDA = 1'bz;

endmodule
