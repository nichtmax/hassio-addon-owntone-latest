## 29.4-shairport33

- Request individual track, artist, album, progress and artwork tags for OwnTone when metadata is enabled. Keep AirPlay 2 audio and timing.
- Reconnect the sender after updating so it negotiates the new metadata format.

## 29.4-shairport32

- Enable AirPlay 2 reception with Shairport Sync 5.9 and supervised NQPTP 1.2.9.
- Move the receiver health check to TCP 7000. Keep the existing PCM pipe and room routing.
- Reserve UDP 319, 320 and 9000 on the host. Restore the previous backup for Classic AirPlay.

## 29.4-shairport31

- Update Shairport Sync to 5.9 with a verified source archive and build-time version check.
- Retain the Classic AirPlay receiver, PCM pipe and existing options.

## 29.4-shairport30

- Update OwnTone to 29.4 for HomePod OS 27 compatibility and improved AirPlay pause and resume handling.
- Keep the Shairport Sync receiver at 5.2.1.
- Expose the shared AirPlay MediaRemote setting with its upstream default enabled.


## 29.3-shairport30

- Avoid restarting a healthy Multiroom receiver when Classic AirPlay rejects watchdog connections during an active session.
- Keep bounded idle handshake checks and process crash recovery.

## 29.3-shairport29

- Use an AirPlay-compatible client identifier so macOS receivers accept OwnTone connections.
- Allow an optional General client identifier override; existing options inherit the compatible default.

## 29.3-shairport28

- Route sidebar WebSocket notifications through authenticated Home Assistant ingress.
- Add a supervised ingress proxy while preserving direct LAN HTTP and WebSocket ports.

## 29.3-shairport27

- Supervise the AirPlay receiver and automatically restart it after crashes.
- Recover from repeated failed RTSP handshakes without restarting OwnTone.
- Forward receiver output to App logs; add bounded network-probe tests.

# Changelog

## 29.3-shairport26

- Added focused Shairport session controls for Classic AirPlay interruption and
  abandoned-session timeout handling.
- Enabled Shairport statistics and timing diagnostics, with verbosity derived
  from the App-wide OwnTone log level.

## 29.3-shairport25

- Build Shairport Sync 5.2.1 from its checksum-pinned release archive with only
  the classic AirPlay, Avahi, OpenSSL, FFmpeg, pipe, and metadata-pipe features
  needed by the OwnTone ingress bridge.
- Remove the older Alpine Shairport Sync package and its unused audio backends.

## 29.3-shairport24

- Refactor configuration around Home Assistant's current App schema and
  translation conventions; rename `config.yml` to `config.yaml`.
- Expose all user-facing OwnTone template settings with typed configuration and
  English descriptions while keeping paths and ports App-managed.
- Replace persisted-template overlays and `sed` mutations with deterministic,
  safely escaped OwnTone and Shairport renderers.
- Add Shairport receiver password, source-volume handling, and coupled PCM
  sample-rate/format options. Stereo output and pipe paths remain fixed.
- Pin OwnTone 29.3 and Alpine 3.23's Shairport Sync 4.3.7-r1.
- Add schema/translation/catalog audits and comprehensive renderer fixtures.
- Use the current `repository.yaml`, App metadata, web UI port placeholder,
  least-privilege API settings, share mapping, watchdog, and AppArmor defaults.

## 29.3-shairport23

- Fix `chown: unknown user/group owntone:owntone`: the base image creates the
  `owntone` user in its own init script's `start_pre`, which runs AFTER the
  config service. Create the user in the config service too (idempotent).

## 29.3-shairport22

- Fix permissions: force `chown owntone:owntone` + `chmod` on `/share/owntone`
  at startup. Files created by the old linuxserver-based container (user abc,
  UID 911, mode `drwx------`) were inaccessible to the new `owntone` user
  (UID 1000), causing `Could not open database` FATAL on first 29.3 boot.

## 29.3-shairport21

