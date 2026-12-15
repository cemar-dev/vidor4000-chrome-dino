
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,

    output logic signed [10:0] cactus_x,
    output logic signed [10:0] ptero_x,
    output logic               ptero_wing
);

    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer GAME_SPEED   = 3;
    localparam integer PTERO_SPEED  = 2;
    localparam integer PTERO_WIDTH  = 40;

    logic [3:0] wing_counter;

    always_ff @(posedge pixel_clk) begin

        if (reset) begin
            cactus_x    <= SCREEN_WIDTH;
            ptero_x     <= SCREEN_WIDTH + 210;
            ptero_wing  <= 1'b0;
            wing_counter <= 4'd0;
        end
        else if (frame_tick) begin

            // Movimento cactus
            if (cactus_x > -CACTUS_WIDTH)
                cactus_x <= cactus_x - GAME_SPEED;
            else
                cactus_x <= SCREEN_WIDTH;

            // Movimento pterodattilo
            if (ptero_x > -PTERO_WIDTH)
                ptero_x <= ptero_x - PTERO_SPEED;
            else
                ptero_x <= SCREEN_WIDTH + 210;

            // Animazione battito delle ali
            if (wing_counter == 4'd7) begin
                wing_counter <= 4'd0;
                ptero_wing <= ~ptero_wing;
            end
            else begin
                wing_counter <= wing_counter + 1'b1;
            end

        end
    end

endmodule
