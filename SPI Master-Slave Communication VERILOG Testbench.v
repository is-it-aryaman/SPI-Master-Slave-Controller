module testbench;
    // System Signals
    reg clk;
    reg rst_n;
    
    // CPU to Master Signals
    reg start_tx;
    reg [7:0] master_data_in;
    wire tx_done;
    
    // Slave to CPU Signals (so we can see what the Slave received)
    reg [7:0] slave_tx_data;
    wire [7:0] slave_rx_data;
    wire slave_rx_done;
    
    // The SPI Bus Wires (The physical connections between the chips)
    wire sclk;
    wire mosi;
    wire miso;
    wire ss;
    
    // --------------------------------------------------
    // Instantiate Chip 1: The Master
    // --------------------------------------------------
    spi_master my_master (
        .clk(clk),
        .rst_n(rst_n),
        .start_tx(start_tx),
        .data_in(master_data_in),
        .tx_done(tx_done),
        // Connect to the bus wires
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .ss(ss)
    );
    
    // --------------------------------------------------
    // Instantiate Chip 2: The Slave
    // --------------------------------------------------
    spi_slave my_slave (
        .rst_n(rst_n),
        // Data it wants to send back
        .tx_data(slave_tx_data),
        // Data it receives
        .rx_data(slave_rx_data),
        .rx_done(slave_rx_done),
        // Connect to the bus wires
        .sclk(sclk),
        .mosi(mosi),
        .miso(miso),
        .ss(ss)
    );
    
    // Generate system clock
    always #5 clk = ~clk;
    
    // The Stimulus Sequence
    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, testbench);
        
        // Time = 0: Initialize
        clk = 0;
        rst_n = 0;       
        start_tx = 0;
        
        // Give the Master a message to send (Hex AA = 10101010)
        master_data_in = 8'hAA; 
        
        // Give the Slave a message to send back (Hex 55 = 01010101)
        slave_tx_data = 8'h55;  
        
        #20 rst_n = 1; // Release reset
        
        // Start the transaction
        #20 start_tx = 1;
        #10 start_tx = 0;
        
        #200; // Wait for transaction to finish
        $finish;
    end
endmodule