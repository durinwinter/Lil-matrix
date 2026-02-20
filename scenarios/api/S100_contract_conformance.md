# S100 Telemetry Contract Conformance

## Goal
Verify that fendtastic publishes all required telemetry tags with correct schema and acceptable quality within the startup SLA.

## Setup
- World: none (uses Modbus stub from `/twin/services/modbus_stub/`)
- Duration: 5 minutes real-time
- Control surface: Zenoh bus subscriber

## Test Steps

1. Start `modbus_stub` with nominal register data
2. Start fendtastic
3. Subscribe to all required telemetry topics from `specs/0400_interfaces/telemetry_contract.md`
4. Wait up to 10 seconds for all required tags to appear

## Pass Criteria
- All tags listed in `telemetry_contract.md` under "Required Tags" appear within 10 seconds
- All payloads conform to the JSON schema (ts, value, unit, quality, source fields present)
- All tags have `quality = GOOD` under nominal modbus_stub conditions
- Update rate within ±20% of specified rate for each tag

## Fail Criteria
- Any required tag absent after 10 seconds
- Any payload missing a required field
- Any tag with `quality != GOOD` under nominal conditions
- Update rate off by more than 50% from spec

## Notes
This is a conformance test, not a functional test. It does not evaluate behaviour, only the interface contract.
