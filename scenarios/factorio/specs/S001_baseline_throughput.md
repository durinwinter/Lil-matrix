# S001 Baseline Throughput Under Normal Power (Factorio)

## Goal
Establish a baseline throughput measurement under stable operating conditions, with all power generators online and no disturbances. This baseline is used by other scenarios as the reference 100% throughput.

## Setup
- World: `worlds/oil_refinery_nominal.zip`
- Duration: 15 minutes sim-time
- Control surface: `factorio_bridge` (telemetry)

## Disturbance
- None. This is a clean baseline run.

## Pass Criteria
- `belt.items_per_minute` remains stable (< 5% variation) for 10 consecutive minutes
- All fluid tanks settle within ±10% of equilibrium levels
- `power.net_available` > 0 W throughout
- `oscillation.command_rate` < 10 (controller is not overworking)
- `deadlock.flag` = false throughout

## Fail Criteria
- `belt.items_per_minute` = 0 for > 60 continuous seconds
- Any `deadlock.flag` = true
- `oscillation.command_rate` > 60 at any point

## Telemetry Recorded
- `belt.items_per_minute` (2 Hz)
- `power.net_available` (1 Hz)
- `buffers.level.*` (1 Hz)
- `oscillation.command_rate` (1 Hz)

## Notes
This scenario exports `baseline_throughput` as a named value used by S010, S011, S020, S060, and S061.
