<h1 align="center" style="font-weight: bold;">Mosquitto Railway Template</h1>

<div align="center">

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/mosquitto-broker?referralCode=ePU7HL)

</div>

<h2 id="info">📝 Info</h2>

Mosquitto is an open source (EPL/EDL licensed) message broker that implements the MQTT protocol versions 5.0, 3.1.1 and 3.1. Mosquitto is **lightweight** and is suitable for use on all devices from low power single board computers to full servers.

An MQTT message broker is a central component that enables communication between clients and IoT devices using the MQTT protocol. It follows the publish-subscribe (pub/sub) messaging model, which plays a crucial role in managing MQTT connections and performing data transmission.

The broker receives messages from publishers, verifies their publishing rights, and queues messages according to their Quality of Service (QoS) levels. It further identifies authorized subscribers and routes them to appropriate subscribers.

Learn more about Mosquitto here: [Eclipse Mosquitto](https://mosquitto.org)

<h2 id="env">🔐 Variables</h2>

- `MOSQUITTO_USERNAME`: Username used to publish and subscribe
- `MOSQUITTO_PASSWORD`: Password used to publish and subscribe
- `GUEST_USERNAME` / `GUEST_PASSWORD`: second legacy login (file-server and data-function subscribe with it)
- `VESSEL_ACCOUNTS`: `user:pass:company/vessel;...` Telestra Uplink logins, publish-only to `t/<company>/<vessel>/#`
- `READER_USERNAME` / `READER_PASSWORD`: telestra-geo, read-only `t/+/+/live` and `t/+/+/dqm`
- `LEGACY_VESSEL_ACCOUNTS`: `user:pass:company/vessel;...` per-vessel logins for telestra-mqtt.dll, publish-only to `<company>/<vessel>[/#]`
- `LEGACY_FULL_ACCESS`: `true` (default) main and guest read/write everything. `false`: main read/write everything except `t/`, guest read-only everything except `t/`. The legacy `<company>/<vessel>` feed keeps working either way.

Test the ACL locally: `mosquitto_sub -u guest -P ... -t '#'` must not show any `t/` message once `LEGACY_FULL_ACCESS=false`.

<h2>🛠️ Examples</h2>

- [How to Publish (Python)](https://github.com/Lima-e-Silva/mosquitto-railway-template/wiki/How-to-Publish)
- [How to Subscribe (Python)](https://github.com/Lima-e-Silva/mosquitto-railway-template/wiki/How-to-Subscribe)
