# OPC-UA Stub

Simulated OPC-UA server for fendtastic development and CI.

## Features

- Configurable node tree (via YAML config)
- Implements OPC-UA 1.04 (subset)
- Supports Browse, Read, Write, Subscribe operations
- Configurable node update rate and noise
- Simulates server faults (timeout, bad status, disconnect)

## Usage

```bash
# Default node tree
python opcua_stub.py --config configs/oil_refinery_opcua.yaml

# With disconnect simulation at T+60s
python opcua_stub.py --config configs/oil_refinery_opcua.yaml --fault disconnect --fault-at 60

# With bad quality injection
python opcua_stub.py --config configs/oil_refinery_opcua.yaml --fault bad-quality --node-id ns=1;s=crude_oil_level
```

## Config Format

```yaml
# configs/oil_refinery_opcua.yaml
server:
  endpoint: "opc.tcp://0.0.0.0:4840/freeopcua/server/"
  update_rate_ms: 500

nodes:
  - id: "ns=1;s=crude_oil_level"
    name: "CrudeOilLevel"
    type: Float
    value: 75.0
    unit: "%"
    access: ReadWrite

  - id: "ns=1;s=power_net_kw"
    name: "PowerNetKW"
    type: Float
    value: 250.0
    unit: "kW"
    access: ReadOnly

  - id: "ns=1;s=pump_a_enable"
    name: "PumpAEnable"
    type: Boolean
    value: true
    access: ReadWrite

  - id: "ns=1;s=deadlock_flag"
    name: "DeadlockFlag"
    type: Boolean
    value: false
    access: ReadOnly
```

## Fault Modes

| Fault Mode | Description |
|-----------|-------------|
| `disconnect` | Server closes TCP connection at specified time |
| `bad-quality` | Sets specified node's StatusCode to `Bad_NotConnected` |
| `timeout` | Server stops responding for specified duration |
| `noise` | Adds ±N% noise to Float nodes |

## Docker

```bash
docker run --rm -p 4840:4840 durins-forge/opcua-stub:latest \
  --config /configs/oil_refinery_opcua.yaml
```

## Implementation Notes

- Built on `opcua-asyncio` or `open62541` Python wrapper
- Node values are mutable via Write commands from fendtastic
- Fault injection is controlled via a separate management HTTP endpoint (not OPC-UA)
- TODO: Add subscription support for on-change publishing
