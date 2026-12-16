
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,
    input  logic              game_start,

    output logic              game_started,
    output logic signed [10:0] cactus_x,
    output logic signed [10:0] ptero_x,
    output logic              ptero_wing,
    output logic [15:0]       score
);

    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer GAME_SPEED   = 3;
    localparam integer PTERO_SPEED  = 2;
    localparam integer PTERO_WIDTH  = 40;

    logic [3:0] wing_counter;
    logic [2:0] score_frame_counter;

    // Sincronizzazione del segnale proveniente da Arduino
    logic game_start_meta;
    logic game_start_sync;
    logic game_start_prev;
    logic game_start_armed;

    // Sincronizzatore del segnale D0
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_meta <= 1'b1;
            game_start_sync <= 1'b1;
            game_start_prev <= 1'b1;
        end
        else begin
            game_start_meta <= game_start;
            game_start_sync <= game_start_meta;
            game_start_prev <= game_start_sync;
        end
    end

    // Gestione avvio e logica di gioco
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_armed     <= 1'b0;
            game_started         <= 1'b0;
            cactus_x             <= SCREEN_WIDTH;
            ptero_x              <= SCREEN_WIDTH + 210;
            ptero_wing           <= 1'b0;
            wing_counter         <= 4'd0;
            score_frame_counter  <= 3'd0;
            score                <= 16'd0;
        end
        else begin

            // Arma l'avvio quando D0 è HIGH
            if (game_start_sync)
                game_start_armed <= 1'b1;

            // Avvio alla pressione: fronte HIGH -> LOW
            if (game_start_armed &&
                !game_start_sync &&
                game_start_prev) begin
                game_started <= 1'b1;
                game_start_armed <= 1'b0;
            end

            if (frame_tick && game_started) begin

                if (score_frame_counter == 3'd5) begin
                    score_frame_counter <= 3'd0;
                    score <= score + 16'd1;
                end
                else begin
                    score_frame_counter <= score_frame_counter + 1'b1;
                end

                if (cactus_x > -CACTUS_WIDTH)
                    cactus_x <= cactus_x - GAME_SPEED;
                else
                    cactus_x <= SCREEN_WIDTH;

                if (ptero_x > -PTERO_WIDTH)
                    ptero_x <= ptero_x - PTERO_SPEED;
                else
                    ptero_x <= SCREEN_WIDTH + 210;

                if (wing_counter == 4'd7) begin
                    wing_counter <= 4'd0;
                    ptero_wing <= ~ptero_wing;
                end
                else begin
                    wing_counter <= wing_counter + 1'b1;
                end
            end
        end
    end

endmodule
