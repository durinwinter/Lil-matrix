# S110 Command Acknowledgement Latency

## Goal
Verify that fendtastic processes commands and returns acknowledgements within the 500ms SLA under nominal conditions.

## Setup
- World: none (uses Modbus stub from `/twin/services/modbus_stub/`)
- Duration: 5 minutes real-time
- Control surface: Zenoh bus publisher (commands) + subscriber (acks)

## Test Steps

For each command type in `command_contract.md`:
1. Publish command to `cmd/{site}/{pea}/{tag}`
2. Start timer
3. Wait for acknowledgement on `ack/{site}/{pea}/{tag}`
4. Record round-trip latency
5. Repeat 20 times per command type

## Pass Criteria
- P95 round-trip latency < 500ms for all command types
- All acknowledgements have `status = OK` for valid commands
- Rejected commands (out-of-range values) return `status = REJECTED` within 200ms
- No command goes unacknowledged for > 5 seconds

## Fail Criteria
- P95 latency >= 500ms for any command type
- Any valid command returns `status != OK`
- Any command takes > 5 seconds without acknowledgement
- Any valid command returns no acknowledgement at all

## Notes
Run with `modbus_stub` configured with nominal 10ms response latency to isolate fendtastic processing time from device latency.
