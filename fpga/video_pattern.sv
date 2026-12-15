
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,
    input  logic signed [10:0] cactus_x,
    input  logic signed [10:0] ptero_x,
    input  logic       ptero_wing,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic [4:0] sprite_x;
    logic [4:0] sprite_y;
    logic [21:0] sprite_row;
    logic dino_pixel;

    logic signed [10:0] cactus_rel_x;
    logic cactus_pixel;

    logic signed [10:0] ptero_rel_x;
    logic ptero_pixel;

    always_comb begin
        sprite_x = 0;
        sprite_y = 0;
        sprite_row = 22'b0;
        dino_pixel = 0;

        cactus_rel_x = $signed({1'b0, pixel_x}) - cactus_x;
        cactus_pixel = 0;

        ptero_rel_x = 11'sd39 - ($signed({1'b0, pixel_x}) - ptero_x);
        ptero_pixel = 0;

        // T-Rex originale TEST 013: 22 x 24, ingrandito 2x
        if (pixel_x >= 90 && pixel_x < 134 &&
            pixel_y >= 312 && pixel_y < 360) begin

            sprite_x = (pixel_x - 90) >> 1;
            sprite_y = (pixel_y - 312) >> 1;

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

        // Cactus TEST 013: tronco
        if (cactus_rel_x >= 6 && cactus_rel_x <= 13 &&
            pixel_y >= 316 && pixel_y < 360)
            cactus_pixel = 1'b1;

        // Braccio sinistro
        if (cactus_rel_x >= 0 && cactus_rel_x <= 5 &&
            pixel_y >= 328 && pixel_y <= 331)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 0 && cactus_rel_x <= 3 &&
            pixel_y >= 321 && pixel_y <= 331)
            cactus_pixel = 1'b1;

        // Braccio destro
        if (cactus_rel_x >= 14 && cactus_rel_x <= 19 &&
            pixel_y >= 332 && pixel_y <= 335)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 16 && cactus_rel_x <= 19 &&
            pixel_y >= 325 && pixel_y <= 335)
            cactus_pixel = 1'b1;

        // PTERODATTILO: corpo
        if (ptero_rel_x >= 10 && ptero_rel_x <= 30 &&
            pixel_y >= 294 && pixel_y <= 301)
            ptero_pixel = 1'b1;

        // Testa
        if (ptero_rel_x >= 27 && ptero_rel_x <= 34 &&
            pixel_y >= 290 && pixel_y <= 297)
            ptero_pixel = 1'b1;

        // Becco
        if (ptero_rel_x >= 34 && ptero_rel_x <= 39 &&
            pixel_y >= 292 && pixel_y <= 294)
            ptero_pixel = 1'b1;

        // Coda
        if (ptero_rel_x >= 3 && ptero_rel_x <= 12 &&
            pixel_y >= 295 && pixel_y <= 298)
            ptero_pixel = 1'b1;

        if (ptero_rel_x >= 3 && ptero_rel_x <= 7 &&
            pixel_y >= 292 && pixel_y <= 298)
            ptero_pixel = 1'b1;

        // Ali animate
        if (ptero_wing) begin
            // Ala verso l'alto
            if (ptero_rel_x >= 13 && ptero_rel_x <= 25 &&
                pixel_y >= 281 && pixel_y <= 293)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 17 && ptero_rel_x <= 22 &&
                pixel_y >= 277 && pixel_y <= 285)
                ptero_pixel = 1'b1;
        end
        else begin
            // Ala verso il basso
            if (ptero_rel_x >= 13 && ptero_rel_x <= 25 &&
                pixel_y >= 302 && pixel_y <= 313)
                ptero_pixel = 1'b1;

            if (ptero_rel_x >= 17 && ptero_rel_x <= 22 &&
                pixel_y >= 310 && pixel_y <= 317)
                ptero_pixel = 1'b1;
        end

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

            // Dinosauro
            if (dino_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Cactus
            if (cactus_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Pterodattilo
            if (ptero_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

        end else begin
            red   = 8'h00;
            green = 8'h00;
            blue  = 8'h00;
        end
    end

endmodule
