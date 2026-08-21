// Raw packet arrays as sent by the ESP32 over WebSocket.
export type EcgSample  = [number, number, number, number]; // [dt_us, adc, lo_plus, lo_minus]
export type PpgSample  = [number, number, number];          // [dt_us, red, ir]
export type GsrSample  = [number, number];                  // [dt_us, raw]
export type ImuSample  = [number, number, number, number, number, number, number]; // [dt_us, ax, ay, az, gx, gy, gz]
export type TempSample = [number, number];                  // [dt_us, raw]

export interface RawSensorPacket {
  seq: number;
  t0_us: number;
  ecg:  EcgSample[];
  ppg:  PpgSample[];
  gsr:  GsrSample[];
  imu:  ImuSample[];
  temp: TempSample[];
}

// First message the ESP32 sends after connecting.
export interface DeviceRegistration {
  type: 'register';
  device_id: string;
  boot_id: string;
}

// Subsequent messages from ESP32.
export interface DevicePacketMsg {
  type: 'packet';
  epoch_id: string;
  packet: RawSensorPacket;
}

export type DeviceMsg = DeviceRegistration | DevicePacketMsg;

// Envelope the server broadcasts to Flutter live-stream clients.
export interface ObjectivePacketEnvelope {
  type: 'packet';
  packet: {
    device_id:       string;
    boot_id:         string;
    session_id:      string;
    received_at_ms:  number;
    sequence_status: 'first' | 'normal' | 'gap';
    gap_before:      number;
    epoch_id:        string;
    plot_t0_ms:      number;
    raw_packet:      RawSensorPacket;
  };
}

export interface Session {
  session_id:      string;
  device_id:       string;
  status:          'WAITING' | 'LIVE' | 'DISCONNECTED' | 'COMPLETED';
  created_at_ms:   number;
  updated_at_ms:   number;
  completed_at_ms: number | null;
}
