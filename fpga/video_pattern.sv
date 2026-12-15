
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic [4:0] sprite_x;
    logic [4:0] sprite_y;
    logic [21:0] sprite_row;
    logic dino_pixel;
    logic dino_eye;

    always_comb begin
        sprite_x = 0;
        sprite_y = 0;
        sprite_row = 22'b0;
        dino_pixel = 0;
        dino_eye = 0;

        // Sprite T-Rex 22 x 24, ingrandimento 2x
        if (pixel_x >= 90 && pixel_x < 134 &&
            pixel_y >= 312 && pixel_y < 360) begin

            sprite_x = (pixel_x - 90) >> 1;
            sprite_y = (pixel_y - 312) >> 1;

            case (sprite_y)
                5'd0:  sprite_row = 22'b0000000000000000000000;
                5'd1:  sprite_row = 22'b0000000000001111111000;
                5'd2:  sprite_row = 22'b0000000000001111111000;
                5'd3:  sprite_row = 22'b0000000000001111110111;
                5'd4:  sprite_row = 22'b0000000000001111111111;
                5'd5:  sprite_row = 22'b0000000000001111111111;
                5'd6:  sprite_row = 22'b0000000000001111111111;
                5'd7:  sprite_row = 22'b0000000000011111111000;
                5'd8:  sprite_row = 22'b0000000000011111111000;
                5'd9:  sprite_row = 22'b0000000000011111100000;
                5'd10: sprite_row = 22'b0000000000011111100000;
                5'd11: sprite_row = 22'b0000000111111111100000;
                5'd12: sprite_row = 22'b0000000111111111100000;
                5'd13: sprite_row = 22'b0000000111111111111000;
                5'd14: sprite_row = 22'b0000111111111111111000;
                5'd15: sprite_row = 22'b0011111111111111100000;
                5'd16: sprite_row = 22'b1111111111111111100000;
                5'd17: sprite_row = 22'b0011111111111111100000;
                5'd18: sprite_row = 22'b0000111111111111100000;
                5'd19: sprite_row = 22'b0000000111111111100000;
                5'd20: sprite_row = 22'b0000000011100111000000;
                5'd21: sprite_row = 22'b0000000011100111000000;
                5'd22: sprite_row = 22'b0000000011100111000000;
                5'd23: sprite_row = 22'b0000000011100111000000;
                default: sprite_row = 22'b0;
            endcase

            dino_pixel = sprite_row[21 - sprite_x];

            // Occhio
            if (sprite_x == 18 && sprite_y == 3)
                dino_eye = 1'b1;
        end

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

            // T-Rex
            if (dino_pixel) begin
                red   = 8'h53;
                green = 8'h53;
                blue  = 8'h53;
            end

            // Occhio
            if (dino_eye) begin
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
