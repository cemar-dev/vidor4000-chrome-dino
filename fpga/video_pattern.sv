module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,
    input  logic signed [15:0] cactus_x0,
    input  logic signed [15:0] cactus_x1,
    input  logic signed [15:0] cactus_x2,
    input  logic [1:0] cactus_kind0,
    input  logic [1:0] cactus_kind1,
    input  logic [1:0] cactus_kind2,
    input  logic       cactus_small0,
    input  logic       cactus_small1,
    input  logic       cactus_small2,
    input  logic signed [10:0] ptero_x,
    input  logic [9:0] ptero_y,
    input  logic       ptero_wing,
    input  logic [15:0] score,
    input  logic [15:0] high_score,
    input  logic       night,
    input  logic       game_started,
    input  logic       game_over,
    input  logic signed [10:0] dino_y,
    input  logic dino_run_frame,
    input  logic dino_duck,
    input  logic [9:0] terrain_offset,
    input  logic [9:0] cloud_offset,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic [4:0] sprite_x;
    logic [4:0] sprite_y;
    logic [21:0] sprite_row;
    logic dino_pixel;
    logic dino_light_pixel;

    logic terrain_detail_pixel;
    logic [10:0] terrain_x_sum;
    logic [9:0] terrain_world_x;
    logic [6:0] terrain_pattern_x;

    logic [10:0] cloud_x_sum;
    logic [9:0] cloud_world_x;
    logic [5:0] cloud_rel_x;
    logic cloud_pixel;

    logic signed [11:0] pixel_y_signed;

    logic signed [16:0] cactus_rel_x0;
    logic signed [16:0] cactus_rel_x1;
    logic signed [16:0] cactus_rel_x2;
    logic cactus_dark_pixel;
    logic cactus_light_pixel;
    logic [6:0] cactus_sprite_x;
    logic [5:0] cactus_sprite_y;
    logic [1:0] cactus_sprite_color;

    logic signed [10:0] ptero_rel_x;
    logic ptero_pixel;
    logic ptero_dark_pixel;
    logic ptero_light_pixel;
    logic [5:0] ptero_sprite_x;
    logic [5:0] ptero_sprite_y;
    logic [1:0] ptero_sprite_color;

    logic [5:0] trex_sprite_x;
    logic [5:0] trex_sprite_y;
    logic [1:0] trex_sprite_color;

    logic [5:0] trex_duck_sprite_x;
    logic [4:0] trex_duck_sprite_y;
    logic [1:0] trex_duck_sprite_color;

    logic [19:0] score_bcd;
    logic [19:0] high_score_bcd;

    logic [3:0] digit_value;
    logic [6:0] digit_segments;
    logic score_pixel;
    logic high_score_pixel;
    logic start_indicator_pixel;
    logic game_over_pixel;
    logic hi_label_pixel;

    logic [3:0] overlay_char;
    logic [4:0] overlay_row;

    logic [3:0] hi_char;
    logic [4:0] hi_row;

    integer digit_index;
    integer digit_x;
    integer digit_y;

    integer hi_digit_index;
    integer hi_digit_x;
    integer hi_digit_y;

    integer overlay_index;
    integer overlay_x;
    integer overlay_y;

    integer hi_char_index;
    integer hi_x;
    integer hi_y;

    `include "ptero_sprite_data.svh"
    `include "trex_sprite_data.svh"
    `include "trex_duck_sprite_data.svh"
    `include "cactus_sprite_data.svh"

    // Cactus piccolo: 17 x 35 pixel.
    function automatic logic small_cactus_shape(
        input logic [4:0] x, input logic [5:0] y);
        small_cactus_shape =
            // Tronco con punta arrotondata.
            (x >= 7 && x <= 9) ||
            ((x == 6 || x == 10) && y >= 1) ||
            // Braccio sinistro.
            (x == 2 && y == 9) ||
            (x >= 1 && x <= 3 && y >= 10 && y <= 20) ||
            (x >= 2 && x <= 5 && y >= 21 && y <= 22) ||
            (x >= 3 && x <= 5 && y == 20) ||
            // Braccio destro.
            (x == 14 && y == 5) ||
            (x >= 13 && x <= 15 && y >= 6 && y <= 16) ||
            (x >= 11 && x <= 14 && y >= 17 && y <= 18) ||
            (x >= 11 && x <= 13 && y == 16);
    endfunction

    // Gruppo di 1, 2 o 3 cactus piccoli affiancati.
    function automatic logic small_group(
        input logic signed [16:0] rel,
        input logic [1:0] count,
        input logic [9:0] y);
        logic [6:0] x;
        logic [9:0] local_y;
        begin
            small_group = 1'b0;
            if (rel >= 0 && rel < $signed({1'b0, 16'd17 * count}) &&
                y >= 10'd325 && y < 10'd360) begin
                x = rel[6:0];
                if (x >= 7'd34)
                    x = x - 7'd34;
                else if (x >= 7'd17)
                    x = x - 7'd17;
                local_y = y - 10'd325;
                small_group = small_cactus_shape(x[4:0], local_y[5:0]);
            end
        end
    endfunction

    // Luna a falce: 20 x 20, disegnata al doppio.
    function automatic logic [19:0] moon_row(input logic [4:0] y);
        begin
            case (y)
                5'd0: moon_row = 20'b00000000011000000000;
                5'd1: moon_row = 20'b00000011100000000000;
                5'd2: moon_row = 20'b00001111000000000000;
                5'd3: moon_row = 20'b00011111000000000000;
                5'd4: moon_row = 20'b00111110000000000000;
                5'd5: moon_row = 20'b00111110000000000000;
                5'd6: moon_row = 20'b01111110000000000000;
                5'd7: moon_row = 20'b01111100000000000000;
                5'd8: moon_row = 20'b01111110000000000000;
                5'd9: moon_row = 20'b11111110000000000000;
                5'd10: moon_row = 20'b11111110000000000000;
                5'd11: moon_row = 20'b01111111000000000000;
                5'd12: moon_row = 20'b01111111000000000000;
                5'd13: moon_row = 20'b01111111100000000000;
                5'd14: moon_row = 20'b00111111111000000000;
                5'd15: moon_row = 20'b00111111111111011100;
                5'd16: moon_row = 20'b00011111111111111000;
                5'd17: moon_row = 20'b00001111111111110000;
                5'd18: moon_row = 20'b00000011111111000000;
                5'd19: moon_row = 20'b00000000011000000000;
                default: moon_row = 20'd0;
            endcase
        end
    endfunction

    // Stella a croce di 5 x 5 pixel.
    function automatic logic star(
        input logic [9:0] x, input logic [9:0] y,
        input logic [9:0] cx, input logic [9:0] cy);
        star = (x == cx && y >= cy - 10'd2 && y <= cy + 10'd2) ||
               (y == cy && x >= cx - 10'd2 && x <= cx + 10'd2);
    endfunction

    logic moon_pixel;
    logic star_pixel;
    logic [19:0] moon_bits;
    logic [9:0] moon_dx;
    logic [9:0] moon_dy;

    // Sagoma esterna della nuvola: 46 x 14 pixel.
    function automatic logic cloud_outer(
        input logic [5:0] x,
        input logic [4:0] y
    );
        begin
            cloud_outer = 1'b0;

            case (y)
                0:  cloud_outer = (x >= 22 && x <= 25);
                1:  cloud_outer = (x >= 19 && x <= 28);
                2:  cloud_outer = (x >= 17 && x <= 30);
                3:  cloud_outer = (x >= 16 && x <= 32);

                4:  cloud_outer =
                    ((x >= 15 && x <= 33) ||
                     (x >= 36 && x <= 39));

                5:  cloud_outer =
                    ((x >= 7 && x <= 12) ||
                     (x >= 15 && x <= 41));

                6:  cloud_outer = (x >= 5 && x <= 42);
                7:  cloud_outer = (x >= 4 && x <= 43);
                8:  cloud_outer = (x >= 3 && x <= 44);
                9:  cloud_outer = (x >= 2 && x <= 44);

                10: cloud_outer = (x >= 2 && x <= 44);
                11: cloud_outer = (x >= 2 && x <= 44);
                12: cloud_outer = (x >= 2 && x <= 44);
                13: cloud_outer = (x >= 3 && x <= 43);

                default: cloud_outer = 1'b0;
            endcase
        end
    endfunction

    // Contorno automatico a quattro vicini.
    function automatic logic cloud_shape(
        input logic [5:0] x,
        input logic [4:0] y
    );
        logic current_pixel;
        logic left_pixel;
        logic right_pixel;
        logic up_pixel;
        logic down_pixel;

        begin
            current_pixel = cloud_outer(x, y);

            left_pixel  = 1'b0;
            right_pixel = 1'b0;
            up_pixel    = 1'b0;
            down_pixel  = 1'b0;

            if (x > 0)
                left_pixel = cloud_outer(x - 6'd1, y);

            if (x < 45)
                right_pixel = cloud_outer(x + 6'd1, y);

            if (y > 0)
                up_pixel = cloud_outer(x, y - 5'd1);

            if (y < 13)
                down_pixel = cloud_outer(x, y + 5'd1);

            cloud_shape = current_pixel &&
                          !(left_pixel &&
                            right_pixel &&
                            up_pixel &&
                            down_pixel);
        end
    endfunction

    function automatic logic [19:0] bin_to_bcd(input logic [15:0] value);
        logic [35:0] work;
        integer i;
        integer j;
        begin
            work = 36'd0;
            work[15:0] = value;

            for (i = 0; i < 16; i = i + 1) begin
                for (j = 0; j < 5; j = j + 1) begin
                    if (work[16 + j*4 +: 4] >= 5)
                        work[16 + j*4 +: 4] =
                            work[16 + j*4 +: 4] + 4'd3;
                end
                work = work << 1;
            end

            bin_to_bcd = work[35:16];
        end
    endfunction

    function automatic logic [6:0] digit_font(input logic [3:0] digit);
        begin
            case (digit)
                4'd0: digit_font = 7'b1110111;
                4'd1: digit_font = 7'b0010010;
                4'd2: digit_font = 7'b1011101;
                4'd3: digit_font = 7'b1011011;
                4'd4: digit_font = 7'b0111010;
                4'd5: digit_font = 7'b1101011;
                4'd6: digit_font = 7'b1101111;
                4'd7: digit_font = 7'b1010010;
                4'd8: digit_font = 7'b1111111;
                4'd9: digit_font = 7'b1111011;
                default: digit_font = 7'b0000000;
            endcase
        end
    endfunction

    function automatic logic [4:0] letter_row(
        input logic [3:0] letter,
        input logic [2:0] row
    );
        begin
            letter_row = 5'b00000;

            case (letter)
                4'd0: begin
                    case (row)
                        0: letter_row = 5'b01110;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10000;
                        3: letter_row = 5'b10111;
                        4: letter_row = 5'b10001;
                        5: letter_row = 5'b10001;
                        6: letter_row = 5'b01110;
                    endcase
                end

                4'd1: begin
                    case (row)
                        0: letter_row = 5'b01110;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10001;
                        3: letter_row = 5'b11111;
                        4: letter_row = 5'b10001;
                        5: letter_row = 5'b10001;
                        6: letter_row = 5'b10001;
                    endcase
                end

                4'd2: begin
                    case (row)
                        0: letter_row = 5'b10001;
                        1: letter_row = 5'b11011;
                        2: letter_row = 5'b10101;
                        3: letter_row = 5'b10101;
                        4: letter_row = 5'b10001;
                        5: letter_row = 5'b10001;
                        6: letter_row = 5'b10001;
                    endcase
                end

                4'd3: begin
                    case (row)
                        0: letter_row = 5'b11111;
                        1: letter_row = 5'b10000;
                        2: letter_row = 5'b10000;
                        3: letter_row = 5'b11110;
                        4: letter_row = 5'b10000;
                        5: letter_row = 5'b10000;
                        6: letter_row = 5'b11111;
                    endcase
                end

                4'd5: begin
                    case (row)
                        0: letter_row = 5'b01110;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10001;
                        3: letter_row = 5'b10001;
                        4: letter_row = 5'b10001;
                        5: letter_row = 5'b10001;
                        6: letter_row = 5'b01110;
                    endcase
                end

                4'd6: begin
                    case (row)
                        0: letter_row = 5'b10001;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10001;
                        3: letter_row = 5'b10001;
                        4: letter_row = 5'b01010;
                        5: letter_row = 5'b01010;
                        6: letter_row = 5'b00100;
                    endcase
                end

                4'd7: begin
                    case (row)
                        0: letter_row = 5'b11110;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10001;
                        3: letter_row = 5'b11110;
                        4: letter_row = 5'b10100;
                        5: letter_row = 5'b10010;
                        6: letter_row = 5'b10001;
                    endcase
                end

                4'd8: begin
                    case (row)
                        0: letter_row = 5'b10001;
                        1: letter_row = 5'b10001;
                        2: letter_row = 5'b10001;
                        3: letter_row = 5'b11111;
                        4: letter_row = 5'b10001;
                        5: letter_row = 5'b10001;
                        6: letter_row = 5'b10001;
                    endcase
                end

                4'd9: begin
                    case (row)
                        0: letter_row = 5'b11111;
                        1: letter_row = 5'b00100;
                        2: letter_row = 5'b00100;
                        3: letter_row = 5'b00100;
                        4: letter_row = 5'b00100;
                        5: letter_row = 5'b00100;
                        6: letter_row = 5'b11111;
                    endcase
                end

                default: letter_row = 5'b00000;
            endcase
        end
    endfunction

    // Mappa le lettere della scritta GAME OVER.
    function automatic logic [3:0] game_over_char(input integer index);
        begin
            case (index)
                0: game_over_char = 4'd0;
                1: game_over_char = 4'd1;
                2: game_over_char = 4'd2;
                3: game_over_char = 4'd3;
                4: game_over_char = 4'd4;
                5: game_over_char = 4'd5;
                6: game_over_char = 4'd6;
                7: game_over_char = 4'd3;
                default: game_over_char = 4'd7;
            endcase
        end
    endfunction

    always_comb begin

        sprite_x = 0;
        sprite_y = 0;
        sprite_row = 22'b0;
        dino_pixel = 0;
        dino_light_pixel = 0;

        terrain_detail_pixel = 1'b0;
        terrain_x_sum = 11'd0;
        terrain_world_x = 10'd0;
        terrain_pattern_x = 7'd0;
        cloud_x_sum = 11'd0;
        cloud_world_x = 10'd0;
        cloud_rel_x = 6'd0;
        cloud_pixel = 1'b0;

        terrain_x_sum = {1'b0, pixel_x} + {1'b0, terrain_offset};

        if (terrain_x_sum >= 11'd640)
            terrain_world_x = terrain_x_sum - 11'd640;
        else
            terrain_world_x = terrain_x_sum[9:0];

        terrain_pattern_x = terrain_world_x[6:0];

        // Le nuvole scorrono lentamente rispetto al terreno.
        cloud_x_sum = {1'b0, pixel_x} + {1'b0, cloud_offset};
        if (cloud_x_sum >= 11'd640)
            cloud_world_x = cloud_x_sum - 11'd640;
        else
            cloud_world_x = cloud_x_sum[9:0];

        // Nuvola 1.
        if (cloud_world_x >= 10'd90 &&
            cloud_world_x < 10'd136 &&
            pixel_y >= 10'd55 && pixel_y < 10'd69) begin
            cloud_rel_x = cloud_world_x - 10'd90;
            if (cloud_shape(cloud_rel_x, pixel_y - 10'd55))
                cloud_pixel = 1'b1;
        end

        // Nuvola 2.
        if (cloud_world_x >= 10'd300 &&
            cloud_world_x < 10'd346 &&
            pixel_y >= 10'd91 && pixel_y < 10'd105) begin
            cloud_rel_x = cloud_world_x - 10'd300;
            if (cloud_shape(cloud_rel_x, pixel_y - 10'd91))
                cloud_pixel = 1'b1;
        end

        // Nuvola 3.
        if (cloud_world_x >= 10'd520 &&
            cloud_world_x < 10'd566 &&
            pixel_y >= 10'd43 && pixel_y < 10'd57) begin
            cloud_rel_x = cloud_world_x - 10'd520;
            if (cloud_shape(cloud_rel_x, pixel_y - 10'd43))
                cloud_pixel = 1'b1;
        end

        if (pixel_y >= 349 && pixel_y <= 359) begin
            if (terrain_pattern_x >= 7'd12 &&
                terrain_pattern_x <= 7'd19 &&
                pixel_y == 10'd352)
                terrain_detail_pixel = 1'b1;

            if (terrain_pattern_x >= 7'd43 &&
                terrain_pattern_x <= 7'd46 &&
                pixel_y >= 10'd350 &&
                pixel_y <= 10'd351)
                terrain_detail_pixel = 1'b1;

            if (terrain_pattern_x >= 7'd83 &&
                terrain_pattern_x <= 7'd85 &&
                pixel_y == 10'd355)
                terrain_detail_pixel = 1'b1;

            if (terrain_pattern_x >= 7'd105 &&
                terrain_pattern_x <= 7'd111 &&
                pixel_y == 10'd353)
                terrain_detail_pixel = 1'b1;
        end

        pixel_y_signed = $signed({2'b00, pixel_y});

        cactus_rel_x0 = $signed({7'b0, pixel_x}) -
                        $signed({cactus_x0[15], cactus_x0});
        cactus_rel_x1 = $signed({7'b0, pixel_x}) -
                        $signed({cactus_x1[15], cactus_x1});
        cactus_rel_x2 = $signed({7'b0, pixel_x}) -
                        $signed({cactus_x2[15], cactus_x2});

        cactus_dark_pixel = 1'b0;
        cactus_light_pixel = 1'b0;
        cactus_sprite_x = 7'd0;
        cactus_sprite_y = 6'd0;
        cactus_sprite_color = 2'b00;

        ptero_rel_x = $signed({1'b0, pixel_x}) - ptero_x;
        ptero_pixel = 0;
        ptero_dark_pixel = 0;
        ptero_light_pixel = 0;
        ptero_sprite_x = 0;
        ptero_sprite_y = 0;
        ptero_sprite_color = 2'b00;

        trex_sprite_x = 0;
        trex_sprite_y = 0;
        trex_sprite_color = 2'b00;
        trex_duck_sprite_x = 0;
        trex_duck_sprite_y = 0;
        trex_duck_sprite_color = 2'b00;

        score_bcd = bin_to_bcd(score);
        high_score_bcd = bin_to_bcd(high_score);

        digit_value = 0;
        digit_segments = 0;
        score_pixel = 0;
        high_score_pixel = 0;
        start_indicator_pixel = 0;

        // Luna e stelle scorrono con le nuvole.
        moon_dx = cloud_world_x - 10'd420;
        moon_dy = pixel_y - 10'd55;
        moon_bits = moon_row(moon_dy[5:1]);
        moon_pixel = 1'b0;

        if (cloud_world_x >= 10'd420 && cloud_world_x < 10'd460 &&
            pixel_y >= 10'd55 && pixel_y < 10'd95)
            moon_pixel = moon_bits[5'd19 - moon_dx[5:1]];

        star_pixel =
            star(cloud_world_x, pixel_y, 10'd60,  10'd70) ||
            star(cloud_world_x, pixel_y, 10'd225, 10'd50) ||
            star(cloud_world_x, pixel_y, 10'd380, 10'd120) ||
            star(cloud_world_x, pixel_y, 10'd590, 10'd105);
        game_over_pixel = 0;
        hi_label_pixel = 0;

        overlay_char = 0;
        overlay_row = 0;
        hi_char = 0;
        hi_row = 0;

        digit_index = 0;
        digit_x = 0;
        digit_y = 0;

        hi_digit_index = 0;
        hi_digit_x = 0;
        hi_digit_y = 0;

        overlay_index = 0;
        overlay_x = 0;
        overlay_y = 0;

        hi_char_index = 0;
        hi_x = 0;
        hi_y = 0;


        // T-Rex abbassato: dimensione originale 59 x 25 pixel.
        // Stessa scala pixel dello sprite in piedi.
        // Bordo sinistro X=90, piedi a Y=359.
        if (dino_duck &&
            dino_y == 11'sd312 &&
            pixel_x >= 90 && pixel_x < 149 &&
            pixel_y_signed >= 11'sd335 &&
            pixel_y_signed < 11'sd360) begin

            trex_duck_sprite_x = pixel_x - 10'd90;
            trex_duck_sprite_y = pixel_y_signed - 12'sd335;

            trex_duck_sprite_color = trex_duck_sprite_pixel(
                dino_run_frame,
                trex_duck_sprite_x,
                trex_duck_sprite_y
            );

            if (trex_duck_sprite_color == 2'b01)
                dino_pixel = 1'b1;

            if (trex_duck_sprite_color == 2'b10)
                dino_light_pixel = 1'b1;
        end


        // T-Rex animato a terra: 44 x 48 pixel.
        if (!dino_duck &&
            dino_y == 11'sd312 &&
            pixel_x >= 90 && pixel_x < 134 &&
            pixel_y_signed >= dino_y &&
            pixel_y_signed < (dino_y + 11'sd48)) begin

            trex_sprite_x = pixel_x - 10'd90;
            trex_sprite_y = pixel_y_signed - dino_y;

            trex_sprite_color = trex_sprite_pixel(
                dino_run_frame,
                trex_sprite_x,
                trex_sprite_y
            );

            if (trex_sprite_color == 2'b01)
                dino_pixel = 1'b1;

            if (trex_sprite_color == 2'b10)
                dino_light_pixel = 1'b1;
        end

        // T-Rex: 22 x 24, ingrandito 2x.
        if (!dino_duck &&
            dino_y != 11'sd312 &&
            pixel_x >= 90 && pixel_x < 134 &&
            pixel_y_signed >= dino_y &&
            pixel_y_signed < (dino_y + 11'sd48)) begin

            sprite_x = (pixel_x - 90) >> 1;
            sprite_y = (pixel_y_signed - dino_y) >>> 1;

            case (sprite_y)
                5'd0:  sprite_row = 22'b0000000000011111111110;
                5'd1:  sprite_row = 22'b0000000000111111111111;
                5'd2:  sprite_row = 22'b0000000000111011111111;
                5'd3:  sprite_row = 22'b0000000000111111111111;
                5'd4:  sprite_row = 22'b0000000000111111111111;
                5'd5:  sprite_row = 22'b0000000000111111000000;
                5'd6:  sprite_row = 22'b0000000000111111111100;
                5'd7:  sprite_row = 22'b1000000001111111000000;
                5'd8:  sprite_row = 22'b1000000011111111000000;
                5'd9:  sprite_row = 22'b1100000111111111110000;
                5'd10: sprite_row = 22'b1110001111111111010000;
                5'd11: sprite_row = 22'b1111111111111111000000;
                5'd12: sprite_row = 22'b1111111111111111000000;
                5'd13: sprite_row = 22'b0111111111111110000000;
                5'd14: sprite_row = 22'b0011111111111110000000;
                5'd15: sprite_row = 22'b0001111111111100000000;
                5'd16: sprite_row = 22'b0000111111111000000000;
                5'd17: sprite_row = 22'b0000011110111000000000;
                5'd18: sprite_row = 22'b0000011100011000000000;
                5'd19: sprite_row = 22'b0000011000011000000000;
                5'd20: sprite_row = 22'b0000011000011000000000;
                5'd21: sprite_row = 22'b0000011000011000000000;
                5'd22: sprite_row = 22'b0000011100011100000000;
                5'd23: sprite_row = 22'b0000000000000000000000;
                default: sprite_row = 22'b0;
            endcase

            dino_pixel = sprite_row[21 - sprite_x];
        end

        // Cactus originali Chrome Dino: tre gruppi indipendenti.
        if (!cactus_small0 && cactus_rel_x0 >= 0 &&
            ((cactus_kind0 == 2'd1 && cactus_rel_x0 < 25) ||
             (cactus_kind0 == 2'd2 && cactus_rel_x0 < 49) ||
             (cactus_kind0 == 2'd3 && cactus_rel_x0 < 68)) &&
            pixel_y >= 310 && pixel_y < 360) begin

            cactus_sprite_x = cactus_rel_x0[6:0];
            cactus_sprite_y = pixel_y - 10'd310;
            cactus_sprite_color = cactus_sprite_pixel(
                cactus_kind0, cactus_sprite_x, cactus_sprite_y
            );

            if (cactus_sprite_color == 2'b01)
                cactus_dark_pixel = 1'b1;
            else if (cactus_sprite_color == 2'b10)
                cactus_light_pixel = 1'b1;
        end

        if (!cactus_small1 && cactus_rel_x1 >= 0 &&
            ((cactus_kind1 == 2'd1 && cactus_rel_x1 < 25) ||
             (cactus_kind1 == 2'd2 && cactus_rel_x1 < 49) ||
             (cactus_kind1 == 2'd3 && cactus_rel_x1 < 68)) &&
            pixel_y >= 310 && pixel_y < 360) begin

            cactus_sprite_x = cactus_rel_x1[6:0];
            cactus_sprite_y = pixel_y - 10'd310;
            cactus_sprite_color = cactus_sprite_pixel(
                cactus_kind1, cactus_sprite_x, cactus_sprite_y
            );

            if (cactus_sprite_color == 2'b01)
                cactus_dark_pixel = 1'b1;
            else if (cactus_sprite_color == 2'b10)
                cactus_light_pixel = 1'b1;
        end

        if (!cactus_small2 && cactus_rel_x2 >= 0 &&
            ((cactus_kind2 == 2'd1 && cactus_rel_x2 < 25) ||
             (cactus_kind2 == 2'd2 && cactus_rel_x2 < 49) ||
             (cactus_kind2 == 2'd3 && cactus_rel_x2 < 68)) &&
            pixel_y >= 310 && pixel_y < 360) begin

            cactus_sprite_x = cactus_rel_x2[6:0];
            cactus_sprite_y = pixel_y - 10'd310;
            cactus_sprite_color = cactus_sprite_pixel(
                cactus_kind2, cactus_sprite_x, cactus_sprite_y
            );

            if (cactus_sprite_color == 2'b01)
                cactus_dark_pixel = 1'b1;
            else if (cactus_sprite_color == 2'b10)
                cactus_light_pixel = 1'b1;
        end

        if ((cactus_small0 &&
             small_group(cactus_rel_x0, cactus_kind0, pixel_y)) ||
            (cactus_small1 &&
             small_group(cactus_rel_x1, cactus_kind1, pixel_y)) ||
            (cactus_small2 &&
             small_group(cactus_rel_x2, cactus_kind2, pixel_y)))
            cactus_dark_pixel = 1'b1;

        // Pterodattilo originale Chrome Dino: 46 x 40 pixel.
        if (ptero_rel_x >= 0 &&
            ptero_rel_x < 46 &&
            pixel_y >= ptero_y &&
            pixel_y < (ptero_y + 10'd40)) begin

            ptero_sprite_x = ptero_rel_x[5:0];
            ptero_sprite_y = pixel_y - ptero_y;

            ptero_sprite_color =
                ptero_sprite_pixel(
                    ptero_wing,
                    ptero_sprite_x,
                    ptero_sprite_y
                );

            if (ptero_sprite_color == 2'b01)
                ptero_dark_pixel = 1'b1;

            if (ptero_sprite_color == 2'b10)
                ptero_light_pixel = 1'b1;
        end

        ptero_pixel =
            ptero_dark_pixel || ptero_light_pixel;

        // Punteggio corrente: ultima sequenza a destra.
        if (pixel_x >= 550 && pixel_x < 610 &&
            pixel_y >= 20 && pixel_y < 38) begin

            digit_index = (pixel_x - 550) / 12;
            digit_x = (pixel_x - 550) % 12;
            digit_y = pixel_y - 20;

            case (digit_index)
                0: digit_value = score_bcd[19:16];
                1: digit_value = score_bcd[15:12];
                2: digit_value = score_bcd[11:8];
                3: digit_value = score_bcd[7:4];
                4: digit_value = score_bcd[3:0];
                default: digit_value = 0;
            endcase

            digit_segments = digit_font(digit_value);

            if (digit_segments[6] &&
                digit_x >= 2 && digit_x <= 9 &&
                digit_y >= 1 && digit_y <= 3)
                score_pixel = 1'b1;

            if (digit_segments[5] &&
                digit_x >= 1 && digit_x <= 3 &&
                digit_y >= 3 && digit_y <= 8)
                score_pixel = 1'b1;

            if (digit_segments[4] &&
                digit_x >= 8 && digit_x <= 10 &&
                digit_y >= 3 && digit_y <= 8)
                score_pixel = 1'b1;

            if (digit_segments[3] &&
                digit_x >= 2 && digit_x <= 9 &&
                digit_y >= 8 && digit_y <= 10)
                score_pixel = 1'b1;

            if (digit_segments[2] &&
                digit_x >= 1 && digit_x <= 3 &&
                digit_y >= 10 && digit_y <= 15)
                score_pixel = 1'b1;

            if (digit_segments[1] &&
                digit_x >= 8 && digit_x <= 10 &&
                digit_y >= 10 && digit_y <= 15)
                score_pixel = 1'b1;

            if (digit_segments[0] &&
                digit_x >= 2 && digit_x <= 9 &&
                digit_y >= 15 && digit_y <= 17)
                score_pixel = 1'b1;
        end

        // Record personale: prima sequenza numerica dopo HI.
        if (pixel_x >= 480 && pixel_x < 540 &&
            pixel_y >= 20 && pixel_y < 38) begin

            hi_digit_index = (pixel_x - 480) / 12;
            hi_digit_x = (pixel_x - 480) % 12;
            hi_digit_y = pixel_y - 20;

            case (hi_digit_index)
                0: digit_value = high_score_bcd[19:16];
                1: digit_value = high_score_bcd[15:12];
                2: digit_value = high_score_bcd[11:8];
                3: digit_value = high_score_bcd[7:4];
                4: digit_value = high_score_bcd[3:0];
                default: digit_value = 0;
            endcase

            digit_segments = digit_font(digit_value);

            if (digit_segments[6] &&
                hi_digit_x >= 2 && hi_digit_x <= 9 &&
                hi_digit_y >= 1 && hi_digit_y <= 3)
                high_score_pixel = 1'b1;

            if (digit_segments[5] &&
                hi_digit_x >= 1 && hi_digit_x <= 3 &&
                hi_digit_y >= 3 && hi_digit_y <= 8)
                high_score_pixel = 1'b1;

            if (digit_segments[4] &&
                hi_digit_x >= 8 && hi_digit_x <= 10 &&
                hi_digit_y >= 3 && hi_digit_y <= 8)
                high_score_pixel = 1'b1;

            if (digit_segments[3] &&
                hi_digit_x >= 2 && hi_digit_x <= 9 &&
                hi_digit_y >= 8 && hi_digit_y <= 10)
                high_score_pixel = 1'b1;

            if (digit_segments[2] &&
                hi_digit_x >= 1 && hi_digit_x <= 3 &&
                hi_digit_y >= 10 && hi_digit_y <= 15)
                high_score_pixel = 1'b1;

            if (digit_segments[1] &&
                hi_digit_x >= 8 && hi_digit_x <= 10 &&
                hi_digit_y >= 10 && hi_digit_y <= 15)
                high_score_pixel = 1'b1;

            if (digit_segments[0] &&
                hi_digit_x >= 2 && hi_digit_x <= 9 &&
                hi_digit_y >= 15 && hi_digit_y <= 17)
                high_score_pixel = 1'b1;
        end

        // Etichetta HI prima del record.
        if (pixel_x >= 450 && pixel_x < 474 &&
            pixel_y >= 20 && pixel_y < 38) begin

            hi_char_index = (pixel_x - 450) / 12;
            hi_x = ((pixel_x - 450) % 12) / 2;
            hi_y = ((pixel_y - 20) * 7) / 18;

            if (hi_char_index == 0)
                hi_char = 4'd8;
            else
                hi_char = 4'd9;

            hi_row = letter_row(hi_char, hi_y[2:0]);

            if (hi_x < 5 && hi_row[4-hi_x])
                hi_label_pixel = 1'b1;
        end

        // Testo GAME OVER al centro dello schermo.
        if (game_over &&
            pixel_x >= 212 && pixel_x < 428 &&
            pixel_y >= 210 && pixel_y < 238) begin

            overlay_index = (pixel_x - 212) / 24;
            overlay_x = ((pixel_x - 212) % 24) / 4;
            overlay_y = (pixel_y - 210) / 4;

            overlay_char = game_over_char(overlay_index);
            overlay_row = letter_row(overlay_char, overlay_y[2:0]);

            if (overlay_x < 5 && overlay_row[4-overlay_x])
                game_over_pixel = 1'b1;
        end

        if (pixel_x >= 20 && pixel_x < 40 &&
            pixel_y >= 30 && pixel_y < 50)
            start_indicator_pixel = 1'b1;

        red   = 8'hFF;
        green = 8'hFF;
        blue  = 8'hFF;

        if (video_active) begin

            if (pixel_y == 347) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Di notte: luna e stelle (grigio, poi invertito).
            if (night && (moon_pixel || star_pixel)) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Nuvole grigio chiaro.
            if (cloud_pixel) begin
                red   = 8'hD8;
                green = 8'hD8;
                blue  = 8'hD8;
            end

            if (dino_pixel || terrain_detail_pixel ||
                cactus_dark_pixel || ptero_dark_pixel ||
                score_pixel || high_score_pixel ||
                hi_label_pixel) begin

                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            if (ptero_light_pixel || dino_light_pixel ||
                cactus_light_pixel) begin
                red   = 8'hF7;
                green = 8'hF7;
                blue  = 8'hF7;
            end

            if (game_over_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Modalita' notte: inverte tutta la scena.
            if (night) begin
                red   = ~red;
                green = ~green;
                blue  = ~blue;
            end

            if (start_indicator_pixel) begin
                if (game_started) begin
                    red   = 8'h00;
                    green = 8'hC0;
                    blue  = 8'h00;
                end
                else begin
                    red   = 8'hC0;
                    green = 8'h00;
                    blue  = 8'h00;
                end
            end

        end
        else begin
            red   = 8'h00;
            green = 8'h00;
            blue  = 8'h00;
        end
    end

endmodule
