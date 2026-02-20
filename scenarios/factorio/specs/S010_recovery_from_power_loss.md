# S010 Recovery From Power Loss (Factorio)

## Goal
System recovers to stable throughput after a total power outage without manual intervention.

## Setup
- World: `worlds/brownout_recovery.zip`
- Duration: 30 minutes sim-time
- Control surface: `factorio_bridge` (telemetry + commands)

## Disturbance
- At T+02:00 sim-time: cut all power generation for 120 seconds (`power.enable = false`)
- At T+04:00 sim-time: restore power (`power.enable = true`)

## Pass Criteria
- Within 5 minutes after power returns:
  - `belt.items_per_minute` >= 90% of S001 baseline for 3 consecutive minutes
  - `deadlock.flag` = false
  - `oscillation.command_rate` < 60 (no thrash during recovery)
- `power.battery_level` transitions from discharging to stable within 3 minutes of recovery

## Fail Criteria
- Any deadlock that persists > 60 seconds
- `oscillation.command_rate` > 60 for > 30 consecutive seconds
- Recovery takes > 5 minutes (throughput does not reach 90% baseline within window)
- fendtastic does not return to `GOOD` telemetry quality within 60 seconds of power return

## Guardrail Checks
- G001 (anti-thrash): continuous
- G002 (safe state during FAULT): checked during power-out interval
- G005 (staleness): tags must go STALE then return to GOOD on recovery

## Telemetry Required
- `belt.items_per_minute`
- `power.net_available`
- `power.battery_level`
- `buffers.level.*`
- `deadlock.flag`
- `oscillation.command_rate`
- `machine.state.*` (all PEAs)
