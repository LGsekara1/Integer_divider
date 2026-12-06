# Configurable signed integer dividers for DE0-Nano

This repository implements six signed integer dividers with a default operand width of 64 bits in SystemVerilog and compares them on the DE0-Nano’s Cyclone IV E FPGA (EP4CE22F17C6). Each Quartus build selects one divider through the `ARCH` parameter and uses the same UART interface, controller, and formatting logic. The benchmark captures the trade-off between cycles per division, achievable clock frequency, and FPGA resource use.

## Operand width

At either UART prompt, send `W 8`, `W 16`, `W 32`, or `W 64` followed by Enter. The A1, A4, A5, and A6 Quartus projects also accept `W 128`. The divider replies with the selected width, for example `Width: 32`, and prompts for a new dividend. Lowercase `w`, compact commands such as `w32`, and spaces or tabs around the number also work. Send `?` to display the current width and architecture. Invalid width commands return `ERR` and preserve the active width.

`OPERAND_WIDTH` sets the reset width and defaults to **64 bits**. `MAX_OPERAND_WIDTH` sets the physical datapath width and the highest width the UART can select. The A2 and A3 projects use a 64-bit datapath because their 128-bit implementations exceed the DE0-Nano's logic capacity. The selected UART width determines the signed input range and overflow behavior. Cycle counts reflect the synthesized datapath and the selected divider algorithm. Direct users of `divider_select` can still set its datapath width through `OPERAND_WIDTH`.

The updated design needs to be programmed once. After that, UART width changes take effect immediately. To regenerate the Quartus projects with their default capacities, run `quartus_sh -t create_projects.tcl` from the repository root. The script overwrites the projects under `builds/`. To set a common capacity, pass the reset and maximum widths, for example `quartus_sh -t create_projects.tcl 64 64`.

## UART interface

The FPGA accepts two signed decimal operands, one per line, and returns the quotient, remainder, clock-cycle count, and a latency value over a 3.3 V UART connection. The interface runs at approximately 115200 baud, 8N1, with the board’s 50 MHz clock. The parser accepts CR, LF, and CRLF line endings. It supports an optional sign and backspace, and reports out-of-range inputs. The receiver has a 64-byte FIFO and no hardware flow control.

```mermaid
flowchart LR
    terminal["Serial terminal"] -->|"Signed decimal operands"| rx["UART receiver"]
    rx --> fifo["64-byte RX FIFO"]
    fifo --> ctrl["Divider controller"]
    ctrl -->|"Input bytes"| parser["Signed decimal parser"]
    parser -->|"Parsed operand"| ctrl
    ctrl -->|"Dividend, divisor, start"| core["Selected divider core"]
    core -->|"Quotient, remainder, done"| ctrl
    rom["Message ROM"] -->|"Prompts and labels"| ctrl
    ctrl -->|"Numeric results"| fmt["Decimal formatter"]
    fmt -->|"BCD digits"| ctrl
    ctrl --> tx["UART transmitter"]
    tx -->|"ASCII response"| terminal
```

Signed division truncates toward zero, and a nonzero remainder follows the dividend’s sign. Division by zero returns a quotient of zero and the original dividend as the remainder. Dividing the most negative operand by -1 returns that same operand and a zero remainder, and the UART reports signed overflow.

## Divider architectures

| Build | Architecture | How it divides |
| --- | --- | --- |
| A1 | Radix-4 restoring | Compares the partial remainder with divisor multiples and generates two quotient bits per iteration. The 128-bit datapath adds one cycle to apply the quotient and remainder signs. |
| A2 | Newton–Raphson | Starts with a table-based reciprocal estimate, performs four Newton–Raphson updates, multiplies by the dividend, and corrects the estimated quotient. |
| A3 | Reciprocal LUT with geometric refinement | Starts with a table-based reciprocal estimate and refines it by multiplying by successive factors derived from the squared reciprocal error. It then forms and corrects the quotient. |
| A4 | Radix-2 restoring | Uses a compare and subtract step to generate one quotient bit per iteration. |
| A5 | Radix-2 non-restoring | Chooses addition or subtraction based on the partial remainder sign, generates one quotient bit per iteration, and corrects the final remainder. |
| A6 | Bit-serial restoring | Reuses a one-bit subtractor across one more bit step than the operand width per trial subtraction and generates one quotient bit per round. |

A1, A2, and A3 process more arithmetic per cycle. In A2 and A3, the wide quotient-by-divisor product in the correction stage limits the fitted clock frequency. The number of correction cycles depends on the input operands.

