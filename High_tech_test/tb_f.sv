`timescale 1ns / 1ps

module tb_brightness_contrast;


    parameter IM_WIDTH           = 8;
    parameter B_WIDTH            = 9;
    parameter K_INT_PART_WIDTH   = 8;
    parameter K_FLOAT_PART_WIDTH = 8;

    logic                                                 clk;
    logic                                                 rst_n;
    logic                                                 valid_in;
    logic [IM_WIDTH - 1                              : 0] x_in;
    logic signed [B_WIDTH - 1                        : 0] b_in;
    logic signed [K_INT_PART_WIDTH + K_FLOAT_PART_WIDTH - 1 : 0] k_in;
    logic [IM_WIDTH - 1                              : 0] y_out;
    logic                                                 valid_out;

    brightness_contrast #(
        .IM_WIDTH          (IM_WIDTH),
        .B_WIDTH           (B_WIDTH),
        .K_INT_PART_WIDTH  (K_INT_PART_WIDTH),
        .K_FLOAT_PART_WIDTH(K_FLOAT_PART_WIDTH)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .valid_in (valid_in),
        .x_in     (x_in),
        .b_in     (b_in),
        .k_in     (k_in),
        .y_out    (y_out),
        .valid_out(valid_out)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // РЕференс
    function automatic logic [IM_WIDTH-1:0] get_expected(int x, int k_fixed, int b);
        int shifted_x;
        int mult_res;
        int shifted_res;
        int final_val;
        
        shifted_x   = x - 128;
        mult_res    = shifted_x * k_fixed;
        shifted_res = mult_res >>> K_FLOAT_PART_WIDTH; 
        final_val   = shifted_res + 128 + b;
        
        if (final_val < 0) return 0;
        if (final_val > 255) return 255;
        return final_val;
    endfunction

    // Тут задерживаю эталонный ответ на два такта
    logic [IM_WIDTH-1:0] expected_delay [0:2];
    logic                valid_delay    [0:2];

    always_ff @(posedge clk or negedge rst_n) begin
        if (~rst_n) begin
            for (int i=0; i<3; i++) begin
                expected_delay[i] <= '0;
                valid_delay[i]    <= '0;
            end
        end else begin

            expected_delay[0] <= valid_in ? get_expected(x_in, k_in, b_in) : '0;
            valid_delay[0]    <= valid_in;
            

            expected_delay[1] <= expected_delay[0];
            valid_delay[1]    <= valid_delay[0];
            
            expected_delay[2] <= expected_delay[1];
            valid_delay[2]    <= valid_delay[1];
        end
    end


    int errors = 0;
    int checked_count = 0;

    always_ff @(posedge clk) begin
        if (rst_n) begin
            if (valid_out !== valid_delay[2]) begin
                $error("Время %0t: Ошибка флага valid! Ожидалось %b, получено %b", $time, valid_delay[2], valid_out);
                errors++;
            end
            else if (valid_out && (y_out !== expected_delay[2])) begin
                $error("Время %0t: Ошибка данных! Ожидалось %0d, получено %0d", $time, expected_delay[2], y_out);
                errors++;
            end
            else if (valid_out) begin
                checked_count++;
            end
        end
    end

    initial begin

        rst_n    = 0;
        valid_in = 0;
        x_in     = 0;
        b_in     = 0;
        k_in     = 0;

        #25 rst_n = 1;
        #10;

        $display("СТАРТ СИМУЛЯЦИИ.......................");
        
        // тест при k = 1.75, b = -17 
        k_in = 448;
        b_in = -17;
        
        $display("Параметры: k = 1.75 , b = -17");

        for (int i = 0; i <= 255; i++) begin
            @(posedge clk);
            valid_in <= 1'b1;
            x_in     <= i;
        end

        @(posedge clk);
        valid_in <= 1'b0;
        x_in     <= '0;

        repeat(10) @(posedge clk);

        $display("ИТОГИ................................");
        $display("Проверено : %0d", checked_count);
        if (errors == 0)
            $display("Успешно");
        else
            $display("Провалено. Найдено ошибок: %0d", errors);
        
        $finish;
    end

endmodule