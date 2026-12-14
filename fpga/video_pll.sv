
module video_pll (
    input  wire refclk,
    input  wire reset_n,

    output wire pixel_clk,
    output wire serial_clk,
    output wire load_enable,
    output wire pll_locked
);

    wire [5:0] pll_clk;

    altpll #(
        .intended_device_family("Cyclone 10 LP"),
        .operation_mode("NORMAL"),
        .pll_type("AUTO"),
        .compensate_clock("CLK0"),
        .inclk0_input_frequency(20833),

        // Clock seriale: 252 MHz
        .clk0_multiply_by(21),
        .clk0_divide_by(4),
        .clk0_duty_cycle(50),
        .clk0_phase_shift("-180"),

        // Load enable: 25.2 MHz, duty cycle 10%
        .clk1_multiply_by(21),
        .clk1_divide_by(40),
        .clk1_duty_cycle(10),
        .clk1_phase_shift("288"),

        // Pixel clock: 25.2 MHz
        .clk2_multiply_by(21),
        .clk2_divide_by(40),
        .clk2_duty_cycle(50),
        .clk2_phase_shift("-18"),

        .lpm_type("altpll")
    ) pll_inst (
        .inclk({1'b0, refclk}),
        .areset(~reset_n),
        .clk(pll_clk),
        .locked(pll_locked)
    );

    assign serial_clk  = pll_clk[0];
    assign load_enable = pll_clk[1];
    assign pixel_clk   = pll_clk[2];

endmodule
