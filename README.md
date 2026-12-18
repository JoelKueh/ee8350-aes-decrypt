
# EE8350 AES Decrypt

## Note on Running Simulations

I do not know if the Makefile targets in here will work anywhere other than my machine.
I believe that all VCS simulation and VCF targets should function properly on a remote, but
code generation from MATLAB will not (the VLSI lab computers are missing key MATLAB packages).

The coder outputs are, however, provided in the zip file and should be properly included in the
simulation and formal proofs. I believe this should be sufficient, but there may be something I
have missed.

You should be able to run.

```
make regress-all
make dpv-all
make fpv-all
```

Please email me a kuehn348@umn.edu if you need to run the simulation and the Makefile targets
are not working.

## Repository Structure

The structure of this repository is as follows

- build - Build output for Makefile targets
- results - Saved results from my previous runs for DPV, FPV, and Simulation
- docs - Documentation (including my initial vplan, presentation, and final report)
- refs - Supplementary reference material from OpenCores decryption core
- src - Top level source directory
  - dpv - Datapath Verification Sources (hector testbenches and tcl scripts)
  - fpv - Formal Property Verificeation Sources (top module and tcl scripts)
  - hdl - Original source for the Decryption core with the two fixes that I made
  - hvl - Verification source
    - bfms - Common interfaces used in the verification environment
    - envs - UVM environment files (agent, scoreboard, etc...)
    - tbs - UVM testbench files (dut adapater, tests, testbench, coverage, SVAs)
  - model - MATLAB golden model source
- subrepos - Verilator UVM Distribution
