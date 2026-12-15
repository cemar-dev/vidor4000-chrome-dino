
module hdmi_tx (
    input  wire       ref_clk_48,
    input  wire       reset_n,

    input  wire [7:0] red,
    input  wire [7:0] green,
    input  wire [7:0] blue,

    input  wire       hsync,
    input  wire       vsync,
    input  wire       video_active,

    output wire       pixel_clk,
    output wire       pll_locked,

    output wire [2:0] hdmi_data,
    output wire       hdmi_clk
);

    wire [9:0] tmds_red;
    wire [9:0] tmds_green;
    wire [9:0] tmds_blue;

    wire [39:0] serializer_input;
    wire [3:0] serializer_output;

    wire encoder_reset;

    assign encoder_reset = ~reset_n | ~pll_locked;

    // TMDS encoder rosso
    tmds_encoder encoder_red (
        .clk         (pixel_clk),
        .reset       (encoder_reset),
        .data_in     (red),
        .data_enable (video_active),
        .c0          (1'b0),
        .c1          (1'b0),
        .tmds_out    (tmds_red)
    );

    // TMDS encoder verde
    tmds_encoder encoder_green (
        .clk         (pixel_clk),
        .reset       (encoder_reset),
        .data_in     (green),
        .data_enable (video_active),
        .c0          (1'b0),
        .c1          (1'b0),
        .tmds_out    (tmds_green)
    );

    // TMDS encoder blu: include HSYNC e VSYNC
    tmds_encoder encoder_blue (
        .clk         (pixel_clk),
        .reset       (encoder_reset),
        .data_in     (blue),
        .data_enable (video_active),
        .c0          (hsync),
        .c1          (vsync),
        .tmds_out    (tmds_blue)
    );

    // ALTLVDS invia prima il bit più significativo.
    // Invertiamo l'ordine per trasmettere il bit TMDS 0 per primo.
    function automatic [9:0] reverse10(input [9:0] value);
        integer i;
        begin
            for (i = 0; i < 10; i = i + 1)
                reverse10[i] = value[9-i];
        end
    endfunction

    // Canale 0: blu
    assign serializer_input[9:0] =
        reverse10(tmds_blue);

    // Canale 1: verde
    assign serializer_input[19:10] =
        reverse10(tmds_green);

    // Canale 2: rosso
    assign serializer_input[29:20] =
        reverse10(tmds_red);

    // Canale 3: clock HDMI, 25.2 MHz
    assign serializer_input[39:30] = 10'b1111100000;

    // Serializzatore LVDS 10:1
    altlvds_tx #(
        .common_rx_tx_pll       ("ON"),
        .deserialization_factor(10),
        .intended_device_family("Cyclone 10 LP"),
        .implement_in_les       ("ON"),
        .inclock_period         (20833),
        .number_of_channels     (4),
        .outclock_resource      ("GLOBAL CLOCK"),
        .output_data_rate       (252),
        .pll_self_reset_on_loss_lock("ON"),
        .registered_input      ("TX_CORECLOCK"),
        .use_external_pll       ("OFF"),
        .lpm_type               ("altlvds_tx")
    ) serializer_inst (
        .pll_areset    (~reset_n),
        .sync_inclock  (1'b0),
        .tx_coreclock  (pixel_clk),
        .tx_data_reset (encoder_reset),
        .tx_enable     (1'b1),
        .tx_in         (serializer_input),
        .tx_inclock    (ref_clk_48),
        .tx_locked     (pll_locked),
        .tx_out        (serializer_output),
        .tx_outclock   (),
        .tx_pll_enable (1'b1),
        .tx_syncclock  (1'b0)
    );

    // Ordine fisico HDMI:
    // TX0 = blu, TX1 = verde, TX2 = rosso
    assign hdmi_data = {
        serializer_output[0],
        serializer_output[1],
        serializer_output[2]
    };

    assign hdmi_clk = serializer_output[3];

endmodule
