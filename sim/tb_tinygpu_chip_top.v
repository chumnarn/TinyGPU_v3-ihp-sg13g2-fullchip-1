`timescale 1ns/1ps
`default_nettype none

module tb_tinygpu_chip_top;
    reg clk_drv = 0;
    reg rst_n_drv = 0;
    reg [2:0] latency_drv = 3'd2;
    reg gamepad_latch_drv = 0;
    reg gamepad_clk_drv = 0;
    reg gamepad_data_drv = 0;
    tri clk = clk_drv;
    tri rst_n = rst_n_drv;
    tri [2:0] latency = latency_drv;
    tri gamepad_latch = gamepad_latch_drv;
    tri gamepad_clk = gamepad_clk_drv;
    tri gamepad_data = gamepad_data_drv;
    wire [7:0] vga;
    tri [7:0] qspi;

    tinygpu_chip_top dut (
        .clk_PAD(clk), .rst_n_PAD(rst_n),
        .cfg_latency_PAD(latency),
        .gamepad_latch_PAD(gamepad_latch),
        .gamepad_clk_PAD(gamepad_clk),
        .gamepad_data_PAD(gamepad_data),
        .vga_PAD(vga), .qspi_PAD(qspi)
    );

    always #19.861 clk_drv = ~clk_drv;

    initial begin
        $dumpfile("build/tinygpu_chip_top.vcd");
        $dumpvars(0, tb_tinygpu_chip_top);
        repeat (4) @(posedge clk);
        rst_n_drv <= 1;
        repeat (1200) @(posedge clk);
        if (^vga === 1'bx) begin
            $display("FAIL: VGA contains X after reset");
            $fatal(1);
        end
        $display("PASS: wrapper elaborated, reset released, VGA=%02x QSPI=%02x", vga, qspi);
        $finish;
    end
endmodule
