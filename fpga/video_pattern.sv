
module video_pattern (
    input  logic [9:0] pixel_x,
    input  logic [9:0] pixel_y,
    input  logic       video_active,

    output logic [7:0] red,
    output logic [7:0] green,
    output logic [7:0] blue
);

    always_comb begin
        red   = 8'h00;
        green = 8'h00;
        blue  = 8'h00;

        if (video_active) begin
            if (pixel_x < 80) begin
                red = 8'hFF;
                green = 8'hFF;
                blue = 8'hFF;
            end
            else if (pixel_x < 160) begin
                red = 8'hFF;
                green = 8'hFF;
            end
            else if (pixel_x < 240) begin
                green = 8'hFF;
                blue = 8'hFF;
            end
            else if (pixel_x < 320) begin
                green = 8'hFF;
            end
            else if (pixel_x < 400) begin
                red = 8'hFF;
                blue = 8'hFF;
            end
            else if (pixel_x < 480) begin
                red = 8'hFF;
            end
            else if (pixel_x < 560) begin
                blue = 8'hFF;
            end
        end
    end

endmodule
