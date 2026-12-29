# PayrollReceipts — confidential payroll receipts (Zama track)

BNB Chain Privacy Hackathon, Zama Confidential Onchain Finance track.
Submit by Jan 15 2027 23:59 UTC (Jan 16 06:59 WIB); target Jan 14 WIB.

## What it does

An employer records each salary as an encrypted `euint64` (Zama fhEVM)
plus an encrypted declared batch total. Salaries and total never appear
in plaintext onchain.

- **Employee** can decrypt their own salary, grant one verifier exact
  disclosure, or create a threshold proof (salary >= threshold). The
  verifier learns one boolean only — and the threshold itself is
  plaintext and stored onchain, so the verifier can confirm exactly
  which bound was proven. This is an FHE comparison, not a ZK proof.
- **Auditor** gets one bit: sealing a batch publicly reveals only
  whether the encrypted sum of receipts equals the encrypted declared
  total. No salary, no total.
- **Public by design:** addresses, headcount, period, timing.

## Honest status (Dec 27 2026, BSC testnet live, batch 1 seeded + proven)

- Product name: **Privault** — "Your salary is private. Your eligibility
  is provable." Receipt credential, not payroll settlement.
- Contract (ACL-view build) deployed BSC testnet chain 97:
  `0x5e54797d81c52d5f185ff6a594ef472f14ab0ec7`,
  deploy tx `0x74429eb4347fe408c4d8e38ebfb9aad7d9902f8751ff438e4165401753b2b267`.
  Demo batch 1 seeded live Dec 27 (period 202612, salary 1250 encrypted,
  sealed): createBatch `0x36e2c46718f7d9bb4d7e52d94cd0ef82101721cfda878a5f1e741d873a9d4d65`,
  recordReceipt `0x1908ed8cbf06a4d1cdfd82059bde819b79f5d580ff5b0ddd2d89002f55841a9a`,
  sealBatch `0xb78eb5cfb6fcbe591540f5cd9b44d7d4f3abb05d73279449ddec84d1187ffe20`,
  proveAtLeast(1000) `0xdd0ef351fd2896485cf54a2d1f89937cc05abef1380d89768e2f46293c63e229`.
  Live Dec 27: verifier boolean TRUE, employee LOOT decrypt 1250,
  stranger unauthorized decrypt DENIED by relayer, AUDIT public bit TRUE.
  RPC re-verified Dec 27 evening: code 10,133 B, `nextBatchId = 2`,
  `batchInfo(1)` sealed, receiptCount 1, `thresholdValue = 1000`.
  Known limit: single-receipt batch reuses the receipt handle as the
  running sum, so the employer (who issued/knows the salary) also has
  decrypt ACL on that handle; v2 fix + reseed is a pre-submit option.
  **v2 fix built locally Dec 28, NOT deployed:** `recordReceipt` now
  forces a distinct running-sum handle (`amount + enc(0)` on the first
  receipt) and grants the employer no ACL on the sum; regression tests
  assert employer `receiptDecryptAllowed == false` in a single-receipt
  batch and the seal bit still publishes TRUE. Local source therefore
  differs from the deployed contract above until a redeploy + reseed
  (needs employer/employee signatures) is approved and done.
- `src/PayrollReceipts.sol` + tests: `forge test` 8/8 Dec 28 (seal match/
  mismatch boolean, threshold true/false + stored threshold value,
  exact disclosure, guards, ACL views: unauthorized denied in local
  mock; live relayer denial still to evidence). Note the forge mock
  `decrypt()` does not enforce ACL, so local ACL evidence is
  `FHE.isAllowed`, not a live denial.
- `frontend/index.html`: live-wired demo (Zama relayer SDK 0.4.5,
  BSC testnet gateway config docs-verified), published copy:
  https://raw.githack.com/RMeireza/anomapay-receipt-verifier/047217e406b370a56e02ab04ff6d3a70f568657e/privault/index.html
  `frontend/zama-sdk.test.mjs` PASS Dec 26 evening.
- Demo video drafts: `../privault-demo-2026-12-26.mp4` (69s) and
  `../privault-demo-2026-12-27.mp4` (73s); final 3-minute cut still owed.
- **Not yet:** final 3-minute video, screenshot evidence pack,
  cUSDCMock ERC-7984 payment leg
  (the contract records receipts; it does not move tokens — do not
  claim otherwise), BscScan source-verify badge for the new contract,
  X thread, HackQuest submission. Employer knows the salary they
  issued; addresses, headcount, period and timing are public.
- Threat model and limits: `docs/THREAT-MODEL.md`. Testnet addresses:
  `docs/ADDRESSES-BSC-TESTNET.md`. UI design + honesty guardrails:
  `DESIGN.md`. HackQuest field draft: `../HACKQUEST-FIELDS-DRAFT.md`.

## Run locally

```bash
forge test   # Foundry, solc 0.8.24, deps pinned in foundry.toml
```

License: MIT (see LICENSE).
