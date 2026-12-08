module spi_master (
    // System Signals 
    input wire clk,           
    input wire rst_n,         
    input wire start_tx,      
    input wire [7:0] data_in, 

    // SPI Bus Signals 
    output reg sclk,          
    output reg mosi,          
    input wire miso,          
    output reg ss,            

    // Status Signals 
    output reg tx_done        
);

    // FSM State Definitions 
    localparam IDLE     = 2'b00;
    localparam START    = 2'b01;
    localparam TRANSFER = 2'b10;
    localparam DONE     = 2'b11;

    // Internal Registers 
    reg [1:0] state;       
    reg [2:0] bit_cnt;     
    reg [7:0] shift_reg;   

    // FSM Logic (The Brain)
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            mosi <= 1'b0;
            sclk <= 1'b0;
            ss <= 1'b1;       
            tx_done <= 1'b0;
            bit_cnt <= 3'd0;
            shift_reg <= 8'd0;
        end else begin
            case (state)
                IDLE: begin
                    ss <= 1'b1;       
                    tx_done <= 1'b0;  
                    sclk <= 1'b0;     
                    
                    if (start_tx == 1'b1) begin
                        shift_reg <= data_in; 
                        state <= START;       
                    end
                end

                START: begin
                    ss <= 1'b0;         
                    state <= TRANSFER;  
                end

                TRANSFER: begin
                    // THE FIX: Toggle the SPI clock to create the heartbeat!
                    sclk <= ~sclk; 
                    
                    mosi <= shift_reg[7]; 
                    shift_reg <= {shift_reg[6:0], 1'b0}; 

                    if (bit_cnt == 3'd7) begin
                        state <= DONE;   
                        bit_cnt <= 3'd0; 
                    end else begin
                        bit_cnt <= bit_cnt + 1; 
                    end
                end

                DONE: begin
                    ss <= 1'b1;       
                    tx_done <= 1'b1;  
                    state <= IDLE;    
                end

                default: state <= IDLE; 
            endcase
        end
    end
endmodule

module spi_slave (
    // System Reset
    input wire rst_n,

    // SPI Bus Signals (From the Master)
    input wire sclk,          // We listen to the Master's clock
    input wire mosi,          // We read data from here
    input wire ss,            // Master pulls this low to wake us up
    output reg miso,          // We send data back here

    // Data Interface
    input wire [7:0] tx_data, // The byte the Slave wants to send back
    output reg [7:0] rx_data, // The byte the Slave received
    output reg rx_done        // High when we successfully receive a full byte
);

    reg [2:0] bit_cnt;
    reg [7:0] shift_reg;

    // --------------------------------------------------
    // Block 1: Receiving Data (Triggered by SCLK Rising Edge)
    // --------------------------------------------------
    always @(posedge sclk or negedge rst_n) begin
        if (!rst_n) begin
            rx_data <= 8'd0;
            rx_done <= 1'b0;
            bit_cnt <= 3'd0;
            shift_reg <= 8'd0;
        end else if (ss == 1'b0) begin // ONLY act if the Master selected us!
            // Shift the register left, and pull in the new MOSI bit on the right
            shift_reg <= {shift_reg[6:0], mosi}; 
            
            if (bit_cnt == 3'd7) begin
                rx_data <= {shift_reg[6:0], mosi}; // Save the final byte!
                rx_done <= 1'b1;                   // Flag that we are done
                bit_cnt <= 3'd0;
            end else begin
                rx_done <= 1'b0;
                bit_cnt <= bit_cnt + 1;
            end
        end
    end

    // --------------------------------------------------
    // Block 2: Transmitting Data (Triggered by SCLK Falling Edge)
    // --------------------------------------------------
    // In SPI Mode 0, we shift data out on the falling edge so it is 
    // stable for the Master to read on the next rising edge.
    always @(negedge sclk or negedge rst_n) begin
        if (!rst_n) begin
            miso <= 1'b0;
        end else if (ss == 1'b0) begin
            // Output the correct bit from our transmit data
            miso <= tx_data[7 - bit_cnt]; 
        end else begin
            miso <= 1'b0; // If not selected, output 0
        end
    end

endmodule