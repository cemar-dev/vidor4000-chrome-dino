
module video_pll (
    input  wire refclk,
    input  wire reset_n,

    output wire pixel_clk,
    output wire pll_locked
);

    wire [5:0] pll_clk;

    altpll #(
        .intended_device_family("Cyclone 10 LP"),
        .operation_mode("NORMAL"),
        .pll_type("AUTO"),
        .compensate_clock("CLK0"),
        .inclk0_input_frequency(41667),

        // Clock di ingresso: 24 MHz
        // Clock pixel HDMI: 25,2 MHz
        .clk0_multiply_by(21),
        .clk0_divide_by(20),
        .clk0_duty_cycle(50),

        .lpm_type("altpll")
    ) pll_inst (
        .inclk({1'b0, refclk}),
        .areset(~reset_n),
        .clk(pll_clk),
        .locked(pll_locked)
    );

    assign pixel_clk = pll_clk[0];

endmodule
