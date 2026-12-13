# Feature and security scope

Implemented in this archive:
- Server-side account registration and login with salted SHA-256 password hashes.
- Wallet addresses, server-held balances, integer atomic units.
- Transfers with a fee and request replay tracking.
- Server-side issuance, burning, supply cap and transaction history.
- Admin-only mint, burn, block/unblock, fee/difficulty/reward settings and backup.
- SHA-256 proof-of-work job issuance and server-side proof validation.
- Desktop wallet, Pocket wallet UI, miner, admin console, explorer and order-board UI.
- GitHub raw installer.

Limitations that must remain explicit:
- This is a centralized single-server ledger, not a decentralized blockchain.
- Rednet is unencrypted and does not authenticate the sender. Use only on a trusted,
  isolated Minecraft network; do not treat game coins as real-world money.
- The client-provided `device` value can be spoofed. Pocket UI has no miner, and the
  server rejects requests marked `pocket`, but hardware identity cannot be proven
  using ordinary Rednet.
- The exchange currently stores/cancels limit orders; it does not match or settle
  trades and does not support verified item-for-coin exchange.
- Automatic difficulty retargeting, robust per-client rate limiting, secure random
  generation, encrypted sessions, tamper-evident database journaling and crash-safe
  transactions are not included.
- The serialized database is suitable for a small test world only. Keep backups.
- Review and test all Lua files in your exact CC:Tweaked build before deployment.
