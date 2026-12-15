
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    logic dino_pixel;
    logic dino_eye;

    always_comb begin

        // Sagoma del dinosauro
        dino_pixel = 1'b0;
        dino_eye   = 1'b0;

        // Corpo
        if (pixel_x >= 100 && pixel_x <= 119 &&
            pixel_y >= 327 && pixel_y <= 346)
            dino_pixel = 1'b1;

        // Testa e collo
        if (pixel_x >= 112 && pixel_x <= 124 &&
            pixel_y >= 316 && pixel_y <= 332)
            dino_pixel = 1'b1;

        // Muso
        if (pixel_x >= 121 && pixel_x <= 130 &&
            pixel_y >= 320 && pixel_y <= 326)
            dino_pixel = 1'b1;

        // Coda
        if (pixel_x >= 91 && pixel_x <= 102 &&
            pixel_y >= 332 && pixel_y <= 337)
            dino_pixel = 1'b1;

        // Gamba posteriore
        if (pixel_x >= 102 && pixel_x <= 107 &&
            pixel_y >= 345 && pixel_y <= 359)
            dino_pixel = 1'b1;

        // Gamba anteriore
        if (pixel_x >= 115 && pixel_x <= 121 &&
            pixel_y >= 345 && pixel_y <= 359)
            dino_pixel = 1'b1;

        // Occhio
        if (pixel_x == 121 && pixel_y == 319)
            dino_eye = 1'b1;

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

            // Occhio bianco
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
