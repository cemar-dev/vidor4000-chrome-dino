
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,

    output logic signed [10:0] cactus_x
);

    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer GAME_SPEED   = 3;

    always_ff @(posedge pixel_clk) begin

        if (reset) begin
            cactus_x <= SCREEN_WIDTH;
        end
        else if (frame_tick) begin

            // Movimento del cactus verso sinistra
            if (cactus_x > -CACTUS_WIDTH)
                cactus_x <= cactus_x - GAME_SPEED;
            else
                cactus_x <= SCREEN_WIDTH;

        end
    end

endmodule
