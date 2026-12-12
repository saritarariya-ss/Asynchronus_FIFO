//--------------DESCRIPTION--------------
// This is a testbench for the FIFO module.
// The testbench generates random data and writes it to the FIFO, 
// then reads it back and compares the results.
//---------------------------------------

`timescale 1ns/1ps

module FIFO_tb();

    parameter DSIZE = 8;          // Data bus size
    parameter ASIZE = 3;          // Address bus size (DEPTH = 8)
    parameter DEPTH = 1 << ASIZE; // Depth of the FIFO memory

    reg  [DSIZE-1:0] wdata;
    wire [DSIZE-1:0] rdata;
    wire wfull, rempty;
    reg  winc, rinc, wclk, rclk, wrst_n, rrst_n;

    // Instantiate DUT
    FIFO #(DSIZE, ASIZE) fifo (
        .rdata(rdata), 
        .wdata(wdata),
        .wfull(wfull),
        .rempty(rempty),
        .winc(winc), 
        .rinc(rinc), 
        .wclk(wclk), 
        .rclk(rclk), 
        .wrst_n(wrst_n), 
        .rrst_n(rrst_n)
    );

    integer i = 0;
    integer seed = 1;

    // --- Self-Checking Reference Scoreboard ---
    reg [DSIZE-1:0] ref_queue [0:255];
    integer wr_cnt = 0;
    integer rd_cnt = 0;
    integer err_cnt = 0;

    // Clocks: wclk = 100 MHz (10ns), rclk = 50 MHz (20ns)
    always #5  wclk = ~wclk;
    always #10 rclk = ~rclk;

    // Monitor accepted writes on wclk rising edge
    always @(posedge wclk) begin
        if (wrst_n && winc && !wfull) begin
            ref_queue[wr_cnt] = wdata;
            $display("[%0t ns] WRITE Accepted | Data = 0x%0h | Total Writes = %0d", $time, wdata, wr_cnt + 1);
            wr_cnt = wr_cnt + 1;
        end else if (wrst_n && winc && wfull) begin
            $display("[%0t ns] WRITE Blocked  | FIFO FULL (Data 0x%0h ignored)", $time, wdata);
        end
    end

    // Monitor accepted reads on rclk rising edge
    always @(posedge rclk) begin
        if (rrst_n && rinc && !rempty) begin
            if (rdata !== ref_queue[rd_cnt]) begin
                $display("[%0t ns] ERROR! Read #%0d: Expected 0x%0h, Got 0x%0h", $time, rd_cnt + 1, ref_queue[rd_cnt], rdata);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[%0t ns] READ  Matched  | Data = 0x%0h | Total Reads  = %0d", $time, rdata, rd_cnt + 1);
            end
            rd_cnt = rd_cnt + 1;
        end else if (rrst_n && rinc && rempty) begin
            $display("[%0t ns] READ  Blocked  | FIFO EMPTY (Underflow prevented)", $time);
        end
    end

    initial begin
        wclk = 0; rclk = 0;
        wrst_n = 1; rrst_n = 1;
        winc = 0; rinc = 0; wdata = 0;

        // Reset Sequence
        #40 wrst_n = 0; rrst_n = 0;
        #40 wrst_n = 1; rrst_n = 1;
        $display("\n=== RESET RELEASED AT %0t ns (rempty=%b, wfull=%b) ===", $time, rempty, wfull);

        // TEST CASE 1: Simultaneous Write & Read
        $display("\n--- TEST CASE 1: Simultaneous Write & Read ---");
        rinc = 1;
        for (i = 0; i < 10; i = i + 1) begin
            wdata = $random(seed) % 256;
            winc = 1;
            #10;
            winc = 0;
            #10;
        end

        // TEST CASE 2: Fill FIFO completely & test Overflow protection
        $display("\n--- TEST CASE 2: Filling FIFO & Overflow Protection ---");
        rinc = 0;
        winc = 1;
        for (i = 0; i < DEPTH + 3; i = i + 1) begin
            wdata = $random(seed) % 256;
            #10;
        end

        // TEST CASE 3: Drain FIFO completely & test Underflow protection
        $display("\n--- TEST CASE 3: Draining FIFO & Underflow Protection ---");
        winc = 0;
        rinc = 1;
        for (i = 0; i < DEPTH + 3; i = i + 1) begin
            #20;
        end

        // Final Verification Summary
        $display("\n====================================================");
        $display("SUMMARY: Accepted Writes = %0d | Verified Reads = %0d | Errors = %0d", wr_cnt, rd_cnt, err_cnt);
        if (err_cnt == 0 && wr_cnt == rd_cnt && rempty == 1'b1)
            $display("RESULT : PASS - All FIFO & CDC checks succeeded!");
        else
            $display("RESULT : FAIL - Mismatch detected!");
        $display("====================================================\n");

        $finish;
    end

endmodule

//----------------------------EXPLANATION-----------------------------------------------
// The testbench for the FIFO module generates random data and writes it to the FIFO,
// then reads it back and compares the results. The testbench includes three test cases:
// 1. Write data and read it back.
// 2. Write data to make the FIFO full and try to write more data.
// 3. Read data from an empty FIFO and try to read more data. The testbench uses
// clock signals for writing and reading, and includes reset signals to initialize
// the FIFO. The testbench finishes after running the test cases.
//--------------------------------------------------------------------------------------