- Fix startup: create `/etc/owntone/` before copying the config (the base
  image's own init creates it later, so the first boot failed with
  `cp: can't create /etc/owntone/owntone.conf`).
- Only overlay a persisted config from the same major version (29.x uses
  `database.db`; a 28.x persisted config has `songs3.db` paths and would
  break startup).

## 29.3-shairport20

**Major: migrated to the official `owntone/owntone:latest` (29.3) base image.**

Replaces the deprecated `linuxserver/daapd` base, its s6-overlay init, and the
symlink-config chain that required constant self-healing workarounds. The
official image is Alpine + OpenRC; the addon now uses OpenRC services for all
lifecycle management.

- **Base image**: `owntone/owntone:latest` (OwnTone 29.3, up from 28.10).
- **Init system**: BusyBox `/sbin/init` + OpenRC (was s6-overlay). All
  services — owntone, avahi-daemon, dbus, shairport-sync, and a new
  `owntone-config` renderer — are managed via `/etc/init.d/` and the
  `default` runlevel.
- **Config path**: `/etc/owntone/owntone.conf` (was `/etc/owntone.conf`,
  no more `.orig` symlink chain).
- **Config rendering**: new `owntone-config` OpenRC service replaces the old
  `90-homeassistant` cont-init.d script. Runs before owntone, renders config
  from the upstream 29.3 template + add-on options, persists to `/share`.
- **shairport-sync**: new `shairport-sync` OpenRC service replaces the s6
  `svc-shairport` longrun. Same pipe-backend AirPlay ingress, same
  ignore_volume_control + volume_max_db=0 behavior.
- **User**: `owntone` (was `abc` — the linuxserver convention).
- **Dropped**: avahi-dnsconfd dependency (it rewrote resolv.conf; replaced
  with direct avahi-daemon dependency). No more spotify-section self-heal,
  no more airplay_shared brace-fix awk (those were 28.10-specific bugs).
- **New option**: `general.start_buffer_ms` (default 2250, range 0–10000) —
  reduces AirPlay startup latency. Supported by OwnTone 29.x (was absent
  from 28.10).

## 28.10-shairport19

- New option `general.high_resolution_clock` (default: enabled, matching the
  template default) to toggle OwnTone's high-resolution playback clock.
  Only disable on unusual platforms if you experience audio drop-outs.

## 28.10-shairport18

- Silence the libmdns WARN spam (`dropping truncated packet` /
  `couldn't parse packet`) that flooded the app log on any LAN with active
  mDNS. OwnTone's mDNS advertiser is the Rust libmdns crate using env_logger,
  so it ignores OwnTone's own loglevel — set `RUST_LOG=warn,libmdns=error`
  via the app's environment key.

## 28.10-shairport17

- Actually disable IPv6: the old sed targeted `ipv6 = yes`, which upstream
  28.10 no longer ships (it is `# ipv6 = no`, commented = enabled). Now
  uncomments the explicit `ipv6 = no`, silencing the fe80:: mDNS warnings.
  No-op on the IPv4-centric LAN.
- Removed the stale `shairport-sync-audio`/`shairport-sync-metadata` symlinks
  from the music dir (left over from an early pipe naming iteration) that
  caused scan-skip warnings on every library scan.

## 28.10-shairport16

- Fix the artwork/DACP cache: OwnTone 28.10 keeps it as `daap.db` inside
  `cache_dir`, whose template default `/var/cache/owntone` is not writable by
  the `abc` user — the cache was disabled at runtime ("Could not open
  '/var/cache/owntone/daap.db'"). Both the Dockerfile and linuxserver's init
  seds still targeted the 28.9-era `cache.db` filename, so nothing rewrote it.
  `cache_dir` is now set to `/share/owntone/dbase_and_logs` both at build time
  and at every start (after the persisted-config overlay, with an insert
  fallback for legacy configs that have no `cache_dir` line at all).

## 28.10-shairport15

- Add `translations/en.yaml`: friendly names and descriptions for every
  configuration option, shown in the app's Configuration tab (docs moved out of
  the README table).
