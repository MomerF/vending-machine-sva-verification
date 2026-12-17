# Vending Machine FSM Verification Using SystemVerilog Assertions (SVA)

Design and assertion-based functional verification of a 5-state **Moore Finite State Machine (FSM)** coin-operated vending machine controller in **SystemVerilog**, verified with **7 SVA properties**, **8 directed test suites**, and **functional covergroups** on **Cadence Xcelium (`xrun 25.03`)** and **Synopsys VCS**.

---

## Design Specification

- **Item Cost:** `150p`
- **Accepted Coins:** `50p` (`coin50`) and `100p` (`coin100`)
- **Outputs:** `dispense` (1 = dispense item), `change` (1 = return 50p change)
- **FSM States:** `IDLE (0p)` → `HALF (50p)` → `FULL (100p)` → `DISPENSE (150p)` / `CHANGE (200p)` → auto-return to `IDLE`

---

## Assertion-Based Verification (SVA)

| Assertion | Property Verified |
| :--- | :--- |
| `a_reset_outputs` | Active-high `rst` clears `dispense` and `change` on the next clock cycle |
| `a_change_implies_dispense` | `change` is never asserted without `dispense` |
| `a_50_100_dispenses` | `50p` followed by `100p` asserts `dispense` |
| `a_100_50_dispenses` | `100p` followed by `50p` asserts `dispense` |
| `a_100_100_change` | Two consecutive `100p` coins assert both `dispense` and `change` |
| `a_auto_return` | Controller automatically returns to `IDLE` one cycle after dispensing |
| `a_no_dual_coin` | Mutual exclusion check ensuring `coin50` and `coin100` are never simultaneous |

---

## Simulation Results (Cadence Xcelium `xrun 25.03`)

- **Directed Tests:** **21 / 21 PASS** (`0 FAIL`) across 8 scenarios (Reset, `50p+100p`, `100p+50p`, `100p+100p`, `3×50p`, Idle hold, Mid-transaction reset, Incomplete payment)
- **SVA Assertions:** **0 Failures**
- **Functional Coverage (`cg_vending`):** **90.0%**

```bash
# Cadence Xcelium
xrun -Q -unbuffered -timescale 1ns/1ns -sysv -access +rw vending_machine.sv tb_vending_machine.sv
```

---

## Repository Contents

- `vending_machine.sv` — 5-state Moore FSM RTL (`always_ff` + `always_comb`)
- `tb_vending_machine.sv` — Directed testbench, 7 SVA properties, and `cg_vending` functional covergroup

*Course: VLSI Design Verification and SystemVerilog (`MLVS201`), M.Tech VLSI Design & Embedded Systems, DSCE Bengaluru.*
