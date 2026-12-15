
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,
    input  logic signed [10:0] cactus_x,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic [5:0] sprite_x;
    logic [4:0] sprite_y;
    logic [31:0] sprite_row;
    logic dino_pixel;
    logic dino_detail;

    logic signed [10:0] cactus_rel_x;
    logic cactus_pixel;

    always_comb begin
        sprite_x = 0;
        sprite_y = 0;
        sprite_row = 32'b0;
        dino_pixel = 0;
        dino_detail = 0;

        cactus_rel_x = $signed({1'b0, pixel_x}) - cactus_x;
        cactus_pixel = 0;

        // Sprite T-Rex 32 x 24, ingrandimento 2x
        if (pixel_x >= 80 && pixel_x < 144 &&
            pixel_y >= 312 && pixel_y < 360) begin

            sprite_x = (pixel_x - 80) >> 1;
            sprite_y = (pixel_y - 312) >> 1;

            case (sprite_y)
                5'd0:  sprite_row = 32'h00000000;
                5'd1:  sprite_row = 32'h00000FF0;
                5'd2:  sprite_row = 32'h00003FFC;
                5'd3:  sprite_row = 32'h00003FFC;
                5'd4:  sprite_row = 32'h00003FFC;
                5'd5:  sprite_row = 32'h00003FFC;
                5'd6:  sprite_row = 32'h00003FFF;
                5'd7:  sprite_row = 32'h00003FFF;
                5'd8:  sprite_row = 32'h00007FF8;
                5'd9:  sprite_row = 32'h00007F00;
                5'd10: sprite_row = 32'h00007F00;
                5'd11: sprite_row = 32'h007FFF00;
                5'd12: sprite_row = 32'h01FFFF00;
                5'd13: sprite_row = 32'h0FFFFF80;
                5'd14: sprite_row = 32'h3FFFFFC0;
                5'd15: sprite_row = 32'hFFFFFE00;
                5'd16: sprite_row = 32'h7FFFFE00;
                5'd17: sprite_row = 32'h1FFFFC00;
                5'd18: sprite_row = 32'h007FFC00;
                5'd19: sprite_row = 32'h003C3C00;
                5'd20: sprite_row = 32'h003C3C00;
                5'd21: sprite_row = 32'h003C3C00;
                5'd22: sprite_row = 32'h003C3C00;
                5'd23: sprite_row = 32'h003C3C00;
                default: sprite_row = 32'b0;
            endcase

            dino_pixel = sprite_row[31 - sprite_x];

            // Occhio e bocca
            if ((sprite_x == 26 && sprite_y == 3) ||
                (sprite_x == 30 && sprite_y == 7))
                dino_detail = 1'b1;
        end

        // Cactus: tronco
        if (cactus_rel_x >= 9 && cactus_rel_x <= 15 &&
            pixel_y >= 330 && pixel_y <= 359)
            cactus_pixel = 1'b1;

        // Braccio sinistro
        if (cactus_rel_x >= 4 && cactus_rel_x <= 11 &&
            pixel_y >= 340 && pixel_y <= 345)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 4 && cactus_rel_x <= 8 &&
            pixel_y >= 340 && pixel_y <= 351)
            cactus_pixel = 1'b1;

        // Braccio destro
        if (cactus_rel_x >= 13 && cactus_rel_x <= 20 &&
            pixel_y >= 335 && pixel_y <= 340)
            cactus_pixel = 1'b1;

        if (cactus_rel_x >= 16 && cactus_rel_x <= 20 &&
            pixel_y >= 335 && pixel_y <= 347)
            cactus_pixel = 1'b1;

        // Sfondo bianco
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

            // Occhio e bocca bianchi
            if (dino_detail) begin
                red   = 8'hFF;
                green = 8'hFF;
                blue  = 8'hFF;
            end

        end else begin
            red   = 8'h00;
            green = 8'h00;
            blue  = 8'h00;
        end
    end

endmodule
