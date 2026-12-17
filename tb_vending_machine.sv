// ============================================================
// Vending Machine FSM - SystemVerilog Verification (SVV)
// Includes: directed tests + SVA assertions + coverage
// EDA Playground: SystemVerilog + ModelSim / Icarus / Xcelium
// ============================================================
`timescale 1ns/1ps
module tb_vending_machine;
logic clk, rst, coin50, coin100;
logic dispense, change;
vending_machine dut (.*);
initial clk = 0;
always #5 clk = ~clk;
// Drive coin on negedge, wait for NEXT posedge (FSM clocks new state),
// then deassert. Task returns AFTER the new state is registered.
task apply_coin(input logic c50, c100);
    @(negedge clk);
    coin50  = c50;
    coin100 = c100;
    @(posedge clk); // FSM clocks: curr_state <- next_state
    @(negedge clk);
    coin50  = 0;
    coin100 = 0;
endtask
task do_reset();
    @(negedge clk);
    rst = 1; coin50 = 0; coin100 = 0;
    @(posedge clk); // FSM clocks reset
    @(negedge clk);
    rst = 0;
endtask
// =========================================================
// SVA ASSERTIONS
// =========================================================
property p_reset_outputs;
    @(posedge clk) rst |=> (!dispense && !change);
endproperty
a_reset_outputs: assert property (p_reset_outputs)
    else $error("[ASSERT FAIL] Reset did not clear outputs");
property p_change_implies_dispense;
    @(posedge clk) change |-> dispense;
endproperty
a_change_implies_dispense: assert property (p_change_implies_dispense)
    else $error("[ASSERT FAIL] change=1 but dispense=0");
property p_50_100_dispenses;
    @(posedge clk)
    (!rst && coin50 && !coin100)
    ##1 (!coin50 && coin100)
    |=> dispense;
endproperty
a_50_100_dispenses: assert property (p_50_100_dispenses)
    else $error("[ASSERT FAIL] 50p->100p did not dispense");
property p_100_50_dispenses;
    @(posedge clk)
    (!rst && !coin50 && coin100)
    ##1 (coin50 && !coin100)
    |=> dispense;
endproperty
a_100_50_dispenses: assert property (p_100_50_dispenses)
    else $error("[ASSERT FAIL] 100p->50p did not dispense");
property p_100_100_change;
    @(posedge clk)
    (!rst && !coin50 && coin100)
    ##1 (!coin50 && coin100)
    |=> (dispense && change);
endproperty
a_100_100_change: assert property (p_100_100_change)
    else $error("[ASSERT FAIL] 100p->100p did not give change+dispense");
property p_auto_return;
    @(posedge clk) dispense |=> !dispense;
endproperty
a_auto_return: assert property (p_auto_return)
    else $error("[ASSERT FAIL] Did not auto-return to IDLE after dispense");
property p_no_dual_coin;
    @(posedge clk) not (coin50 && coin100);
endproperty
a_no_dual_coin: assert property (p_no_dual_coin)
    else $error("[ASSERT FAIL] Dual coin insertion detected");
// =========================================================
// FUNCTIONAL COVERAGE
// =========================================================
covergroup cg_vending @(posedge clk);
    option.per_instance = 1;
    option.goal = 100;
    cp_coin50:    coverpoint coin50   { bins no_coin={0}; bins coin={1}; }
    cp_coin100:   coverpoint coin100  { bins no_coin={0}; bins coin={1}; }
    cp_dispense:  coverpoint dispense { bins idle={0};    bins out={1};  }
    cp_change:    coverpoint change   { bins no_chg={0};  bins chg={1};  }
    cx_coin_disp: cross cp_coin50, cp_coin100, cp_dispense;
endgroup
cg_vending cov_inst = new();
// =========================================================
// CHECK HELPER
// =========================================================
integer pass_count = 0, fail_count = 0;
task check(input string name, input logic got, input logic exp);
    if (got === exp) begin
        $display("[PASS] %-28s got=%0b exp=%0b", name, got, exp);
        pass_count++;
    end else begin
        $display("[FAIL] %-28s got=%0b exp=%0b", name, got, exp);
        fail_count++;
    end
endtask
// =========================================================
// DIRECTED TESTS
// =========================================================
initial begin
    $display("======== Vending Machine FSM Verification ========");
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_vending_machine);
    rst = 0; coin50 = 0; coin100 = 0;
    // ---- TEST 1: Reset clears outputs ----
    $display("\n-- Test 1: Reset --");
    do_reset();
    #1;
    check("T1_dispense_after_rst", dispense, 1'b0);
    check("T1_change_after_rst",   change,   1'b0);
    // ---- TEST 2: 50p -> 100p = dispense, no change ----
    // Path: IDLE -[50p]-> HALF -[100p]-> DISPENSE
    $display("\n-- Test 2: 50p + 100p = dispense --");
    do_reset();
    apply_coin(1, 0); // IDLE -> HALF
    apply_coin(0, 1); // HALF -> DISPENSE (outputs now valid)
    #1;
    check("T2_dispense", dispense, 1'b1);
    check("T2_change",   change,   1'b0);
    @(posedge clk); #1; // DISPENSE -> IDLE
    check("T2_back_idle", dispense, 1'b0);
    // ---- TEST 3: 100p -> 50p = dispense, no change ----
    $display("\n-- Test 3: 100p + 50p = dispense --");
    do_reset();
    apply_coin(0, 1); // IDLE -> FULL
    apply_coin(1, 0); // FULL -> DISPENSE
    #1;
    check("T3_dispense", dispense, 1'b1);
    check("T3_change",   change,   1'b0);
    @(posedge clk); #1;
    check("T3_back_idle", dispense, 1'b0);
    // ---- TEST 4: 100p -> 100p = dispense + change ----
    $display("\n-- Test 4: 100p + 100p = dispense + change --");
    do_reset();
    apply_coin(0, 1); // IDLE -> FULL
    apply_coin(0, 1); // FULL -> CHANGE
    #1;
    check("T4_dispense", dispense, 1'b1);
    check("T4_change",   change,   1'b1);
    @(posedge clk); #1; // CHANGE -> IDLE
    check("T4_back_idle_disp", dispense, 1'b0);
    check("T4_back_idle_chng", change,   1'b0);
    // ---- TEST 5: 50p x3 = dispense ----
    $display("\n-- Test 5: 50p + 50p + 50p = dispense --");
    do_reset();
    apply_coin(1, 0); // IDLE -> HALF
    apply_coin(1, 0); // HALF -> FULL
    apply_coin(1, 0); // FULL -> DISPENSE
    #1;
    check("T5_dispense", dispense, 1'b1);
    check("T5_change",   change,   1'b0);
    @(posedge clk); #1;
    check("T5_back_idle", dispense, 1'b0);
    // ---- TEST 6: No coin, stay IDLE ----
    $display("\n-- Test 6: No coin = stay IDLE --");
    do_reset();
    repeat(5) @(posedge clk); #1;
    check("T6_no_disp", dispense, 1'b0);
    check("T6_no_chng", change,   1'b0);
    // ---- TEST 7: Reset mid-transaction ----
    $display("\n-- Test 7: Reset mid-transaction --");
    do_reset();
    apply_coin(1, 0); // -> HALF
    do_reset();       // abort
    #1;
    check("T7_disp_clear", dispense, 1'b0);
    check("T7_chng_clear", change,   1'b0);
    // ---- TEST 8: 50p + 50p only (no dispense) ----
    $display("\n-- Test 8: 50p + 50p only = no dispense --");
    do_reset();
    apply_coin(1, 0); // IDLE -> HALF
    apply_coin(1, 0); // HALF -> FULL
    repeat(3) @(posedge clk); #1;
    check("T8_no_disp", dispense, 1'b0);
    check("T8_no_chng", change,   1'b0);
    // ---- SUMMARY ----
    $display("\n======== RESULTS ========");
    $display("PASS: %0d | FAIL: %0d", pass_count, fail_count);
    $display("Coverage: %0.1f%%", cov_inst.get_inst_coverage());
    $display("=========================\n");
    $finish;
end
endmodule
