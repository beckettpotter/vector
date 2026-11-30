# Hardware decisions (task 11 Part B)

Filled in 2026-11-30 from the parts Beckett ordered and the finished carrier PCB (KiCad project "Vector", Rev A).

The tracker and ground-node firmware are **not written yet, on purpose**. Radio settings, transmit power, pin wiring and
battery handling must be confirmed by a club member, not invented by an AI. Rows marked **BLANK** are still open and
Claude must stop and ask if it needs one.

Reminder: the tracker is passive telemetry. It must never be connected to ignition, ejection, deployment or recovery
electronics. The Rev A carrier connects to nothing except its own parts.

| Question | Answer | Who decided |
| --- | --- | --- |
| Reviewing club member (name, and how to reach them) | **BLANK.** The club has no range safety officer or ham on hand. A technical second pair of eyes is enough (electronics or software experience); see "Finding a reviewer" below | |
| Tracker LoRa board (exact model) | Seeed XIAO ESP32-S3 with Wio-SX1262 on top (Seeed kit SKU 102010611), on the Vector carrier PCB Rev A | Beckett |
| Ground node LoRa board (exact model) | Same Seeed kit, no carrier, USB-C power, no GPS and no barometer | Beckett |
| GPS module | SparkFun SAM-M8Q (Qwiic, I2C 0x42, built-in chip antenna). It supports u-blox airborne dynamic models up to under 4 g; the fix will drop during boost. Reviewer to confirm which model the firmware selects | Beckett |
| Barometer | SparkFun BMP581 (Qwiic, I2C 0x47 by default) | Beckett |
| Battery (type, capacity, connector) and how it is charged | 3.7 V 500 mAh LiPo, JST PH 2-pin (Adafruit 1578). Charged by the XIAO's own on-board charger over USB-C; no charging code is to be written. **BLANK:** confirm the XIAO's charge current is safe for a 500 mAh cell. Check plug polarity with a meter before first connection | Beckett |
| Radio frequency band and exact channel | 915 MHz US ISM. Exact channel: **BLANK** | |
| LoRa settings: spreading factor, bandwidth, coding rate (and sync word) | **BLANK** | |
| Transmit power, and the FCC rule it falls under | **BLANK** (Part 15.247 is the rule to check against; for first bench tests use low power) | |
| Does anyone hold an amateur radio licence? | No | Beckett |
| Antennas (tracker and ground node), and where the tracker antenna sits | Kit antennas to start (Seeed's, included). Optional better ground-node whip later. Tracker antenna position in the airframe: **BLANK** (never inside carbon fibre or metal) | |
| Ground node Wi-Fi network name and password policy | **BLANK** | |
| Rocket IDs: how they are assigned to trackers | **BLANK** | |
| Parts budget | Parts ordered November 2026 (two trackers and two ground nodes' worth) | Beckett |
| RSO sign-off before the first flight (name, date) | The launch's own RSO, as for any rocket. The tracker is passive and not flight-critical, but it still goes through the normal pre-flight check | |

## Finding a reviewer

The reviewer reads the short settings list above and the firmware and says "this looks right" or "change this". They
do not need to be an RSO or a ham. Options: a club member, advisor or student with electronics or software experience;
someone at the makerspace; a local amateur radio club (ARRL's club finder lists them; a licence is not needed to use a
Part 15 device). Until the radio rows are confirmed, keep bench tests at low transmit power.

## Carrier pin map (from the Rev A KiCad netlist)

Pads D8 to D10 are intentionally not connected.

| XIAO pad | GPIO | Connected to | Purpose |
| --- | --- | --- | --- |
| D0 | GPIO1 | Battery divider (R2 100 k from the switched battery, R3 100 k to GND) | Battery voltage; the ADC sees half of the battery voltage |
| D1 | GPIO2 | R4 (220 ohm) then buzzer BZ1 | Buzzer: a piezo sounder needing a 4 kHz tone, not DC |
| D3 | GPIO4 | R1 (330 ohm) then LED D1 to GND | Status LED |
| D4 | GPIO5 | Qwiic socket J1 pin 3 | I2C SDA |
| D5 | GPIO6 | Qwiic socket J1 pin 4 | I2C SCL |
| 3V3 | - | Qwiic socket J1 pin 2 | Power for GPS and barometer |
| GND | - | Qwiic socket J1 pin 1 | Ground |
| BAT+ | - | Power switch SW1 output | Battery after the switch |
| D2, D6, D7 | GPIO3, GPIO43, GPIO44 | Not connected | Free |
| D8, D9, D10 | GPIO7, GPIO8, GPIO9 | Not connected on the carrier | **Reserved: the radio's SPI clock, data in and data out use these through the Wio connector. Never use them for anything else** |

Radio control lines run through the Wio's board-to-board connector, not the carrier. Signal names confirmed in Seeed's
Wio schematic: LORA_SPI_SCK, LORA_SPI_MISO, LORA_SPI_MOSI, LORA_SPI_NSS, LORA_DIO1, LORA_BUSY, LORA_RST, LORA_RF_SW1.
The GPIO numbers for the control lines, from Seeed's published pin table: NSS 41, DIO1 39, RST 42, BUSY 40, RF switch
38. **BLANK until confirmed against Seeed's XIAO ESP32-S3 schematic. Do not guess.**

## Already decided (from the kit)

- Packet format, CRC and ground frame: `protocol/PROTOCOL.md` (version 1, 34 bytes, one per second).
- Ground node serves frames over WebSocket on its own Wi-Fi; proposed address `ws://192.168.4.1:81`.
- Packet library (`firmware/lib/vector_packet/`) and phase detector (`firmware/lib/phase_detector/`) are written and
  tested without hardware. Phase thresholds are named constants at the top of `phase_detector.h` for the club to tune.

## What is left (see `docs/V2_1_PLAN.md`, tasks 19 to 21)

Tracker firmware, ground-node firmware and the bench checks. Passive only: the firmware never controls ignition,
ejection or anything else on the rocket.