```mermaid
sequenceDiagram
    participant Host as Serial terminal
    participant Ctrl as UART controller
    participant Core as Selected divider
    Host->>Ctrl: Decimal dividend and divisor
    Ctrl->>Core: Signed operands and start
    Note over Ctrl,Core: Controller counts core cycles
    Core-->>Ctrl: Quotient, remainder, and done
    Ctrl-->>Host: Formatted results and timing
```

The UART’s latency field converts the controller’s cycle count using the board’s 20 ns clock period. It excludes serial transfer and result formatting. The slower periods below are Quartus timing constraints for the benchmark. The RTL derives its runtime clock directly from `CLOCK_50`.

## Post-fit benchmark

Quartus TimeQuest evaluated each 64-bit UART design across three timing corners. At the board’s **20 ns** period, A2 and A3 failed setup timing. A2 had 143 failing endpoints and −58.576 ns of total negative slack. A3 had 192 failing endpoints and −206.501 ns of total negative slack. All six passed the hold and minimum pulse-width checks. [20 ns timing by corner](timing_benchmark/timing_20ns.csv) · [Failing endpoints](timing_benchmark/violating_endpoints_20ns.csv)

| Build | 20 ns fit setup slack (ns) | 21.675 ns fit worst Fmax (MHz) | 21.675 ns fit setup slack (ns) | 30 ns fit setup slack (ns) |
| --- | ---: | ---: | ---: | ---: |
| A1 | +4.979 | 63.48 | +5.922 | +12.574 |
| A2 | **−1.164** | 47.12 | +0.451 | +5.346 |
| A3 | **−1.765** | 45.62 | **−0.245** | +5.690 |
| A4 | +5.847 | 68.39 | +7.054 | +14.407 |
| A5 | +6.201 | 70.06 | +7.401 | +14.836 |
| A6 | +7.590 | 77.05 | +8.696 | +16.765 |

The **30–50 ns** sweep reanalyzed the 20 ns routed builds at 1 ns intervals. All six passed at every point in that range. Finer measurements on the same routes found the shared zero-setup-slack threshold at **21.765 ns**, set by A3. Fresh fits at **21.675 ns** still left A3 below closure, while fresh fits at **30 ns** passed for all six. The timing constraints omit clock uncertainty. [Sweep data](timing_benchmark/sweep.csv) · [21.675 ns Fmax by corner](timing_benchmark/21.675ns/fmax_results.csv)

![Setup slack across the 30–50 ns sweep and zero-slack clock periods for A1, A2, and A3](timing_benchmark/setup_timing_sweep_A1_A3.png)

### Full-system resources at 30 ns

The resource totals include the divider and its UART wrapper. Each fit used 512 memory bits, four pins, and zero PLLs. The device has 22,320 logic elements and 132 embedded 9-bit multiplier elements.

| Build | Logic elements | Registers | Embedded 9-bit multiplier elements |
| --- | ---: | ---: | ---: |
| A1 | 4,312 | 2,165 | 0 |
| A2 | 7,844 | 2,349 | 128 |
| A3 | 11,211 | 2,415 | 132 |
| A4 | 3,919 | 2,166 | 0 |
| A5 | 3,989 | 2,167 | 0 |
| A6 | 4,005 | 2,368 | 0 |

A4 uses the fewest logic elements. A3 uses all available multiplier elements. A6 reaches the highest Fmax in the 21.675 ns fits, with its longest path in the UART parser. The common 30 ns period provides a basis for comparing core latency in nanoseconds using each architecture’s simulated cycle count. [Full 30 ns resource and timing results](timing_benchmark/resources_30ns.csv)

## Repository contents

| Path | Contents |
| --- | --- |
| [`rtl/`](rtl/) | Divider cores, architecture selector, UART transceiver, FIFO, controller, parser, and formatter |
| [`tb/`](tb/) | Core tests that compare quotient and remainder against SystemVerilog arithmetic, and UART tests that check prompts, range handling, and signed results |
| [`run_modelsim.do`](run_modelsim.do) | ModelSim regression covering all core widths and UART width changes for all six architectures |
| [`create_projects.tcl`](create_projects.tcl) and [`clock.sdc`](clock.sdc) | Quartus project generation and the baseline 50 MHz timing constraints |
| [`timing_benchmark/`](timing_benchmark/) | Post-fit timing reports, resource summaries, sweep data, and the timing plot |
