
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,
    input  logic              game_start,

    output logic signed [10:0] cactus_x,
    output logic signed [10:0] ptero_x,
    output logic               ptero_wing,
    output logic [15:0]        score
);

    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer GAME_SPEED   = 3;
    localparam integer PTERO_SPEED  = 2;
    localparam integer PTERO_WIDTH  = 40;

    logic game_started;
    logic [3:0] wing_counter;
    logic [2:0] score_frame_counter;

    always_ff @(posedge pixel_clk) begin

        if (reset) begin
            game_started        <= 1'b0;
            cactus_x            <= SCREEN_WIDTH;
            ptero_x             <= SCREEN_WIDTH + 210;
            ptero_wing          <= 1'b0;
            wing_counter        <= 4'd0;
            score_frame_counter <= 3'd0;
            score               <= 16'd0;
        end
        else begin

            // Avvio partita: il segnale viene memorizzato
            if (game_start)
                game_started <= 1'b1;

            // Il gioco procede soltanto dopo l'avvio
            if (frame_tick && game_started) begin

                // Punteggio: un punto ogni 6 fotogrammi
                if (score_frame_counter == 3'd5) begin
                    score_frame_counter <= 3'd0;
                    score <= score + 16'd1;
                end
                else begin
                    score_frame_counter <= score_frame_counter + 3'd1;
                end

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

                // Animazione ali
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
