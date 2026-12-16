
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,
    input  logic signed [10:0] cactus_x,
    input  logic signed [10:0] ptero_x,
    input  logic       ptero_wing,
    input  logic [15:0] score,
    input  logic       game_started,
    input  logic signed [10:0] dino_y,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic [4:0] sprite_x;
    logic [4:0] sprite_y;
    logic [21:0] sprite_row;
    logic dino_pixel;

    logic signed [11:0] pixel_y_signed;

    logic signed [10:0] cactus_rel_x;
    logic cactus_pixel;

    logic signed [10:0] ptero_rel_x;
    logic ptero_pixel;

    logic [19:0] score_bcd;
    logic [3:0] digit_value;
    logic [6:0] digit_segments;
    logic score_pixel;
    logic start_indicator_pixel;

    integer digit_index;
    integer digit_x;
    integer digit_y;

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
                4'd0: digit_font = 7'b1111110;
                4'd1: digit_font = 7'b0110000;
                4'd2: digit_font = 7'b1101101;
                4'd3: digit_font = 7'b1111001;
                4'd4: digit_font = 7'b0110011;
                4'd5: digit_font = 7'b1011011;
                4'd6: digit_font = 7'b1011111;
                4'd7: digit_font = 7'b1110000;
                4'd8: digit_font = 7'b1111111;
                4'd9: digit_font = 7'b1111011;
                default: digit_font = 7'b0000000;
            endcase
        end
    endfunction

    always_comb begin
        sprite_x = 0;
        sprite_y = 0;
        sprite_row = 22'b0;
        dino_pixel = 0;

        pixel_y_signed = $signed({2'b00, pixel_y});

        cactus_rel_x = $signed({1'b0, pixel_x}) - cactus_x;
        cactus_pixel = 0;

        ptero_rel_x = 11'sd39 - ($signed({1'b0, pixel_x}) - ptero_x);
        ptero_pixel = 0;

        score_bcd = bin_to_bcd(score);
        digit_value = 0;
        digit_segments = 0;
        score_pixel = 0;
        start_indicator_pixel = 0;

        digit_index = 0;
        digit_x = 0;
        digit_y = 0;

        // T-Rex: 22 x 24, ingrandito 2x.
        // dino_y rappresenta il bordo superiore dello sprite.
        if (pixel_x >= 90 && pixel_x < 134 &&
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

        // Cactus
        if (cactus_rel_x >= 6 && cactus_rel_x <= 13 &&
            pixel_y >= 316 && pixel_y < 360)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 0 && cactus_rel_x <= 5 &&
            pixel_y >= 328 && pixel_y <= 331)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 0 && cactus_rel_x <= 3 &&
            pixel_y >= 321 && pixel_y <= 331)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 14 && cactus_rel_x <= 19 &&
            pixel_y >= 332 && pixel_y <= 335)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 16 && cactus_rel_x <= 19 &&
            pixel_y >= 325 && pixel_y <= 335)
            cactus_pixel = 1'b1;

        // Pterodattilo: corpo
        if (ptero_rel_x >= 10 && ptero_rel_x <= 30 &&
            pixel_y >= 260 && pixel_y <= 267)
            ptero_pixel = 1'b1;

        // Testa
        if (ptero_rel_x >= 27 && ptero_rel_x <= 34 &&
            pixel_y >= 256 && pixel_y <= 263)
            ptero_pixel = 1'b1;

        // Becco lungo
        if (ptero_rel_x >= 34 && ptero_rel_x <= 39 &&
            pixel_y >= 258 && pixel_y <= 260)
            ptero_pixel = 1'b1;

        // Cresta sulla testa
        if (ptero_rel_x >= 27 && ptero_rel_x <= 31 &&
            pixel_y >= 253 && pixel_y <= 256)
            ptero_pixel = 1'b1;

        // Coda
        if (ptero_rel_x >= 3 && ptero_rel_x <= 12 &&
            pixel_y >= 261 && pixel_y <= 264)
            ptero_pixel = 1'b1;

        if (ptero_rel_x >= 3 && ptero_rel_x <= 7 &&
            pixel_y >= 258 && pixel_y <= 264)
            ptero_pixel = 1'b1;

        // Ali: posizione alta
        if (ptero_wing) begin
            if (ptero_rel_x >= 17 && ptero_rel_x <= 20 &&
                pixel_y >= 241 && pixel_y <= 244)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 14 && ptero_rel_x <= 23 &&
                pixel_y >= 245 && pixel_y <= 249)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 11 && ptero_rel_x <= 26 &&
                pixel_y >= 250 && pixel_y <= 255)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 14 && ptero_rel_x <= 24 &&
                pixel_y >= 256 && pixel_y <= 259)
                ptero_pixel = 1'b1;
        end

        // Ali: posizione bassa
        else begin
            if (ptero_rel_x >= 17 && ptero_rel_x <= 20 &&
                pixel_y >= 268 && pixel_y <= 271)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 14 && ptero_rel_x <= 23 &&
                pixel_y >= 272 && pixel_y <= 276)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 11 && ptero_rel_x <= 26 &&
                pixel_y >= 277 && pixel_y <= 282)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 14 && ptero_rel_x <= 24 &&
                pixel_y >= 283 && pixel_y <= 286)
                ptero_pixel = 1'b1;
        end

        // Punteggio: cinque cifre in alto a destra
        if (pixel_x >= 550 && pixel_x < 610 &&
            pixel_y >= 30 && pixel_y < 48) begin

            digit_index = (pixel_x - 550) / 12;
            digit_x = (pixel_x - 550) % 12;
            digit_y = pixel_y - 30;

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

        // Indicatore stato avvio FPGA
        if (pixel_x >= 20 && pixel_x < 40 &&
            pixel_y >= 30 && pixel_y < 50)
            start_indicator_pixel = 1'b1;

        // Sfondo
        red   = 8'hFF;
        green = 8'hFF;
        blue  = 8'hFF;

        if (video_active) begin

            // Terreno
            if (pixel_y >= 360 && pixel_y <= 361) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Elementi grafici
            if (dino_pixel || cactus_pixel ||
                ptero_pixel || score_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Indicatore: rosso in attesa, verde dopo il comando DS4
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

        end else begin
            red   = 8'h00;
            green = 8'h00;
            blue  = 8'h00;
        end
    end

endmodule
