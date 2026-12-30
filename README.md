# Privault — confidential payroll receipts (Zama track)

BNB Chain Privacy Hackathon, **Zama Confidential Onchain Finance** track.
Submitted on HackQuest Dec 29, 2026, ahead of the Jan 15, 2027 23:59 UTC
close. Prize pool for the track: 10,000 cUSDT total, up to 5 winners
(not USD cash).

**Your salary is private. Your eligibility is provable.**

- Live demo (BSC testnet, chain 97):
  https://raw.githack.com/RMeireza/anomapay-receipt-verifier/047217e406b370a56e02ab04ff6d3a70f568657e/privault/index.html
- Demo video: https://youtube.com/shorts/NnFYyo0tz94
- Contract (BSC testnet): `0x5e54797d81c52d5f185ff6a594ef472f14ab0ec7`
  https://testnet.bscscan.com/address/0x5e54797d81c52d5f185ff6a594ef472f14ab0ec7

## What it does

An employer records each salary as an encrypted `euint64` (Zama fhEVM)
plus an encrypted declared batch total. Salaries and the total never
appear in plaintext onchain.

- **Employee** decrypts their own salary, grants one verifier exact
  disclosure, or creates a threshold proof (salary >= threshold). The
  verifier learns one boolean only, and the threshold is plaintext and
  stored onchain so the verifier can confirm exactly which bound was
  proven. This is an FHE comparison, not a ZK proof.
- **Auditor** gets one bit: sealing a batch publicly reveals only
  whether the encrypted sum of receipts equals the encrypted declared
  total. No salary, no total.
- **Public by design:** addresses, headcount, period, timing. The
  employer knows the salary they issued.

## Live evidence (BSC testnet, Dec 27, 2026)

Demo batch 1, period 202612, salary 1250 recorded encrypted and sealed:

- Verifier threshold proof (>= 1000) decrypted **TRUE**; the verifier
  never saw the amount.
- Employee decrypted their own receipt: 1250.
- Unauthorized stranger decrypt: **DENIED** by the relayer.
- Auditor seal bit (encrypted sum == declared total): **TRUE**.

Transaction hashes and the ACL matrix are in the evidence pack in this
repo. Anyone can re-check them against the contract address above.

## Honest limits

- Privault is a **receipt credential, not payroll settlement**. The
  contract records encrypted receipts; it does not move tokens. A
  cUSDCMock ERC-7984 payment leg is future work, not integrated.
- Known limit, disclosed: in a single-receipt batch the running-sum
  handle aliases the receipt handle, so the employer (who issued and
  knows that salary) also holds decrypt ACL on it. A v2 fix is built
  and forge-tested locally (8/8) but is **not** the deployed contract.
- Testnet only; no mainnet funds. Source verification is not an audit.

## Repo map

- `privault/` — live demo frontend (Zama relayer SDK, BSC testnet)
- `privault-contract/` — PayrollReceipts Solidity source, tests, docs
- `vaultslip/` — earlier JS receipt layer (EIP-712 verifier, chain 97)

## Builder

Rizky Meireza (azeriem / AzeriemX), Bandung area, Indonesia. Solo entry.

License: MIT.
