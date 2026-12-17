# DC motor speed control in Simulink with requirements-based tests

A cascaded speed and current control for a 12 V 30:1 DC gearmotor, modelled in
Simulink and checked automatically against written requirements. It's the same
motor and controller design as my STM32 project
([stm32-dc-motor-control](https://github.com/srinath-kothakapu/stm32-dc-motor-control)),
moved into a model-based workflow: requirements → model → test cases →
traceability matrix, all run by CI on every push.

![CI](https://github.com/srinath-kothakapu/dc-motor-simulink-test/actions/workflows/ci.yml/badge.svg)

## What's in it

```
 speed ref ─► ramp ─►(+)─► Speed PI ──► current ──►(+)─► Current PI ─► supply ─► DC motor ─┬─► speed
            800 rpm/s  │    1 kHz        limit ±3 A  │     20 kHz       limit    (R, L, ke, │
                       │                             │                           J, B, gear)├─► current
                       └──────────── speed ──────────┼───────────────────────────────────────┘
                                                     └──────────── current ──────────────────┘
```

- **Model** (`model/build_model.m`): the whole Simulink model is built by a
  script with the Simulink API, so every block and parameter is visible in
  Git. Subsystems: *Speed Controller* (discrete PI, 1 kHz, current limit
  ±3 A, clamping anti-windup), *Current Controller* (discrete PI, 20 kHz,
  limited to the actual supply voltage) and *DC Motor* (electrical and
  mechanical equations with gearbox and load torque).
- **Parameters** (`params/`): motor and controller values in
  `motor_params.m`, test scenarios in `scenarios.m`. The model only uses
  variables, so the tests set them with `Simulink.SimulationInput` and the
  model itself never changes between tests.
- **Requirements** (`requirements/requirements.csv`): 8 requirements with
  measurable limits.
- **Tests**:
  - `tests/MotorRequirementsTest.m`: MATLAB unit tests. Each test is tagged with
    the requirement it verifies.
  - `simulink_test/create_test_file.m`: builds a Simulink Test file
    (`.mldatx`) with one test case per requirement and scenario. The custom
    criteria call the same `evaluate_requirement` function, so both test paths
    check exactly the same thing.
- **Traceability** (`docs/traceability.md`): generated after every run. The
  build fails if a requirement has no test or a test points to an unknown
  requirement.
- **Back-to-back test**: `reference/motor_ref.py` is an independent Python
  implementation of the same motor and controllers. REQ-08 checks that
  Simulink and Python agree in all five scenarios. This catches mistakes in
  the model wiring that a test written against the model alone would miss.

## Requirements

| ID | Requirement | Scenario |
|---|---|---|
| REQ-01 | Speed step 0 → 200 rpm: overshoot at most 10 % | step_200 |
| REQ-02 | Speed step 0 → 200 rpm: within 2 % from 0.5 s on, final error at most 1 rpm | step_200 |
| REQ-03 | Hard start to 300 rpm without ramp: current never above 3 A (1 % tolerance) | hard_start_300 |
| REQ-04 | Speed reference changes at most 800 rpm/s | step_200 |
| REQ-05 | 0.5 N·m load step at 200 rpm: dip at most 15 %, back within 2 % in 0.5 s | load_step |
| REQ-06 | Reversal +200 → −200 rpm: current within 3 A, within 2 % of −200 rpm in 1 s | reverse |
| REQ-07 | Supply drop 12 V → 10 V at 200 rpm: speed stays within 2 % | supply_drop |
| REQ-08 | Simulink matches the Python reference: speed within 2 rpm, current within 0.05 A | all |

Results with the measured values: [docs/traceability.md](docs/traceability.md)

## Running it

MATLAB R2024b with Simulink. Simulink Test is only needed for the `.mldatx` part.

```matlab
run_all                 % builds the model, runs all tests, writes docs/traceability.md and docs/results.png
```

```matlab
addpath model params tools tests simulink_test
run_simulink_test       % same requirements as Simulink Test test cases
```

To look at one scenario by hand:

```matlab
addpath model params tools
scenario_to_base('load_step')
open_system('model/dc_motor_speed_control.slx')   % then press Run
```

The Python reference needs only the standard library:
`python reference/motor_ref.py --csv` writes `reference/*.csv`.

## CI

GitHub Actions runs two jobs on every push:

1. **python-reference**: regenerates the reference data and fails if it
   differs from the committed CSV files.
2. **simulink**: installs MATLAB, Simulink and Simulink Test
   (`matlab-actions/setup-matlab`), runs `run_all` and then the Simulink Test
   file. The traceability matrix appears in the job summary, and the model,
   reports and plots are uploaded as artifacts.

## Limits of the model

- The motor values are typical datasheet values for this motor size, not
  measured, the same as in the STM32 project.
- Averaged bridge voltage: there's no PWM switching, no encoder
  quantisation and no ADC noise. Those effects are covered by the STM32
  project's tests.
- No hardware in the loop yet. The next step would be to run the same test
  cases against the real controller on a HiL bench, with the motor model on
  the real-time target.
