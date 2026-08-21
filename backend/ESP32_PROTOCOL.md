# ESP32 WebSocket Protocol

Connect to: `ws://<host>:8080/ws/device`

## Step 1 — Register (first message after connecting)

```json
{
  "type": "register",
  "device_id": "ESP32-0C2202BF1388",
  "boot_id": "<uuid-or-mac-based-string>"
}
```

## Step 2 — Send sensor packets (continuously)

```json
{
  "type": "packet",
  "epoch_id": "<string-changes-on-time-resync>",
  "packet": {
    "seq": 42,
    "t0_us": 1234567,
    "ecg":  [[dt_us, adc, lo_plus, lo_minus], ...],
    "ppg":  [[dt_us, red, ir], ...],
    "gsr":  [[dt_us, raw], ...],
    "imu":  [[dt_us, ax, ay, az, gx, gy, gz], ...],
    "temp": [[dt_us, raw], ...]
  }
}
```

- `seq` — monotonically increasing packet counter (resets on reboot = new `boot_id`)
- `t0_us` — microseconds since boot for the first sample in this packet
- `dt_us` — per-sample delta in microseconds from `t0_us`
- `lo_plus` / `lo_minus` — ECG lead-off flags (1 = leads off, suppress from chart)
- `imu` — raw int16 values from MPU6050 (÷16384 → g's for accel)
- `temp raw` — raw value (×0.0078125 → °C)

## Server → Flutter broadcast (live stream)

Subscribe: `ws://<host>:8080/ws/objective/live/<session_id>`

Each accepted packet is forwarded as:

```json
{
  "type": "packet",
  "packet": {
    "device_id": "...",
    "boot_id": "...",
    "session_id": "...",
    "received_at_ms": 1234567890,
    "sequence_status": "normal",
    "gap_before": 0,
    "epoch_id": "...",
    "plot_t0_ms": 1234567.89,
    "raw_packet": { ... same as above ... }
  }
}
```
