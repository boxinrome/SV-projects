`timescale 1ns / 1ps
module brightness_contrast# (
	parameter IM_WIDTH           = 8,
	parameter B_WIDTH            = 9,
	parameter K_INT_PART_WIDTH   = 8,
	parameter K_FLOAT_PART_WIDTH = 8
)(
	input                                                        clk,    
	input                                                        rst_n,    
	input                                                        valid_in, 
	input        [IM_WIDTH - 1                              : 0] x_in,
	input        [B_WIDTH - 1                               : 0] b_in,
	input        [K_INT_PART_WIDTH + K_FLOAT_PART_WIDTH - 1 : 0] k_in,
	output logic [IM_WIDTH - 1                              : 0] y_out,
	output logic                                                 valid_out
);

localparam K_WIDTH = K_INT_PART_WIDTH + K_FLOAT_PART_WIDTH;   
localparam SHIFT_VALUE = -9'sd128;
localparam OVF_VALUE = (1 << IM_WIDTH) - 1;  //Параметризуем значение при котором переполнение и константу сдвига.

logic signed [IM_WIDTH : 0] x_signed;          // для последующих операций делаю x знаковым: увеличиваю ширину на 1 и старший бит заполняю нулем, тк х на входе неотрицательный
assign x_signed = {1'b0,x_in};

// Тут обозначаю регистры как бы "первого уровня"
logic valid_in_reg;
logic signed [IM_WIDTH : 0] x_shifted_reg;
logic signed [B_WIDTH - 1 : 0] b_reg;
logic signed [K_WIDTH - 1 : 0] k_reg;

always_ff @(posedge clk or negedge rst_n) begin
	if (~rst_n) begin
		valid_in_reg <= '0;
		x_shifted_reg <= '0;
		b_reg <= '0;
		k_reg <= '0;
	end
	else begin
		valid_in_reg <= valid_in;
		x_shifted_reg <= x_signed + SHIFT_VALUE;       //  x - 128.   складываем их в доп коде. Сделал так, потому что в строках 18,21 явно указал что это знаковые числа.
		b_reg <= $signed(b_in);       // с помощью системнйо команды(почитал - она синтезируема) конвертируем b и k в знаковые и записываем в регистры.
		k_reg <= $signed(k_in);
	end

end
// Эти регистры уже второго уровня, с задержкой в два такта
logic valid_mult_reg;
logic signed [B_WIDTH -1 : 0] b_reg_delayed;
logic signed [IM_WIDTH + K_WIDTH : 0] mult_reg;

always_ff @(posedge clk or negedge rst_n) begin
	if (~rst_n) begin
		valid_mult_reg <= '0;
		b_reg_delayed <= '0;
		mult_reg <= '0;
	end
	else begin
		valid_mult_reg <= valid_in_reg;
		mult_reg <= k_reg*x_shifted_reg;         // k*(x-128)
		b_reg_delayed <= b_reg;
	end
end
//Регистры 3 порядка
logic signed [IM_WIDTH+K_WIDTH : 0 ] final_val;
logic signed [IM_WIDTH + K_WIDTH : 0] shifted_res;

assign shifted_res = mult_reg >>> K_FLOAT_PART_WIDTH;  // округляем, отбрасывая дробную часть.     Кроме к ничего дробного нет, поэтому можно округлить тут
assign final_val = shifted_res - SHIFT_VALUE + b_reg_delayed;     // Это результат вычисления итоговой формулы 

always_ff @(posedge clk or negedge rst_n) begin
	if (~rst_n) begin
		valid_out <='0;
		y_out <='0;
	end
	else begin
		valid_out <= valid_mult_reg;

		if (final_val < 0) // Из условия задания про вывод для чисел меньшх нуля
			y_out <='0;
		else if (final_val > OVF_VALUE)	// Для переполнения
			y_out <= OVF_VALUE[IM_WIDTH-1:0];
		else 
			y_out <= final_val[IM_WIDTH -1 : 0]; // Старший знаковый бит отбрасываем, потому что в строке 77 учтен случай отрицательных значений. 
			// Значит старший просто не берем
		
		
	end

end
endmodule : brightness_contrast