- Rewrite README: document the shairport-sync AirPlay ingress feature, drop the
  outdated "host networking crashes" warning (host networking is required and
  stable), remove armv7/Spotify references.

## 28.10-shairport14

- Fix config init: always start from `owntone.conf.orig`, then overlay the
  persisted `/share/owntone/dbase_and_logs/owntone.conf` if present.
- Persist the effective `owntone.conf` to `/share` on startup.
- Self-heal a corrupted persisted config: remove any active (non-commented)
  `spotify {}` section remnant that broke parsing as part of `airplay_shared`.

## 28.10-shairport13

- Make the metadata pipe optional via `shairport.metadata_enabled` (default
  false). OwnTone reads AirPlay volume (`pvol`) from the metadata pipe and
  applies it to its master volume — with no metadata pipe, the room volume
  finally stays locked regardless of the phone's volume slider. Trade-off: no
  now-playing metadata from the AirPlay source.

## 28.10-shairport11 / shairport12

- Volume-lock attempts: `ignore_volume_control = "yes"` plus
  `volume_max_db = 0.0` in shairport-sync (the pipe backend attenuates in
  software, so the ceiling must be pinned). Turned out insufficient — the real
  path was `pvol` via the metadata pipe (fixed in shairport13).

## 28.10-shairport9 / shairport10

- Remove the `sleep infinity > pipe` holder: it kept the pipe perpetually open,
  making OwnTone's `pipe_autostart` re-queue the AirPlay pipe track after every
  queue/clear. shairport-sync opens the pipe itself when a stream starts.
- Always clear the OwnTone queue before playing a stream (HA-side automation).

## 28.10-shairport8

- Add a shairport-sync **metadata pipe** (`AirPlay.metadata`) for now-playing
  info (title/artist/cover) from the AirPlay source.
- Settings cleanup: remove the `ports:`/`ports_description:` block (ignored
  under host networking) and drop the deprecated `armv7` arch.

## 28.10-shairport7

- Switch to `host_network: true`: in bridge mode the container sat on the
  isolated Docker subnet and AirPlay/mDNS multicast never reached the LAN, so
  phones couldn't discover the "Multiroom" receiver. (The upstream README's
  host-mode crash warning is outdated.)

## 28.10-shairport5 / shairport6

- Move the shairport-sync service to the s6-rc.d layout used by the linuxserver
  base image (`svc-shairport` with `type=longrun`, `dependencies.d/init-services`,
  registered in `user/contents.d`) — the service never started under the old
  `/etc/services.d/` path.

## 28.10-shairport4

- Add `ARG CACHEBUST` and a `shairport-sync -V` check to the build: Supervisor
  rebuilds were served from stale Docker layer cache and silently skipped
  installing shairport-sync.

## 28.10-shairport2 / shairport3

- Fix the `airplay_shared` config block: the old seds uncommented the opening
  brace and ports but never the closing `#}`, so the block swallowed every
  section below it (including spotify) — OwnTone 28.10 FATAL
  `no such option 'spotify'`. Opening, ports and closing brace are now all
  handled (via awk).
- Remove obsolete Spotify option handling from the init script (28.10 dropped
  `use_libspotify`); the default commented spotify section is left untouched.

## 28.10-shairport1

- Pin the base image to `linuxserver/daapd:28.10.20250118` — `latest` is an
  empty/deprecated manifest with no platform images (broke the aarch64 build).
  This also upgrades OwnTone 28.6 → 28.10.
- Add shairport-sync as an AirPlay **receiver**: phone → shairport-sync → raw
  PCM pipe (`/share/owntone/music/AirPlay`, fixed 44100/S16_LE/2ch) → OwnTone
  pipe input → redistributed to all enabled AirPlay outputs. New `shairport`
  option group.
- Point `repository.yml` at this fork.
