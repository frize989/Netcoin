# NETCoin (NTC) — CC:Tweaked project

A self-contained, server-authoritative **Minecraft-only game currency** project for
CC:Tweaked. Target: Minecraft 1.21.1 / NeoForge / CC:Tweaked.

## Important status and trust model
This is a functional in-game prototype/reference implementation, not a production
cryptocurrency or cryptographically secure financial system. Rednet has no built-in
encryption or peer authentication. Anyone with network access may observe or forge
packets. Keep the network private and do not attach real-world value to NTC.

SHA-256 is implemented in Lua for the Proof-of-Work demonstration. Lua on CC:Tweaked
is slow; tune difficulty carefully. A modified client can inspect or replace miner
code. Server-side validation protects balances from a dishonest miner, but does not
make client code secret. Client-declared device type is not proof of hardware identity;
the server rejects requests marked as Pocket, while a modified client can lie.

The database is a serialized local file. It has a backup copy, but this is not a
transactional database and sudden power loss or disk failure can still lose data.
Back up `netcoin/data` and `netcoin/backups` externally.

## Install from a GitHub repository
1. Upload the contents of this folder to the root of a GitHub repository.
2. On the CC:Tweaked computer, run:
   `pastebin run <your-installer-paste-id>` only if you separately publish `install.lua`
   to Pastebin; otherwise copy `install.lua` onto the computer and run `install`.
3. The installer asks for the GitHub raw base URL, e.g.
   `https://raw.githubusercontent.com/USERNAME/NETCoin/main`
4. Choose Server, Desktop, Pocket, Admin, Explorer, or Exchange.

You can also install manually by copying the folder to the computer's root.

## Server setup
- Attach a modem to the server computer and open it with `rednet.open("right")`
  (replace `right` with the actual side).
- Run `netcoin/server.lua`.
- On first launch the server asks you to create an administrator username and password.
- Keep the server computer and its filesystem private.
- Configure the server ID shown on clients.

## Client setup
- Attach/open a modem.
- Run the appropriate program from `netcoin/`.
- Set the server computer ID when prompted.
- Pocket installs only `pocket.lua`; the server also rejects mining requests marked
  as Pocket devices.

## Currency units
1 NTC = 10,000 atomic units. Maximum supply is 10,000,000,000 units (1,000,000 NTC).
The default block reward is 50 NTC and halves every 10,000 accepted blocks.
Transfer fee is 0.5%.

## Included programs
- `server.lua` — server, accounts, transfers, mining, admin operations, stats
- `wallet.lua` — desktop wallet
- `pocket.lua` — compact wallet (no miner interface)
- `miner.lua` — CPU Proof-of-Work client
- `admin.lua` — admin console
- `explorer.lua` — network explorer
- `exchange.lua` — simple NTC limit-order book (NTC-only settlement in this release)
- `install.lua` — GitHub raw installer
- `lib/*.lua` — shared protocol, validation, SHA-256, persistence, economy, UI helpers

## Known scope limits
The exchange in this release trades NTC against NTC-denominated limit prices only;
it does not custody or verify physical Minecraft items. There is no trustless
blockchain consensus: one server controls the ledger. This is a centralized game
ledger with a PoW reward mechanism.


## Automatic updates on boot
The installer saves `netcoin/config` with the GitHub raw base URL and selected
device role, installs `netcoin/update.lua`, and places `startup.lua` in the
computer root. CC:Tweaked runs `startup.lua` automatically after reboot.
The updater downloads every file listed for that device role in `manifest.txt`
on each boot, replacing code files only. It does not overwrite `netcoin/data`,
`netcoin/backups`, or `netcoin/config`.

Requirements:
- CC:Tweaked HTTP API must be enabled.
- The GitHub repository must be public (or otherwise accessible to `http.get`).
- Keep `manifest.txt`, `netcoin_update.lua`, and `startup.lua` in the repository root.
- If a GitHub update is broken, the previous code file may already have been
  replaced; test updates in a separate world/computer before deploying.
