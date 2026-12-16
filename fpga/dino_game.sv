
module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,
    input  logic              game_start,
    input  logic              game_jump,

    output logic              game_started,
    output logic              game_over,
    output logic signed [10:0] cactus_x,
    output logic signed [10:0] ptero_x,
    output logic              ptero_wing,
    output logic [15:0]       score,
    output logic [15:0]       high_score,
    output logic signed [10:0] dino_y,
    output logic              dino_run_frame
);
    localparam integer SCREEN_WIDTH = 640;
    localparam integer CACTUS_WIDTH = 24;
    localparam integer PTERO_WIDTH  = 46;

    localparam integer GROUND_Y     = 312;
    localparam integer JUMP_SPEED   = -16;
    localparam integer GRAVITY      = 1;

    // Velocita' in millesimi di pixel per frame.
    // 6000 = 6.0 pixel/frame
    // 13000 = 13.0 pixel/frame
    // 8500 = 8.5 pixel/frame
    localparam logic [13:0] INITIAL_SPEED = 14'd6000;
    localparam logic [13:0] MAX_SPEED     = 14'd13000;
    localparam logic [13:0] PTERO_LIMIT   = 14'd8500;
    localparam logic [13:0] PTERO_OFFSET  = 14'd800;

    logic [3:0] wing_counter;
    logic [3:0] dino_anim_counter;
    logic [2:0] score_frame_counter;

    logic signed [10:0] dino_velocity;
    logic jump_pending;
    logic is_jumping;

    // Velocita' dinamica
    logic [13:0] terrain_speed_milli;
    logic [13:0] ptero_speed_milli;

    logic [3:0] terrain_speed_whole;
    logic [9:0] terrain_speed_fraction;

    logic [4:0] ptero_speed_whole;
    logic [9:0] ptero_speed_fraction;

    // Accumulatori per conservare le frazioni di pixel
    logic [9:0] cactus_fraction;
    logic [9:0] ptero_fraction;

    logic [10:0] cactus_fraction_sum;
    logic [10:0] ptero_fraction_sum;

    logic ptero_active;

    // Generatore casuale LFSR
    logic [15:0] random_lfsr;

    // Sincronizzazione comando START
    logic game_start_meta;
    logic game_start_sync;
    logic game_start_prev;
    logic game_start_armed;

    // Sincronizzazione comando JUMP
    logic game_jump_meta;
    logic game_jump_sync;
    logic game_jump_prev;

    // Collisioni
    logic cactus_collision;
    logic ptero_collision;

    // Calcolo velocita' intera e frazionaria
    always_comb begin
        terrain_speed_whole =
            terrain_speed_milli / 14'd1000;

        terrain_speed_fraction =
            terrain_speed_milli % 14'd1000;

        ptero_speed_whole =
            ptero_speed_milli / 14'd1000;

        ptero_speed_fraction =
            ptero_speed_milli % 14'd1000;

        cactus_fraction_sum =
            {1'b0, cactus_fraction} +
            {1'b0, terrain_speed_fraction};

        ptero_fraction_sum =
            {1'b0, ptero_fraction} +
            {1'b0, ptero_speed_fraction};

        // Collisione con cactus
        cactus_collision =
            (cactus_x < 11'sd134) &&
            ((cactus_x + 11'sd24) > 11'sd90) &&
            (dino_y < 11'sd360) &&
            ((dino_y + 11'sd48) > 11'sd316);

        // Collisione con pterodattilo
        ptero_collision =
            ptero_active &&
            (ptero_x < 11'sd134) &&
            ((ptero_x + PTERO_WIDTH) > 11'sd90) &&
            (dino_y < 11'sd287) &&
            ((dino_y + 11'sd48) > 11'sd241);
    end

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

    // Gestione completa della partita
    always_ff @(posedge pixel_clk) begin

        if (reset) begin
            game_start_armed <= 1'b0;
            game_started <= 1'b0;
            game_over <= 1'b0;

            cactus_x <= SCREEN_WIDTH;
            ptero_x <= SCREEN_WIDTH + 210;
            ptero_active <= 1'b0;
            ptero_wing <= 1'b0;
            dino_anim_counter <= 4'd0;
            dino_run_frame <= 1'b0;
            
            wing_counter <= 4'd0;
            score_frame_counter <= 3'd0;

            score <= 16'd0;
            high_score <= 16'd0;

            terrain_speed_milli <= INITIAL_SPEED;
            ptero_speed_milli <= 14'd0;

            cactus_fraction <= 10'd0;
            ptero_fraction <= 10'd0;

            random_lfsr <= 16'hACE1;

            dino_y <= GROUND_Y;
            dino_velocity <= 11'sd0;
            jump_pending <= 1'b0;
            is_jumping <= 1'b0;
        end
        else begin

            // Avvio iniziale: fronte HIGH -> LOW su D0
            if (game_start_sync)
                game_start_armed <= 1'b1;

            if (game_start_armed &&
                !game_start_sync &&
                game_start_prev &&
                !game_started) begin

                game_started <= 1'b1;
                game_start_armed <= 1'b0;
            end

            // Pressione X su D1
            if (game_jump_prev && !game_jump_sync) begin

                // Riavvio dopo Game Over
                if (game_over) begin
                    game_over <= 1'b0;
                    game_started <= 1'b1;

                    score <= 16'd0;
                    score_frame_counter <= 3'd0;

                    cactus_x <= SCREEN_WIDTH;
                    ptero_x <= SCREEN_WIDTH + 210;
                    ptero_active <= 1'b0;
                    ptero_wing <= 1'b0;
                    wing_counter <= 4'd0;
                    dino_anim_counter <= 4'd0;
                    dino_run_frame <= 1'b0;

                    terrain_speed_milli <= INITIAL_SPEED;
                    ptero_speed_milli <= 14'd0;

                    cactus_fraction <= 10'd0;
                    ptero_fraction <= 10'd0;

                    random_lfsr <= 16'hACE1;

                    dino_y <= GROUND_Y;
                    dino_velocity <= 11'sd0;
                    jump_pending <= 1'b0;
                    is_jumping <= 1'b0;
                end
                else if (game_started) begin
                    jump_pending <= 1'b1;
                end
            end

            // Aggiornamento del gioco
            if (frame_tick && game_started && !game_over) begin

                // Generatore casuale
                random_lfsr <= {
                    random_lfsr[14:0],
                    random_lfsr[15] ^
                    random_lfsr[13] ^
                    random_lfsr[12] ^
                    random_lfsr[10]
                };

                // Controllo collisioni
                if (cactus_collision || ptero_collision) begin

                    game_over <= 1'b1;
                    jump_pending <= 1'b0;

                    if (score > high_score)
                        high_score <= score;

                end
                else begin

                    // Incremento graduale velocita' terreno
                    if (terrain_speed_milli < MAX_SPEED)
                        terrain_speed_milli <=
                            terrain_speed_milli + 14'd1;

                    // Animazione corsa T-Rex
                    if (!is_jumping) begin
                        if (dino_anim_counter == 4'd5) begin
                            dino_anim_counter <= 4'd0;
                            dino_run_frame <= ~dino_run_frame;
                        end
                        else begin
                            dino_anim_counter <= dino_anim_counter + 1'b1;
                        end
                    end
                    else begin
                        dino_anim_counter <= 4'd0;
                        dino_run_frame <= 1'b0;
                    end

                    // Fisica dinosauro
                    if (jump_pending && !is_jumping) begin
                        dino_velocity <= JUMP_SPEED;
                        is_jumping <= 1'b1;
                        jump_pending <= 1'b0;
                    end
                    else if (is_jumping) begin

                        dino_y <= dino_y + dino_velocity;
                        dino_velocity <= dino_velocity + GRAVITY;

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
                        score_frame_counter <=
                            score_frame_counter + 1'b1;
                    end

                    // Cactus: velocita' uguale al terreno
                    if (cactus_x > -CACTUS_WIDTH) begin

                        if (cactus_fraction_sum >= 11'd1000) begin
                            cactus_fraction <=
                                cactus_fraction_sum - 11'd1000;

                            cactus_x <= cactus_x -
                                $signed({7'd0, terrain_speed_whole}) -
                                11'sd1;
                        end
                        else begin
                            cactus_fraction <=
                                cactus_fraction_sum[9:0];

                            cactus_x <= cactus_x -
                                $signed({7'd0, terrain_speed_whole});
                        end
                    end
                    else begin
                        cactus_x <= SCREEN_WIDTH;
                        cactus_fraction <= 10'd0;
                    end

                    // Pterodattilo: compare solo da velocita' 8.5
                    if (!ptero_active) begin

                        ptero_x <= SCREEN_WIDTH + 210;
                        ptero_fraction <= 10'd0;

                        if (terrain_speed_milli >= PTERO_LIMIT) begin

                            ptero_active <= 1'b1;

                            // Variazione casuale +/- 0.8
                            if (random_lfsr[0])
                                ptero_speed_milli <=
                                    terrain_speed_milli +
                                    PTERO_OFFSET;
                            else
                                ptero_speed_milli <=
                                    terrain_speed_milli -
                                    PTERO_OFFSET;

                            ptero_x <= SCREEN_WIDTH + 210;
                        end
                    end
                    else begin

                        if (ptero_x > -PTERO_WIDTH) begin

                            if (ptero_fraction_sum >= 11'd1000) begin
                                ptero_fraction <=
                                    ptero_fraction_sum - 11'd1000;

                                ptero_x <= ptero_x -
                                    $signed({6'd0, ptero_speed_whole}) -
                                    11'sd1;
                            end
                            else begin
                                ptero_fraction <=
                                    ptero_fraction_sum[9:0];

                                ptero_x <= ptero_x -
                                    $signed({6'd0, ptero_speed_whole});
                            end
                        end
                        else begin
                            ptero_active <= 1'b0;
                            ptero_x <= SCREEN_WIDTH + 210;
                            ptero_fraction <= 10'd0;
                        end
                    end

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
    end

endmodule
