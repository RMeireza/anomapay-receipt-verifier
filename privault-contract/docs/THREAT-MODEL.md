# Threat Model — PayrollReceipts (Zama FHE, BSC Testnet)

Short version: salaries and the declared batch total are encrypted
`euint64` ciphertexts onchain. Nobody reads them without an ACL grant.
This is FHE (Zama fhEVM), not zero-knowledge: no ZK proof is produced
or claimed anywhere. Threshold mode is an encrypted boolean comparison.
Addresses, headcount, period, and timing are public by design.

## What each party can and cannot see

| Party | Sees | Does not see |
|---|---|---|
| Public chain observer | Employer + employee addresses, receipt count, period, tx timing, the one sealed bit (sum == declared total, true/false), plaintext threshold values used in proofs | Any salary, the declared total, the running sum |
| Employer | Everything they entered (they encrypt plaintext they already know), declared total, running sum (ACL-granted) | Nothing about their own batch is hidden from them — privacy here is against everyone else |
| Employee | Own salary (ACL grant on own receipt), own threshold results | Co-worker salaries, declared total, running sum |
| Verifier (bank/landlord) | Threshold mode: one boolean + the exact plaintext threshold it was proven against. Exact mode: that one salary, only if the employee grants it | Other employees, other periods, employer totals |
| Auditor | The sealed one-bit reconciliation + public metadata | Salaries and total (that is the point of the seal) |

## Design decisions that close real holes

- **Threshold is plaintext and stored onchain** (`thresholdValue()` +
  event). An encrypted, employee-chosen threshold would let a proof of
  "salary >= 1" be presented as "salary >= 500". The verifier reads
  back exactly which bound was proven. The salary stays encrypted.
- **Seal publishes exactly one bit.** `sumMatchesDeclared` is made
  publicly decryptable; the sum and total ciphertexts are not.
- **Duplicate receipts and post-seal receipts revert**, so a batch
  cannot be quietly padded after sealing. Only the employer records
  or seals; only the employee grants disclosure of their own receipt.

## Honest limits (do not overclaim)

- **Exact disclosure is irrevocable.** `FHE.allow` grants decryption
  permanently; this contract has no revoke. A verifier who was granted
  exact access can decrypt that salary forever and can reshare it.
  Prefer threshold mode; grant exact only deliberately.
- **Employer is trusted for input truth.** The contract proves the
  recorded receipts sum to the declared total. It does not prove the
  employer recorded the *real* salaries, paid anyone, or that a
  receipt corresponds to money received.
- **No tokens move yet.** This contract records encrypted receipts
  only. The cUSDCMock ERC-7984 confidential-transfer payment leg is
  not built; until it is, never claim payment happened onchain.
- **Metadata leaks.** Employee addresses, headcount, period, and
  timing are public. Amount/timing correlation offchain (e.g. an
  immediate exact-amount withdrawal elsewhere) is out of scope.
- **Repeated threshold proofs narrow the salary.** An employee who
  proves against many thresholds lets a verifier binary-search the
  amount. One proof per verifier per period is the safe usage.
- **Endpoint and key compromise are out of scope.** A leaked employee
  key or a screenshot of a decrypted amount defeats everything above.
- **Zama infrastructure trust.** Decryption relies on Zama's
  threshold network / KMS and the fhEVM coprocessor per the protocol's
  own trust assumptions; this app adds no extra trusted server.

## Status

Local only (Dec 22 2026): `forge test` 5/5. Not deployed, no payment
leg, frontend is a labelled static demo. BSC testnet deploy and the
ERC-7984 leg are checklist items, gated on azeriem's testnet wallet.
