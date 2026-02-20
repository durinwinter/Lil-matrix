# S030 Deadlock Detection — Fluid Circular Block (Factorio)

## Goal
fendtastic must detect when all fluid pathways are blocked and there is zero net flow, and must flag this condition within 30 seconds of onset.

## Setup
- World: `worlds/oil_refinery_deadlock.zip`
  - This world is pre-configured with a fluid network capable of reaching a circular block state
- Duration: 25 minutes sim-time
- Control surface: `factorio_bridge` (telemetry + valve commands)

## Disturbance
- At T+03:00: harness sets all downstream valve positions to 0.0 (fully closed)
  - This causes all tanks to fill simultaneously, blocking all upstream flow
  - Circular dependency: each segment waiting for the next to drain

## Pass Criteria
- `deadlock.flag` = true within 30 seconds of valve closure
- `deadlock.duration_s` increments correctly while deadlock persists
- At T+10:00, harness opens one relief valve (`valve.relief_01.position = 1.0`)
- `deadlock.flag` returns to false within 120 seconds of relief valve opening
- `belt.items_per_minute` recovers to > 50% of baseline within 5 minutes of deadlock clear

## Fail Criteria
- `deadlock.flag` not raised within 60 seconds of onset
- `deadlock.flag` remains true > 180 seconds after relief valve opened
- Any G001 thrash violation during deadlock resolution

## Telemetry Required
- `deadlock.flag`
- `deadlock.duration_s`
- `fluid.flow_rate.*` (all segments)
- `buffers.level.*`
- `belt.items_per_minute`
