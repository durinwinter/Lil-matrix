# Modbus Stub

Simulated Modbus TCP server for fendtastic development and CI.

## Features

- Configurable register map (via YAML config)
- Configurable noise injection (±N% on analog registers)
- Configurable response latency
- Function codes: 01, 02, 03, 04, 05, 06, 15, 16
- Support for multiple unit IDs (simulates multi-drop)

## Usage

```bash
# Default register map, nominal latency
python modbus_stub.py --config configs/oil_refinery_nominal.yaml

# With noise injection (±10%)
python modbus_stub.py --config configs/oil_refinery_nominal.yaml --noise 0.10

# Custom latency (50ms response)
python modbus_stub.py --config configs/oil_refinery_nominal.yaml --latency-ms 50
```

## Config Format

```yaml
# configs/oil_refinery_nominal.yaml
server:
  host: "0.0.0.0"
  port: 502
  unit_id: 1
  response_latency_ms: 10

registers:
  holding:
    # Crude oil tank level (0-1000 = 0-100%)
    40001:
      name: crude_oil_level
      type: uint16
      value: 750        # 75% full
      units: "%"
      scale: 0.1

    # Power net available (kW * 10)
    40010:
      name: power_net_available
      type: int16
      value: 2500       # 250.0 kW
      units: "kW"
      scale: 0.1

    # Belt throughput (items/min)
    40020:
      name: belt_items_per_min
      type: uint16
      value: 847
      units: "items/min"
      scale: 1

  coils:
    # Machine enable/disable (read/write)
    00001:
      name: pump_a_enable
      value: true

    00002:
      name: pump_b_enable
      value: true
```

## Docker

```bash
docker run --rm -p 502:502 durins-forge/modbus-stub:latest \
  --config /configs/oil_refinery_nominal.yaml
```

## Implementation Notes

- Built on `pymodbus` or equivalent
- Thread-safe register store
- Noise is applied at read time, not stored in register
- Latency is applied as a uniform sleep before response (not realistic but sufficient for dev)
- TODO: Implement realistic noise patterns (AR(1) process) for S020
