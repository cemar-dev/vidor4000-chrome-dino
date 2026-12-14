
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

    // Generazione del pixel clock a 25.2 MHz
    video_pll video_pll_inst (
        .refclk    (iCLK),
        .reset_n   (iRESETn),
        .pixel_clk (pixel_clk),
        .pll_locked(pll_locked)
    );

    // Uscita clock HDMI di test.
    // La trasmissione TMDS verrà implementata successivamente.
    assign oHDMI_CLK = pixel_clk;
    assign oHDMI_TX  = 3'b000;

    // Bus DDC non ancora utilizzato.
    assign bHDMI_SCL = 1'bz;
    assign bHDMI_SDA = 1'bz;

endmodule
