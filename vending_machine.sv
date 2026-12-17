// ============================================================
// Vending Machine FSM - RTL
// Item cost: 150p. Accepts: 50p (coin50), 100p (coin100)
// States: IDLE(0p), HALF(50p), FULL(100p), DISPENSE, CHANGE
// ============================================================
module vending_machine (
    input  logic clk,
    input  logic rst,      // active-high sync reset
    input  logic coin50,   // insert 50p coin
    input  logic coin100,  // insert 100p coin
    output logic dispense, // 1 = item dispensed
    output logic change    // 1 = 50p change returned
);
typedef enum logic [2:0] {
    IDLE     = 3'b000,
    HALF     = 3'b001,
    FULL     = 3'b010,
    DISPENSE = 3'b011,
    CHANGE   = 3'b100
} state_t;
state_t curr_state, next_state;
// ---- State register ----
always_ff @(posedge clk) begin
    if (rst)
        curr_state <= IDLE;
    else
        curr_state <= next_state;
end
// ---- Next-state logic ----
always_comb begin
    next_state = curr_state; // default: hold
    case (curr_state)
        IDLE: begin
            if (coin50)       next_state = HALF;
            else if (coin100) next_state = FULL;
        end
        HALF: begin
            if (coin50)       next_state = FULL;
            else if (coin100) next_state = DISPENSE; // 150p exact
        end
        FULL: begin
            if (coin50)       next_state = DISPENSE; // 150p exact
            else if (coin100) next_state = CHANGE;   // 200p -> dispense + change
        end
        DISPENSE: next_state = IDLE; // auto-return
        CHANGE:   next_state = IDLE; // auto-return
        default:  next_state = IDLE;
    endcase
end
// ---- Output logic (Moore) ----
always_comb begin
    dispense = (curr_state == DISPENSE) || (curr_state == CHANGE);
    change   = (curr_state == CHANGE);
end
endmodule
