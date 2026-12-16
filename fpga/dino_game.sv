
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,
    input  logic              game_start,
    input  logic              game_jump,

    output logic              game_started,
    output logic signed [10:0] cactus_x,
    output logic signed [10:0] ptero_x,
    output logic              ptero_wing,
    output logic [15:0]       score,
    output logic signed [10:0] dino_y
);

    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer GAME_SPEED   = 3;
    localparam integer PTERO_SPEED  = 2;
    localparam integer PTERO_WIDTH  = 40;

    localparam integer GROUND_Y     = 312;
    localparam integer JUMP_SPEED   = -13;
    localparam integer GRAVITY      = 1;

    logic [3:0] wing_counter;
    logic [2:0] score_frame_counter;

    logic signed [10:0] dino_velocity;
    logic jump_pending;
    logic is_jumping;

    // Sincronizzazione comando START
    logic game_start_meta;
    logic game_start_sync;
    logic game_start_prev;
    logic game_start_armed;

    // Sincronizzazione comando JUMP
    logic game_jump_meta;
    logic game_jump_sync;
    logic game_jump_prev;

    // Sincronizzatori ingressi
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_meta <= 1'b1;
            game_start_sync <= 1'b1;
            game_start_prev <= 1'b1;

            game_jump_meta <= 1'b1;
            game_jump_sync <= 1'b1;
            game_jump_prev <= 1'b1;
        end
        else begin
            game_start_meta <= game_start;
            game_start_sync <= game_start_meta;
            game_start_prev <= game_start_sync;

            game_jump_meta <= game_jump;
            game_jump_sync <= game_jump_meta;
            game_jump_prev <= game_jump_sync;
        end
    end

    // Gestione gioco e fisica del dinosauro
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_armed    <= 1'b0;
            game_started        <= 1'b0;

            cactus_x            <= SCREEN_WIDTH;
            ptero_x             <= SCREEN_WIDTH + 210;
            ptero_wing           <= 1'b0;

            wing_counter         <= 4'd0;
            score_frame_counter  <= 3'd0;
            score                <= 16'd0;

            dino_y               <= GROUND_Y;
            dino_velocity        <= 11'sd0;
            jump_pending         <= 1'b0;
            is_jumping           <= 1'b0;
        end
        else begin

            // Avvio partita: fronte HIGH -> LOW su D0
            if (game_start_sync)
                game_start_armed <= 1'b1;

            if (game_start_armed &&
                !game_start_sync &&
                game_start_prev) begin

                game_started <= 1'b1;
                game_start_armed <= 1'b0;
            end

            // Memorizza la pressione di salto su D1
            if (game_jump_prev && !game_jump_sync)
                jump_pending <= 1'b1;

            if (frame_tick && game_started) begin

                // Avvia il salto quando il dinosauro è a terra
                if (jump_pending && !is_jumping) begin
                    dino_velocity <= JUMP_SPEED;
                    is_jumping <= 1'b1;
                    jump_pending <= 1'b0;
                end
                else if (is_jumping) begin

                    dino_y <= dino_y + dino_velocity;
                    dino_velocity <= dino_velocity + GRAVITY;

                    // Ritorno a terra
                    if (dino_y + dino_velocity >= GROUND_Y) begin
                        dino_y <= GROUND_Y;
                        dino_velocity <= 11'sd0;
                        is_jumping <= 1'b0;
                    end
                end

                // Punteggio
                if (score_frame_counter == 3'd5) begin
                    score_frame_counter <= 3'd0;
                    score <= score + 16'd1;
                end
                else begin
                    score_frame_counter <= score_frame_counter + 1'b1;
                end

                // Cactus
                if (cactus_x > -CACTUS_WIDTH)
                    cactus_x <= cactus_x - GAME_SPEED;
                else
                    cactus_x <= SCREEN_WIDTH;

                // Pterodattilo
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
