
module chrome_dino_top (
    input  wire       iCLK,
    input  wire       iRESETn,

    input  wire       iHDMI_HPD,

    output wire [2:0] oHDMI_TX,
    output wire       oHDMI_CLK,

    inout  wire       bHDMI_SCL,
    inout  wire       bHDMI_SDA
);

    // --------------------------------------------------
    // HDMI: uscite temporaneamente disabilitate.
    // Verranno collegate al trasmettitore TMDS.
    // --------------------------------------------------

    assign oHDMI_TX  = 3'b000;
    assign oHDMI_CLK = 1'b0;

    // Bus DDC HDMI: per ora in alta impedenza.
    assign bHDMI_SCL = 1'bz;
    assign bHDMI_SDA = 1'bz;

endmodule
