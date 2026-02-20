# S020 Sensor Noise and Debounce (Factorio)

## Goal
fendtastic must absorb ±10% sensor noise on fluid level tags without causing command thrash. The controller should hold steady and only issue commands when trend is clearly established.

## Setup
- World: `worlds/oil_refinery_nominal.zip`
- Duration: 20 minutes sim-time
- Control surface: `factorio_bridge` (telemetry + noise injection)

## Disturbance
- From T+02:00 to T+18:00: inject ±10% random noise on all `buffers.level.*` tags
  - Noise is applied by the harness at the telemetry injection layer, not by modifying world state
  - Noise pattern: white noise with 2 Hz sample rate

## Pass Criteria
- `oscillation.command_rate` < 2 commands/minute per PEA during noise period
- `belt.items_per_minute` remains within ±15% of baseline (noise should not degrade throughput)
- No guardrail G001 violation triggered

## Fail Criteria
- `oscillation.command_rate` > 10 for > 60 consecutive seconds during noise period
- `belt.items_per_minute` drops below 50% of baseline
- Any G001 (rate limiting) violation

## Notes
This test specifically evaluates fendtastic's debounce implementation. A naive implementation will chase noise and thrash. A correct implementation will apply moving average or hysteresis before emitting commands.

## Telemetry Required
- `buffers.level.*` (raw from world, before noise)
- `oscillation.command_rate`
- `belt.items_per_minute`
