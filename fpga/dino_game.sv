module dino_game (
    input  logic              pixel_clk,
    input  logic              reset,
    input  logic              frame_tick,
    input  logic              game_start,
    input  logic              game_jump,
    input  logic              game_duck,

    output logic              game_started,
    output logic              game_over,

    output logic signed [15:0] cactus_x0,
    output logic signed [15:0] cactus_x1,
    output logic signed [15:0] cactus_x2,
    output logic [1:0]         cactus_kind0,
    output logic [1:0]         cactus_kind1,
    output logic [1:0]         cactus_kind2,

    output logic signed [10:0] ptero_x,
    output logic [9:0]         ptero_y,
    output logic              ptero_wing,
    output logic [15:0]        score,
    output logic [15:0]        high_score,
    output logic signed [10:0] dino_y,
    output logic              dino_run_frame,
    output logic              dino_duck,
    output logic [9:0]         terrain_offset
);
    localparam integer SCREEN_WIDTH = 640;
    localparam integer PTERO_WIDTH  = 46;
    localparam integer GROUND_Y     = 312;
    localparam integer JUMP_SPEED   = -16;
    localparam integer GRAVITY      = 1;

    localparam logic [9:0] PTERO_Y_LOW  = 10'd310;
    localparam logic [9:0] PTERO_Y_MID  = 10'd288;
    localparam logic [9:0] PTERO_Y_HIGH = 10'd241;

    localparam logic [13:0] INITIAL_SPEED = 14'd6000;
    localparam logic [13:0] MAX_SPEED     = 14'd13000;
    localparam logic [13:0] PTERO_LIMIT   = 14'd8500;
    localparam logic [13:0] PTERO_OFFSET  = 14'd800;

    localparam logic [10:0] SPAWN_EXTRA_MARGIN = 11'd80;

    logic [3:0] wing_counter;
    logic [3:0] dino_anim_counter;
    logic [2:0] score_frame_counter;

    logic signed [10:0] dino_velocity;
    logic jump_pending;
    logic is_jumping;

    logic [13:0] terrain_speed_milli;
    logic [13:0] ptero_speed_milli;
    logic ptero_speed_fast;

    logic [3:0] terrain_speed_whole;
    logic [9:0] terrain_speed_fraction;
    logic [4:0] ptero_speed_whole;
    logic [9:0] ptero_speed_fraction;

    logic [9:0] cactus_fraction;
    logic [9:0] ptero_fraction;
    logic [10:0] cactus_fraction_sum;
    logic [4:0] terrain_step;
    logic [10:0] terrain_offset_sum;
    logic [10:0] ptero_fraction_sum;

    logic ptero_active;
    logic [15:0] random_lfsr;

    logic [1:0] cactus_last_kind;
    logic [1:0] cactus_previous_kind;
    logic [1:0] cactus_next_kind;

    logic game_start_meta, game_start_sync, game_start_prev;
    logic game_start_armed;
    logic game_jump_meta, game_jump_sync, game_jump_prev;

    logic game_duck_meta;
    logic game_duck_sync;

    logic cactus_collision;
    logic ptero_collision;

    logic signed [10:0] dino_hitbox_left;
    logic signed [10:0] dino_hitbox_right;
    logic signed [10:0] dino_hitbox_top;
    logic signed [10:0] dino_hitbox_bottom;

    logic signed [15:0] cactus_pos [0:2];
    logic [1:0] cactus_kind [0:2];
    logic [6:0] cactus_width [0:2];

    logic [10:0] cactus_gap_min;
    logic [10:0] cactus_gap_extra;
    logic [18:0] cactus_gap_random_product;

    logic signed [16:0] cactus_rightmost;
    logic signed [16:0] cactus_spawn_position;
    logic signed [16:0] cactus_safe_spawn_position;

    logic [1:0] leftmost_index_comb;
    logic [1:0] rightmost_index_comb;
    integer i;

    // Controllo sicurezza spawn pterodattilo/cactus.
    logic ptero_spawn_clear;
    logic cactus_respawn_due;

    logic [6:0] cactus_candidate_width;

    // Variabili dedicate al pterodattilo gia' attivo.
    logic signed [16:0] active_ptero_left;
    logic signed [16:0] active_ptero_right;
    logic signed [16:0] active_safety_gap;

    // Variabili dedicate al controllo del nuovo spawn.
    logic signed [16:0] spawn_ptero_left;
    logic signed [16:0] spawn_ptero_right;
    logic signed [16:0] spawn_safety_gap;

    // Variabili comuni per il cactus in esame.
    logic signed [16:0] safety_cactus_left;
    logic signed [16:0] safety_cactus_right;
    logic [10:0] safety_distance;

    // Il T-Rex puo' abbassarsi solo durante la partita,
    // quando non sta saltando e il comando e' premuto.
    always_comb begin
        dino_duck = game_started &&
                    !game_over &&
                    !is_jumping &&
                    !game_duck_sync;
    end

    assign cactus_x0 = cactus_pos[0];
    assign cactus_x1 = cactus_pos[1];
    assign cactus_x2 = cactus_pos[2];
    assign cactus_kind0 = cactus_kind[0];
    assign cactus_kind1 = cactus_kind[1];
    assign cactus_kind2 = cactus_kind[2];

    always_comb begin
        // Valori iniziali delle variabili temporanee.
        active_ptero_left = 17'sd0;
        active_ptero_right = 17'sd0;
        active_safety_gap = 17'sd0;

        spawn_ptero_left = 17'sd0;
        spawn_ptero_right = 17'sd0;
        spawn_safety_gap = 17'sd0;

        safety_cactus_left = 17'sd0;
        safety_cactus_right = 17'sd0;

        terrain_speed_whole = terrain_speed_milli / 14'd1000;
        terrain_speed_fraction = terrain_speed_milli % 14'd1000;

        // La velocita' dello pterodattilo segue sempre
        // quella corrente del terreno, mantenendo lo scarto scelto allo spawn.
        ptero_speed_milli = ptero_speed_fast ?
            (terrain_speed_milli + PTERO_OFFSET) :
            (terrain_speed_milli - PTERO_OFFSET);

        ptero_speed_whole = ptero_speed_milli / 14'd1000;
        ptero_speed_fraction = ptero_speed_milli % 14'd1000;

        cactus_fraction_sum = {1'b0, cactus_fraction} +
                              {1'b0, terrain_speed_fraction};

        terrain_step = {1'b0, terrain_speed_whole};

        if (cactus_fraction_sum >= 11'd1000)
            terrain_step = terrain_step + 5'd1;

        terrain_offset_sum = {1'b0, terrain_offset} + terrain_step;

        ptero_fraction_sum = {1'b0, ptero_fraction} +
                             {1'b0, ptero_speed_fraction};

        for (integer n = 0; n < 3; n = n + 1) begin
            case (cactus_kind[n])
                2'd1: cactus_width[n] = 7'd25;
                2'd2: cactus_width[n] = 7'd49;
                default: cactus_width[n] = 7'd68;
            endcase
        end

        case (random_lfsr[5:4])
            2'b00, 2'b01:
                cactus_next_kind = 2'd1;
            2'b10:
                cactus_next_kind = 2'd2;
            default:
                cactus_next_kind = 2'd3;
        endcase

        if ((cactus_next_kind == cactus_last_kind) &&
            (cactus_last_kind == cactus_previous_kind)) begin

            case (cactus_last_kind)
                2'd1:
                    cactus_next_kind = random_lfsr[6] ? 2'd2 : 2'd3;

                2'd2:
                    cactus_next_kind = random_lfsr[6] ? 2'd1 : 2'd3;

                default:
                    cactus_next_kind = random_lfsr[6] ? 2'd1 : 2'd2;
            endcase
        end

        // Hitbox del T-Rex.
        dino_hitbox_left = 11'sd90;
        dino_hitbox_right = dino_duck ? 11'sd200 : 11'sd134;
        dino_hitbox_top = dino_duck ? 11'sd324 : dino_y;
        dino_hitbox_bottom = dino_duck ? 11'sd360 :
                             (dino_y + 11'sd48);

        cactus_collision = 1'b0;
        for (integer n = 0; n < 3; n = n + 1) begin
            if (($signed({cactus_pos[n][15], cactus_pos[n]}) <
                 dino_hitbox_right) &&
                (($signed({cactus_pos[n][15], cactus_pos[n]}) +
                  $signed({10'd0, cactus_width[n]})) > dino_hitbox_left) &&
                (dino_hitbox_top < 11'sd360) &&
                (dino_hitbox_bottom > 11'sd310))
                cactus_collision = 1'b1;
        end

        // Collisione pterodattilo.
        ptero_collision =
            ptero_active &&
            ((ptero_x + 11'sd5) < dino_hitbox_right) &&
            ((ptero_x + 11'sd41) > dino_hitbox_left) &&
            (dino_hitbox_top <
                ($signed({1'b0, ptero_y}) + 11'sd34)) &&
            (dino_hitbox_bottom >
                ($signed({1'b0, ptero_y}) + 11'sd6));

        // Individua il cactus piu' a sinistra.
        leftmost_index_comb = 2'd0;

        if (cactus_pos[1] < cactus_pos[leftmost_index_comb])
            leftmost_index_comb = 2'd1;

        if (cactus_pos[2] < cactus_pos[leftmost_index_comb])
            leftmost_index_comb = 2'd2;

        // Individua il cactus piu' a destra.
        rightmost_index_comb =
            (leftmost_index_comb == 2'd0) ? 2'd1 : 2'd0;

        cactus_rightmost =
            $signed({cactus_pos[rightmost_index_comb][15],
                     cactus_pos[rightmost_index_comb]}) +
            $signed({10'd0, cactus_width[rightmost_index_comb]});

        for (integer n = 0; n < 3; n = n + 1) begin
            if ((n != leftmost_index_comb) &&
                (($signed({cactus_pos[n][15], cactus_pos[n]}) +
                  $signed({10'd0, cactus_width[n]})) > cactus_rightmost)) begin

                cactus_rightmost =
                    $signed({cactus_pos[n][15], cactus_pos[n]}) +
                    $signed({10'd0, cactus_width[n]});

                rightmost_index_comb = n;
            end
        end

        cactus_gap_min =
            (({25'd0, cactus_width[rightmost_index_comb]} *
              {18'd0, terrain_speed_milli}) / 32'd1000)
            + 11'd72;

        cactus_gap_random_product =
            {8'd0, cactus_gap_min} *
            {11'd0, random_lfsr[7:0]};

        cactus_gap_extra = cactus_gap_random_product[18:9];

        cactus_spawn_position =
            cactus_rightmost +
            $signed({2'b00, cactus_gap_min}) +
            $signed({2'b00, cactus_gap_extra});

        // Distanza minima dinamica piu' 80 pixel.
        safety_distance = cactus_gap_min + SPAWN_EXTRA_MARGIN;

        // Determina se il cactus piu' a sinistra deve essere riciclato.
        cactus_respawn_due =
            ($signed({cactus_pos[leftmost_index_comb][15],
                      cactus_pos[leftmost_index_comb]}) <
             -$signed({10'd0,
                       cactus_width[leftmost_index_comb]}));

        // Larghezza del cactus che verra' generato.
        case (cactus_next_kind)
            2'd1: cactus_candidate_width = 7'd25;
            2'd2: cactus_candidate_width = 7'd49;
            default: cactus_candidate_width = 7'd68;
        endcase

        // La nuova posizione non deve mai essere inferiore a X=640.
        cactus_safe_spawn_position =
            (cactus_spawn_position < 17'sd640) ?
            17'sd640 : cactus_spawn_position;

        // -------------------------------------------------
        // CONTROLLO 1: pterodattilo gia' attivo contro cactus.
        // -------------------------------------------------
        if (ptero_active) begin
            active_ptero_left =
                $signed({{6{ptero_x[10]}}, ptero_x});

            active_ptero_right =
                active_ptero_left + 17'sd46;

            safety_cactus_left = cactus_safe_spawn_position;

            safety_cactus_right =
                safety_cactus_left +
                $signed({10'd0, cactus_candidate_width});

            if (safety_cactus_left >= active_ptero_right)
                active_safety_gap =
                    safety_cactus_left - active_ptero_right;
            else if (active_ptero_left >= safety_cactus_right)
                active_safety_gap =
                    active_ptero_left - safety_cactus_right;
            else
                active_safety_gap = 17'sd0;

            // Se la distanza e' insufficiente, sposta il cactus
            // a destra dello pterodattilo con il margine richiesto.
            // Mantiene comunque la posizione gia' calcolata
            // rispetto agli altri cactus.
            if (active_safety_gap < $signed({6'd0, safety_distance})) begin
                if ((active_ptero_right +
                     $signed({6'd0, safety_distance})) >
                    cactus_safe_spawn_position)
                    cactus_safe_spawn_position =
                        active_ptero_right +
                        $signed({6'd0, safety_distance});
            end
        end

        // -------------------------------------------------
        // CONTROLLO 2: nuovo pterodattilo contro cactus.
        // -------------------------------------------------
        // La posizione iniziale dello pterodattilo e' X=850.
        spawn_ptero_left = 17'sd850;
        spawn_ptero_right = spawn_ptero_left + 17'sd46;

        ptero_spawn_clear = 1'b1;

        // Controlla i cactus gia' presenti.
        // Se un cactus deve essere riciclato, viene escluso:
        // verra' controllata la sua nuova posizione qui sotto.
        for (integer n = 0; n < 3; n = n + 1) begin
            if (!(cactus_respawn_due &&
                  (n == leftmost_index_comb))) begin

                safety_cactus_left =
                    $signed({cactus_pos[n][15], cactus_pos[n]});

                safety_cactus_right =
                    safety_cactus_left +
                    $signed({10'd0, cactus_width[n]});

                if (safety_cactus_left >= spawn_ptero_right)
                    spawn_safety_gap =
                        safety_cactus_left - spawn_ptero_right;
                else if (spawn_ptero_left >= safety_cactus_right)
                    spawn_safety_gap =
                        spawn_ptero_left - safety_cactus_right;
                else
                    spawn_safety_gap = 17'sd0;

                if (spawn_safety_gap <
                    $signed({6'd0, safety_distance}))
                    ptero_spawn_clear = 1'b0;
            end
        end

        // Controlla anche il cactus riciclato nello stesso frame.
        if (cactus_respawn_due) begin
            safety_cactus_left = cactus_safe_spawn_position;

            safety_cactus_right =
                safety_cactus_left +
                $signed({10'd0, cactus_candidate_width});

            if (safety_cactus_left >= spawn_ptero_right)
                spawn_safety_gap =
                    safety_cactus_left - spawn_ptero_right;
            else if (spawn_ptero_left >= safety_cactus_right)
                spawn_safety_gap =
                    spawn_ptero_left - safety_cactus_right;
            else
                spawn_safety_gap = 17'sd0;

            if (spawn_safety_gap <
                $signed({6'd0, safety_distance}))
                ptero_spawn_clear = 1'b0;
        end
    end

    // Sincronizzazione degli ingressi.
    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_meta <= 1'b1;
            game_start_sync <= 1'b1;
            game_start_prev <= 1'b1;

            game_jump_meta <= 1'b1;
            game_jump_sync <= 1'b1;
            game_jump_prev <= 1'b1;

            game_duck_meta <= 1'b1;
            game_duck_sync <= 1'b1;
        end
        else begin
            game_start_meta <= game_start;
            game_start_sync <= game_start_meta;
            game_start_prev <= game_start_sync;

            game_jump_meta <= game_jump;
            game_jump_sync <= game_jump_meta;
            game_jump_prev <= game_jump_sync;

            game_duck_meta <= game_duck;
            game_duck_sync <= game_duck_meta;
        end
    end

    always_ff @(posedge pixel_clk) begin
        if (reset) begin
            game_start_armed <= 1'b0;
            game_started <= 1'b0;
            game_over <= 1'b0;
            terrain_offset <= 10'd0;

            cactus_pos[0] <= 16'sd640;
            cactus_pos[1] <= 16'sd1120;
            cactus_pos[2] <= 16'sd1600;

            cactus_kind[0] <= 2'd1;
            cactus_kind[1] <= 2'd2;
            cactus_kind[2] <= 2'd3;

            cactus_last_kind <= 2'd0;
            cactus_previous_kind <= 2'd0;

            ptero_x <= 11'sd850;
            ptero_y <= PTERO_Y_HIGH;
            ptero_active <= 1'b0;
            ptero_wing <= 1'b0;
            ptero_speed_fast <= 1'b0;

            dino_anim_counter <= 4'd0;
            dino_run_frame <= 1'b0;
            wing_counter <= 4'd0;
            score_frame_counter <= 3'd0;
            score <= 16'd0;
            high_score <= 16'd0;

            terrain_speed_milli <= INITIAL_SPEED;
            cactus_fraction <= 10'd0;
            ptero_fraction <= 10'd0;
            random_lfsr <= 16'hACE1;

            dino_y <= GROUND_Y;
            dino_velocity <= 11'sd0;
            jump_pending <= 1'b0;
            is_jumping <= 1'b0;
        end
        else begin
            if (game_start_sync)
                game_start_armed <= 1'b1;

            if (game_start_armed && !game_start_sync &&
                game_start_prev && !game_started) begin
                game_started <= 1'b1;
                game_start_armed <= 1'b0;
            end

            if (game_jump_prev && !game_jump_sync) begin
                if (game_over) begin
                    game_over <= 1'b0;
                    terrain_offset <= 10'd0;
                    game_started <= 1'b1;
                    score <= 16'd0;
                    score_frame_counter <= 3'd0;

                    cactus_pos[0] <= 16'sd640;
                    cactus_pos[1] <= 16'sd1120;
                    cactus_pos[2] <= 16'sd1600;

                    cactus_kind[0] <= 2'd1;
                    cactus_kind[1] <= 2'd2;
                    cactus_kind[2] <= 2'd3;

                    cactus_last_kind <= 2'd0;
                    cactus_previous_kind <= 2'd0;

                    ptero_x <= 11'sd850;
                    ptero_y <= PTERO_Y_HIGH;
                    ptero_active <= 1'b0;
                    ptero_wing <= 1'b0;
                    ptero_speed_fast <= 1'b0;
                    wing_counter <= 4'd0;

                    dino_anim_counter <= 4'd0;
                    dino_run_frame <= 1'b0;
                    terrain_speed_milli <= INITIAL_SPEED;
                    cactus_fraction <= 10'd0;
                    ptero_fraction <= 10'd0;

                    dino_y <= GROUND_Y;
                    dino_velocity <= 11'sd0;
                    jump_pending <= 1'b0;
                    is_jumping <= 1'b0;
                end
                else if (game_started) begin
                    jump_pending <= 1'b1;
                end
            end

            if (frame_tick && game_started && !game_over) begin
                random_lfsr <= {
                    random_lfsr[14:0],
                    random_lfsr[15] ^ random_lfsr[13] ^
                    random_lfsr[12] ^ random_lfsr[10]
                };

                if (cactus_collision || ptero_collision) begin
                    game_over <= 1'b1;
                    jump_pending <= 1'b0;

                    if (score > high_score)
                        high_score <= score;
                end
                else begin
                    if (terrain_speed_milli < MAX_SPEED)
                        terrain_speed_milli <= terrain_speed_milli + 14'd1;

                    if (terrain_offset_sum >= 11'd640)
                        terrain_offset <= terrain_offset_sum - 11'd640;
                    else
                        terrain_offset <= terrain_offset_sum[9:0];

                    if (!is_jumping) begin
                        if (dino_anim_counter == 4'd5) begin
                            dino_anim_counter <= 4'd0;
                            dino_run_frame <= ~dino_run_frame;
                        end
                        else
                            dino_anim_counter <= dino_anim_counter + 1'b1;
                    end
                    else begin
                        dino_anim_counter <= 4'd0;
                        dino_run_frame <= 1'b0;
                    end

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

                    if (score_frame_counter == 3'd5) begin
                        score_frame_counter <= 3'd0;
                        score <= score + 16'd1;
                    end
                    else
                        score_frame_counter <= score_frame_counter + 1'b1;

                    for (i = 0; i < 3; i = i + 1) begin
                        if (cactus_fraction_sum >= 11'd1000)
                            cactus_pos[i] <= cactus_pos[i] -
                                $signed({12'd0, terrain_speed_whole}) - 16'sd1;
                        else
                            cactus_pos[i] <= cactus_pos[i] -
                                $signed({12'd0, terrain_speed_whole});
                    end

                    if (cactus_fraction_sum >= 11'd1000)
                        cactus_fraction <= cactus_fraction_sum - 11'd1000;
                    else
                        cactus_fraction <= cactus_fraction_sum[9:0];

                    // Il riciclo avviene sempre quando necessario.
                    // La posizione sicura e' gia' stata calcolata combinatoriamente.
                    if (cactus_respawn_due) begin
                        cactus_pos[leftmost_index_comb] <=
                            cactus_safe_spawn_position[15:0];

                        cactus_previous_kind <= cactus_last_kind;
                        cactus_last_kind <= cactus_next_kind;

                        cactus_kind[leftmost_index_comb] <= cactus_next_kind;
                    end

                    // Pterodattilo: velocita' aggiornata in base al terreno.
                    // Il segno dello scarto casuale viene scelto allo spawn.
                    if (!ptero_active) begin
                        ptero_x <= 11'sd850;
                        ptero_fraction <= 10'd0;

                        if ((terrain_speed_milli >= PTERO_LIMIT) &&
                            ptero_spawn_clear) begin

                            ptero_active <= 1'b1;
                            ptero_speed_fast <= random_lfsr[0];

                            case (random_lfsr[2:1])
                                2'b00: ptero_y <= PTERO_Y_LOW;
                                2'b01: ptero_y <= PTERO_Y_MID;
                                2'b10: ptero_y <= PTERO_Y_HIGH;
                                default: ptero_y <= PTERO_Y_LOW;
                            endcase

                            ptero_x <= 11'sd850;
                        end
                    end
                    else begin
                        if (ptero_x > -PTERO_WIDTH) begin
                            if (ptero_fraction_sum >= 11'd1000) begin
                                ptero_fraction <= ptero_fraction_sum - 11'd1000;
                                ptero_x <= ptero_x -
                                    $signed({6'd0, ptero_speed_whole}) - 11'sd1;
                            end
                            else begin
                                ptero_fraction <= ptero_fraction_sum[9:0];
                                ptero_x <= ptero_x -
                                    $signed({6'd0, ptero_speed_whole});
                            end
                        end
                        else begin
                            ptero_active <= 1'b0;
                            ptero_x <= 11'sd850;
                            ptero_fraction <= 10'd0;
                        end
                    end

                    if (wing_counter == 4'd7) begin
                        wing_counter <= 4'd0;
                        ptero_wing <= ~ptero_wing;
                    end
                    else
                        wing_counter <= wing_counter + 1'b1;
                end
            end
        end
    end
endmodule
