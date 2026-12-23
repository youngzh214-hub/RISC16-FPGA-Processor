
# RISC16 FPGA Processor

A five-stage pipelined RISC16 processor implemented in Verilog HDL, featuring instruction decoding, hazard detection, data forwarding, branch control, and UART-based hardware testing.

## 1. Project Overview

This project was completed as a collaborative undergraduate engineering course project at Central South University.

The project involved the design, implementation, debugging, and functional verification of a pipelined RISC16 processor.

The processor uses 16-bit instructions and a 32-bit datapath. It was implemented on an FPGA platform and verified through ModelSim simulation and UART-based hardware testing.

## 2. Processor Architecture

![Processor Architecture](docs/processor_architecture.jpg)

### Five-Stage Pipeline

**IA → IF → DC → EX → WB**

| Stage | Function |
|---|---|
| IA | Instruction Address Calculation |
| IF | Instruction Fetch |
| DC | Instruction Decode |
| EX | Execution |
| WB | Writeback |

### Key Features

- 16-bit instruction format
- 32-bit datapath
- Five-stage pipelined architecture
- General-purpose register file
- Arithmetic logic unit (ALU)
- Data hazard detection
- Data forwarding and bypass control
- Branch control
- Instruction and data memory
- UART communication interface

## 3. My Contributions

### 3.1 Instruction Decoder Design

- Designed instruction decoding logic using Verilog HDL.
- Implemented instruction recognition and corresponding control signal generation.

### 3.2 Hazard Detection and Bypass Control

- Participated in the design of data hazard detection logic.
- Designed bypass control logic to handle data dependencies between pipeline stages.
- Implemented data forwarding logic to provide appropriate operand values without waiting for register writeback when possible.

### 3.3 Branch Control Design

- Designed branch control logic for the pipelined processor.
- Worked on branch condition evaluation and next instruction address selection.

### 3.4 RTL Debugging and Bug Fixes

- Identified and fixed multiple RTL logic errors during processor development.
- Traced internal signals across pipeline stages to locate the causes of incorrect instruction execution.
- Analyzed and corrected logic errors, including arithmetic shift operations.

### 3.5 Test Program Development and Functional Verification

- Developed instruction-level test programs to verify processor functionality.
- Performed functional simulation using ModelSim.
- Compared simulation results with expected instruction behavior.
- Analyzed internal signal waveforms to verify processor operation and logic corrections.

### 3.6 FPGA Deployment and UART Testing

- Participated in programming the FPGA development board.
- Performed hardware testing through the UART communication interface.
- Observed input and output data to examine processor behavior on actual hardware.

## 4. Simulation and Debugging

ModelSim was used to observe internal processor signals and verify instruction execution across different pipeline stages.

![Full Simulation Waveform](docs/full_simulation_waveform.png)

During debugging, I analyzed instruction-related control signals, operand values, and execution results to identify incorrect logic.

### Debugging Example: Arithmetic Right Shift

One of the issues encountered during development involved an arithmetic right-shift instruction.

The debugging process included:

1. Identifying an unexpected execution result.
2. Comparing the simulated result with the expected value.
3. Tracing relevant internal signals to locate the logic error.
4. Modifying the corresponding RTL logic.
5. Verifying the corrected behavior through simulation.

This was one example of several logic errors that I investigated and corrected during the project.

## 5. FPGA Implementation and Hardware Testing

The processor was implemented on a Cyclone IV FPGA platform using Quartus II.

UART communication was used to exchange test data between a computer and the FPGA development board.

### UART Communication Test

![UART Communication Test](docs/uart_communication_test.png)

The screenshot shows a hardware communication test using hexadecimal input and output data.

Compilation, resource utilization, and timing analysis reports are available in the FPGA output directory.


### Implementation Results

The FPGA design was successfully fitted on an Altera Cyclone IV E device (EP4CE40F23C8L) using Quartus II 13.0.1 SP1.

#### FPGA Resource Utilization

| Resource | Used | Available | Utilization |
|---|---:|---:|---:|
| Logic Elements | 1,442 | 39,600 | 4% |
| Combinational Functions | 1,359 | 39,600 | 3% |
| Dedicated Logic Registers | 467 | 39,600 | 1% |
| Memory Bits | 14,336 | 1,161,216 | 1% |
| I/O Pins | 4 | 329 | 1% |
| Embedded Multipliers (9-bit elements) | 0 | 232 | 0% |
| PLLs | 0 | 4 | 0% |

#### Timing Analysis

| Clock Domain | Fmax at 85°C | Fmax at 0°C |
|---|---:|---:|
| Processor Clock (CLK) | 54.72 MHz | 56.86 MHz |
| UART Clock Domain | 295.42 MHz | 299.67 MHz |

Timing results were obtained using the Quartus TimeQuest Timing Analyzer under the slow 1.0 V timing models.

The reported Fmax values are static timing analysis estimates, not measured hardware operating frequencies.

#### Original Reports

- [FPGA Fitter Summary](RISC16/FPGA/output_files/RISC16.fit.summary)
- [Static Timing Analysis Report](RISC16/FPGA/output_files/RISC16.sta.rpt)

## 6. Development Tools

| Item | Description |
|---|---|
| Hardware Description Language | Verilog HDL |
| FPGA Platform | Altera Cyclone IV |
| FPGA Development Tool | Quartus II |
| Simulation Tool | ModelSim |
| Hardware Communication | UART |

## 7. Repository Structure

    RISC16-FPGA-Processor/
    ├── README.md
    ├── docs/
    │   ├── processor_architecture.jpg
    │   ├── full_simulation_waveform.png
    │   └── uart_communication_test.png
    └── RISC16/
        ├── FPGA/
        │   └── output_files/
        └── Simulation/
            └── src/

### Directory Description

- `RISC16/FPGA/`: Verilog source files, memory initialization files, and Quartus project configuration.
- `RISC16/FPGA/output_files/`: Compilation, resource utilization, and timing analysis reports.
- `RISC16/Simulation/`: ModelSim project files and simulation data.
- `RISC16/Simulation/src/`: Simulation source files and testbench.
- `docs/`: Processor architecture diagram, simulation waveform, and hardware testing screenshot.

## 8. Skills Demonstrated

- Computer architecture
- Pipelined processor design
- Instruction decoding and control logic
- Data hazard detection and forwarding
- Branch control
- Verilog HDL and RTL design
- Instruction-level testing
- Simulation-based debugging
- FPGA implementation and hardware verification

## 9. Project Attribution

This project was completed collaboratively as part of an undergraduate engineering course at Central South University.

The complete processor implementation includes contributions from multiple team members. My individual responsibilities and contributions are described in Section 3.


## 10. Reproducing the Simulation

1. Open `RISC16/Simulation/risc16.mpf` in ModelSim SE 10.4.
2. Select Compile > Compile All.
3. Start simulation with `work.RISC16_test`.
4. Execute the following commands:

```tcl
add wave -r /*
run 1000 ns
```

The simulation was reproduced from the downloaded GitHub repository. All four Verilog source files compiled successfully, and the simulation ran for 1000 ns. Some simulation warnings remain.
