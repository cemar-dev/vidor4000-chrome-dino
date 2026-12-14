
module tmds_encoder (
    input  logic       clk,
    input  logic       reset,

    input  logic [7:0] data_in,
    input  logic       data_enable,
    input  logic       c0,
    input  logic       c1,

    output logic [9:0] tmds_out
);

    logic [8:0] q_m;
    logic [3:0] ones_qm;
    logic signed [5:0] disparity;

    integer ones_data;
    integer balance;
    integer i;

    always_comb begin
        ones_data = 0;

        for (i = 0; i < 8; i = i + 1)
            ones_data = ones_data + data_in[i];

        q_m = 9'b0;

        if ((ones_data > 4) ||
            ((ones_data == 4) && (data_in[0] == 1'b0))) begin

            q_m[0] = data_in[0];

            for (i = 1; i < 8; i = i + 1)
                q_m[i] = ~(q_m[i-1] ^ data_in[i]);

            q_m[8] = 1'b0;

        end else begin

            q_m[0] = data_in[0];

            for (i = 1; i < 8; i = i + 1)
                q_m[i] = q_m[i-1] ^ data_in[i];

            q_m[8] = 1'b1;
        end

        ones_qm = 0;

        for (i = 0; i < 8; i = i + 1)
            ones_qm = ones_qm + q_m[i];

        balance = ones_qm - 4;
    end

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            disparity <= 0;
            tmds_out  <= 10'b1101010100;
        end else begin

            if (!data_enable) begin

                disparity <= 0;

                case ({c1, c0})
                    2'b00: tmds_out <= 10'b1101010100;
                    2'b01: tmds_out <= 10'b0010101011;
                    2'b10: tmds_out <= 10'b0101010100;
                    2'b11: tmds_out <= 10'b1010101011;
                endcase

            end else begin

                if ((disparity == 0) || (balance == 0)) begin

                    tmds_out[9] <= ~q_m[8];
                    tmds_out[8] <= q_m[8];
                    tmds_out[7:0] <= q_m[8]
                        ? q_m[7:0]
                        : ~q_m[7:0];

                    disparity <= disparity +
                        (q_m[8] ? balance : -balance);

                end else if (
                    ((disparity > 0) && (balance > 0)) ||
                    ((disparity < 0) && (balance < 0))
                ) begin

                    tmds_out[9] <= 1'b1;
                    tmds_out[8] <= q_m[8];
                    tmds_out[7:0] <= ~q_m[7:0];

                    disparity <= disparity +
                        (q_m[8] ? 0 : 2) - balance;

                end else begin

                    tmds_out[9] <= 1'b0;
                    tmds_out[8] <= q_m[8];
                    tmds_out[7:0] <= q_m[7:0];

                    disparity <= disparity -
                        (q_m[8] ? 0 : 2) + balance;

                end
            end
        end
    end

endmodule
