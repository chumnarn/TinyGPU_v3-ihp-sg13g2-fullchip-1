// SPDX-License-Identifier: Apache-2.0
// Standalone IHP SG13G2 full-chip wrapper for TinyGPU_v3.
`default_nettype none

module tinygpu_chip_top (
`ifdef USE_POWER_PINS
    inout wire VDD,
    inout wire VSS,
    inout wire IOVDD,
    inout wire IOVSS,
`endif
    inout wire clk_PAD,
    inout wire rst_n_PAD,
    inout wire [2:0] cfg_latency_PAD,
    inout wire gamepad_latch_PAD,
    inout wire gamepad_clk_PAD,
    inout wire gamepad_data_PAD,
    inout wire [7:0] vga_PAD,
    inout wire [7:0] qspi_PAD
);
    wire clk_core;
    wire rst_n_core;
    wire [7:0] ui_in;
    wire [7:0] uo_out;
    wire [7:0] uio_in;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;

    // Two pads per rail. The Chip flow places these named instances in the ring.
    (* keep *) sg13g2_IOPadVdd   vdd_pad_0   (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadVdd   vdd_pad_1   (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadVss   vss_pad_0   (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadVss   vss_pad_1   (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadIOVdd iovdd_pad_0 (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadIOVdd iovdd_pad_1 (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadIOVss iovss_pad_0 (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);
    (* keep *) sg13g2_IOPadIOVss iovss_pad_1 (`ifdef USE_POWER_PINS .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS) `endif);

    sg13g2_IOPadIn clk_pad (
`ifdef USE_POWER_PINS
        .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
        .pad(clk_PAD), .p2c(clk_core));
    sg13g2_IOPadIn rst_n_pad (
`ifdef USE_POWER_PINS
        .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
        .pad(rst_n_PAD), .p2c(rst_n_core));

    genvar i;
    generate
        for (i = 0; i < 3; i = i + 1) begin : cfg_pads
            sg13g2_IOPadIn input_pad (
`ifdef USE_POWER_PINS
                .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
                .pad(cfg_latency_PAD[i]), .p2c(ui_in[i]));
        end
    endgenerate
    assign ui_in[3] = 1'b0;

    sg13g2_IOPadIn gamepad_latch_pad (
`ifdef USE_POWER_PINS
        .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
        .pad(gamepad_latch_PAD), .p2c(ui_in[4]));
    sg13g2_IOPadIn gamepad_clk_pad (
`ifdef USE_POWER_PINS
        .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
        .pad(gamepad_clk_PAD), .p2c(ui_in[5]));
    sg13g2_IOPadIn gamepad_data_pad (
`ifdef USE_POWER_PINS
        .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
        .pad(gamepad_data_PAD), .p2c(ui_in[6]));
    assign ui_in[7] = 1'b0;

    generate
        for (i = 0; i < 8; i = i + 1) begin : vga_pads
            sg13g2_IOPadOut16mA output_pad (
`ifdef USE_POWER_PINS
                .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
                .pad(vga_PAD[i]), .c2p(uo_out[i]));
        end
        for (i = 0; i < 8; i = i + 1) begin : qspi_pads
            sg13g2_IOPadInOut16mA bidir_pad (
`ifdef USE_POWER_PINS
                .iovdd(IOVDD), .iovss(IOVSS), .vdd(VDD), .vss(VSS),
`endif
                .pad(qspi_PAD[i]), .p2c(uio_in[i]),
                .c2p(uio_out[i]), .c2p_en(uio_oe[i]));
        end
    endgenerate

    (* keep *) tt_um_TinyGPU_v3 core (
        .ui_in(ui_in), .uo_out(uo_out),
        .uio_in(uio_in), .uio_out(uio_out), .uio_oe(uio_oe),
        .ena(1'b1), .clk(clk_core), .rst_n(rst_n_core)
    );
endmodule

`default_nettype wire
