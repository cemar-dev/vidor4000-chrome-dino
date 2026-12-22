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

    output logic              cactus_small0,
    output logic              cactus_small1,
    output logic              cactus_small2,

    output logic signed [10:0] ptero_x,
    output logic [9:0]         ptero_y,
    output logic              ptero_wing,
    output logic [15:0]        score,
    output logic               night,
    output logic [15:0]        high_score,
    output logic signed [10:0] dino_y,
    output logic              dino_run_frame,
    output logic              dino_duck,
    output logic [9:0]         terrain_offset
);
    localparam integer SCREEN_WIDTH = 640;
    localparam integer GROUND_Y     = 312;
    // Fisica del salto in sedicesimi di pixel (valori di Chrome:
    // velocita' 10 + speed/10, gravita' 0,6).
    localparam logic signed [14:0] JUMP_SPEED = 15'sd160;
    localparam logic signed [14:0] GRAVITY    = 15'sd10;
    localparam logic signed [14:0] DROP_SPEED = 15'sd80;
    localparam logic signed [14:0] GROUND_FP  = 15'sd4992; // 312 * 16
    localparam logic signed [14:0] MAX_JUMP_FP = 15'sd3984; // 63 px da terra

    localparam logic [9:0] PTERO_Y_LOW  = 10'd310;
    localparam logic [9:0] PTERO_Y_MID  = 10'd288;
    localparam logic [9:0] PTERO_Y_HIGH = 10'd241;

    localparam logic [13:0] INITIAL_SPEED = 14'd6000;
    localparam logic [13:0] MAX_SPEED     = 14'd13000;
    localparam logic [13:0] PTERO_LIMIT   = 14'd8500;
    localparam logic [13:0] PTERO_OFFSET  = 14'd800;

    // Notte: ogni 700 punti, per 12 secondi (720 frame).
    localparam logic [15:0] NIGHT_SCORE  = 16'd700;
    localparam logic [9:0]  NIGHT_FRAMES = 10'd720;

    logic [9:0]  night_timer;
    logic [15:0] night_next;

    logic [3:0] wing_counter;
    logic [3:0] dino_anim_counter;
    logic [2:0] score_frame_counter;

    logic signed [14:0] dino_velocity;
    logic signed [14:0] dino_y_fp;
    logic signed [14:0] vel_now;
    logic signed [14:0] y_next;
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
    logic [1:0] ptero_slot;
    logic [7:0] clear_frames;
    logic spawn_ptero;
    logic [4:0] ptero_step;
    logic [15:0] random_lfsr;

    logic [1:0] cactus_last_kind;
    logic [1:0] cactus_previous_kind;
    logic [1:0] cactus_next_kind;
    logic cactus_small [0:2];
    // Tipo di ostacolo: 0 pterodattilo, 1 cactus piccolo, 2 grande.
    logic [1:0] cactus_next_type;
    logic next_small;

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

    logic [1:0] leftmost_index_comb;
    logic [1:0] rightmost_index_comb;
    integer i;

    logic cactus_respawn_due;

    // Il T-Rex puo' abbassarsi solo durante la partita,
    // quando non sta saltando e il comando e' premuto.
    always_comb begin
        dino_duck = game_started &&
                    !game_over &&
                    !is_jumping &&
                    !game_duck_sync;
    end

    assign night = (night_timer != 10'd0);
    assign cactus_x0 = cactus_pos[0];
    assign cactus_x1 = cactus_pos[1];
    assign cactus_x2 = cactus_pos[2];
    assign cactus_kind0 = cactus_kind[0];
    assign cactus_kind1 = cactus_kind[1];
    assign cactus_kind2 = cactus_kind[2];
    assign cactus_small0 = cactus_small[0];
    assign cactus_small1 = cactus_small[1];
    assign cactus_small2 = cactus_small[2];

    always_comb begin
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

        ptero_active = 1'b0;
        ptero_slot = 2'd0;
        for (integer n = 0; n < 3; n = n + 1)
            if (cactus_kind[n] == 2'd0) begin
                ptero_active = 1'b1;
                ptero_slot = 2'(n);
            end

        ptero_x = 11'sd850;
        if (ptero_active)
            ptero_x = (cactus_pos[ptero_slot] > 16'sd850) ?
                11'sd850 : cactus_pos[ptero_slot][10:0];

        ptero_step = ptero_speed_whole +
            5'(ptero_fraction_sum >= 11'd1000);

        for (integer n = 0; n < 3; n = n + 1) begin
            case (cactus_kind[n])
                2'd0: cactus_width[n] = 7'd46;
                2'd1: cactus_width[n] = 7'd25;
                2'd2: cactus_width[n] = 7'd49;
                default: cactus_width[n] = 7'd68;
            endcase

            if (cactus_small[n])
                cactus_width[n] = 7'd17 * cactus_kind[n];
        end

        // Dimensione del gruppo (1, 2 o 3).
        case (random_lfsr[2:0])
            3'd0, 3'd1, 3'd2: cactus_next_kind = 2'd1;
            3'd3, 3'd4:       cactus_next_kind = 2'd2;
            default:          cactus_next_kind = 2'd3;
        endcase

        next_small = random_lfsr[9];

        // Pterodattilo: 3 probabilita' su 8, da velocita' 8,5,
        // mai piu' di due di fila.
        spawn_ptero = !ptero_active &&
                      (terrain_speed_milli >= PTERO_LIMIT) &&
                      (random_lfsr[5:3] < 3'd3) &&
                      !(cactus_last_kind == 2'd0 &&
                        cactus_previous_kind == 2'd0);

        // Come in Chrome: mai tre cactus dello stesso tipo di fila.
        if (cactus_last_kind == cactus_previous_kind) begin
            if (cactus_last_kind == 2'd1)
                next_small = 1'b0;
            else if (cactus_last_kind == 2'd2)
                next_small = 1'b1;
        end

        // I cactus grandi vanno in gruppo solo da velocita' 7.
        if (!next_small && terrain_speed_milli < 14'd7000)
            cactus_next_kind = 2'd1;

        if (spawn_ptero) begin
            cactus_next_kind = 2'd0;
            next_small = 1'b0;
        end

        cactus_next_type = spawn_ptero ? 2'd0 :
                           (next_small ? 2'd1 : 2'd2);

        // Hitbox del T-Rex.
        dino_hitbox_left = 11'sd90;
        dino_hitbox_right = dino_duck ? 11'sd149 : 11'sd134;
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
                (dino_hitbox_bottom >
                    (cactus_small[n] ? 11'sd325 : 11'sd310)) &&
                (cactus_kind[n] != 2'd0))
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
            + ((cactus_kind[rightmost_index_comb] == 2'd0) ?
                11'd90 : 11'd72)
            + (((spawn_ptero && random_lfsr[6]) ||
                (cactus_kind[rightmost_index_comb] == 2'd0 &&
                 !ptero_speed_fast)) ? 11'd90 : 11'd0);

        cactus_gap_random_product =
            {8'd0, cactus_gap_min} *
            {11'd0, random_lfsr[15:8]};

        cactus_gap_extra = cactus_gap_random_product[18:9];

        cactus_spawn_position =
            cactus_rightmost +
            $signed({2'b00, cactus_gap_min}) +
            $signed({2'b00, cactus_gap_extra});

        // Determina se il cactus piu' a sinistra deve essere riciclato.
        cactus_respawn_due =
            ($signed({cactus_pos[leftmost_index_comb][15],
                      cactus_pos[leftmost_index_comb]}) <
             -$signed({10'd0,
                       cactus_width[leftmost_index_comb]}));

    end

    assign dino_y = dino_y_fp[14:4];

    // Freccia giu' in aria: caduta veloce (3x), come in Chrome.
    always_comb begin
        vel_now = dino_velocity;
        if (!game_duck_sync && dino_velocity < 15'sd16)
            vel_now = 15'sd16;

        y_next = dino_y_fp + (!game_duck_sync ?
            (vel_now + (vel_now <<< 1)) : vel_now);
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

            cactus_pos[0] <= -16'sd200;
            cactus_pos[1] <= -16'sd200;
            cactus_pos[2] <= -16'sd200;

            cactus_kind[0] <= 2'd1;
            cactus_small[0] <= 1'b0;
            cactus_kind[1] <= 2'd1;
            cactus_small[1] <= 1'b0;
            cactus_kind[2] <= 2'd1;
            cactus_small[2] <= 1'b0;

            cactus_last_kind <= 2'd0;
            cactus_previous_kind <= 2'd0;

            ptero_y <= PTERO_Y_HIGH;
            clear_frames <= 8'd180;
            ptero_wing <= 1'b0;
            ptero_speed_fast <= 1'b0;

            dino_anim_counter <= 4'd0;
            dino_run_frame <= 1'b0;
            wing_counter <= 4'd0;
            score_frame_counter <= 3'd0;
            score <= 16'd0;
            night_timer <= 10'd0;
            night_next <= NIGHT_SCORE;
            high_score <= 16'd0;

            terrain_speed_milli <= INITIAL_SPEED;
            cactus_fraction <= 10'd0;
            ptero_fraction <= 10'd0;
            random_lfsr <= 16'hACE1;

            dino_y_fp <= GROUND_FP;
            dino_velocity <= 15'sd0;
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
                    night_timer <= 10'd0;
                    night_next <= NIGHT_SCORE;
                    score_frame_counter <= 3'd0;

                    cactus_pos[0] <= -16'sd200;
                    cactus_pos[1] <= -16'sd200;
                    cactus_pos[2] <= -16'sd200;

                    cactus_kind[0] <= 2'd1;
                    cactus_small[0] <= 1'b0;
                    cactus_kind[1] <= 2'd1;
                    cactus_small[1] <= 1'b0;
                    cactus_kind[2] <= 2'd1;
                    cactus_small[2] <= 1'b0;

                    cactus_last_kind <= 2'd0;
                    cactus_previous_kind <= 2'd0;

                    ptero_y <= PTERO_Y_HIGH;
                    clear_frames <= 8'd180;
                    ptero_wing <= 1'b0;
                    ptero_speed_fast <= 1'b0;
                    wing_counter <= 4'd0;

                    dino_anim_counter <= 4'd0;
                    dino_run_frame <= 1'b0;
                    terrain_speed_milli <= INITIAL_SPEED;
                    cactus_fraction <= 10'd0;
                    ptero_fraction <= 10'd0;

                    dino_y_fp <= GROUND_FP;
                    dino_velocity <= 15'sd0;
                    jump_pending <= 1'b0;
                    is_jumping <= 1'b0;
                end
                else if (game_started && !is_jumping) begin
                    jump_pending <= 1'b1;
                end
            end

            random_lfsr <= {
                random_lfsr[14:0],
                random_lfsr[15] ^ random_lfsr[13] ^
                random_lfsr[12] ^ random_lfsr[10]
            };

            if (frame_tick && game_started && !game_over) begin
                // L'assegnazione di un nuovo periodo, piu' sotto,
                // ha la precedenza sul conto alla rovescia.
                if (night_timer != 10'd0 && !game_over)
                    night_timer <= night_timer - 10'd1;

                if (clear_frames != 8'd0)
                    clear_frames <= clear_frames - 8'd1;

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
                        dino_velocity <= -(JUMP_SPEED +
                            $signed({1'b0, terrain_speed_milli / 14'd625}));
                        is_jumping <= 1'b1;
                        jump_pending <= 1'b0;
                    end
                    else if (is_jumping) begin
                        if (y_next >= GROUND_FP) begin
                            dino_y_fp <= GROUND_FP;
                            dino_velocity <= 15'sd0;
                            is_jumping <= 1'b0;
                        end
                        else begin
                            dino_y_fp <= y_next;

                            // Oltre l'altezza massima frena la salita.
                            if (y_next < MAX_JUMP_FP &&
                                vel_now < -DROP_SPEED)
                                dino_velocity <= -DROP_SPEED;
                            else
                                dino_velocity <= vel_now + GRAVITY;
                        end
                    end

                    if (score_frame_counter == 3'd5) begin
                        score_frame_counter <= 3'd0;
                        score <= score + 16'd1;

                        if (score + 16'd1 == night_next) begin
                            night_timer <= NIGHT_FRAMES;
                            night_next <= night_next + NIGHT_SCORE;
                        end
                    end
                    else
                        score_frame_counter <= score_frame_counter + 1'b1;

                    for (i = 0; i < 3; i = i + 1) begin
                        cactus_pos[i] <= cactus_pos[i] - $signed({11'd0,
                            (cactus_kind[i] == 2'd0) ?
                            ptero_step : terrain_step});
                    end

                    if (cactus_fraction_sum >= 11'd1000)
                        cactus_fraction <= cactus_fraction_sum - 11'd1000;
                    else
                        cactus_fraction <= cactus_fraction_sum[9:0];

                    if (ptero_active)
                        ptero_fraction <= (ptero_fraction_sum >= 11'd1000) ?
                            10'(ptero_fraction_sum - 11'd1000) :
                            ptero_fraction_sum[9:0];

                    // Nuovo ostacolo in coda, almeno a X=640.
                    if (cactus_respawn_due && clear_frames == 8'd0) begin
                        cactus_pos[leftmost_index_comb] <=
                            (cactus_spawn_position < 17'sd640) ?
                            16'sd640 : cactus_spawn_position[15:0];
                        cactus_kind[leftmost_index_comb] <= cactus_next_kind;
                        cactus_previous_kind <= cactus_last_kind;
                        cactus_last_kind <= cactus_next_type;
                        cactus_small[leftmost_index_comb] <= next_small;

                        if (spawn_ptero) begin
                            ptero_speed_fast <= random_lfsr[6];
                            ptero_fraction <= 10'd0;
                            case (random_lfsr[8:7])
                                2'b01: ptero_y <= PTERO_Y_MID;
                                2'b10: ptero_y <= PTERO_Y_HIGH;
                                default: ptero_y <= PTERO_Y_LOW;
                            endcase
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
