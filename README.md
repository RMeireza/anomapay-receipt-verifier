# AnomaPay Receipt Verifier

Private payroll receipts with selective disclosure, built for the BNB Chain Privacy Hackathon (AnomaPay track, "Onchain Privacy Made Easy").

**Status: early build, waiting on Heliax credentials** for Anoma Pay backend / indexer / Envio access (asked Dec 17, 2026). No live on-chain demo yet, and nothing in this repo claims otherwise. If credentials do not land by the Dec 22 office hours, the plan pivots and this README will say so.

## The problem

Private payroll usually stops at hiding the payment. The worker still has to prove income to a bank, a landlord, or an auditor, and today that means handing over a full payslip, a bank statement, or a screenshot that exposes more than the one fact being proven.

## The idea

- Employer deposits a public total and distributes salaries through a shielded multi-receiver flow (AnomaPay).
- Each employee receives a **receipt** (URL fragment or QR code) bound to the employer, the pay period, and the deposit transaction.
- A **zero-wallet verifier** checks the receipt in the browser. The bank or landlord needs no wallet, no account, and no app install.
- The employee chooses what to disclose: the exact amount, or only a threshold claim ("paid at least X this period").
- An auditor can reconcile one pay cycle against the public deposit total, without spending keys and without seeing other cycles.

The wedge is the proof a worker can show without a wallet, not the payment itself.

## Receipt modes

Modes are kept strictly separate, and the verifier always shows which mode it checked:

1. **Exact** — signed receipt bound to employer key, period, amount, and deposit tx/resource.
2. **Threshold attestation** — employer-signed statement that pay met a threshold. This is an attestation, **not zero-knowledge**, and it is never labelled as ZK.
3. **Threshold ZK** — only if a real circuit is implemented and verified. Until then this mode does not exist in the product, and the UI will not pretend it does.

Receipts use strict schemas, base-unit integer amount strings (no floats), `YYYY-MM` periods, and EIP-712 signatures with a distinct primary type per mode, domain-bound to the chain. The verifier checks the deposit Transfer log (asset, from, forwarder, value), rejects claims above the deposit, and treats expiry/timestamp problems as visible warnings, not silent passes. Receipt data travels in the URL fragment, so it is not sent to the app server.

## Honest trust table

This is not zero-trust, and the README says so up front:

| Observer | Can see | Cannot see | Residual risk |
|---|---|---|---|
| Public chain | Employer, total deposited, batch tx, timestamp, exit address/amount | Employee addresses or individual salaries from shielded state | Amount/timing correlation on an immediate exact-amount exit |
| Employee | Own amount and period, employer total | Co-worker salaries | — |
| Bank / landlord (verifier) | Only what the receipt mode discloses: exact amount, or threshold met | Co-workers, other months, employer balance | Screenshot/resharing of what was disclosed |
| Auditor | Scoped one-cycle receipts and the deposit total | Other cycles; no spending keys | An omitted receipt, unless declared change is verified |
| Proving backend | May temporarily see sender, receiver, asset, amount for proof/compliance | Cannot spend funds | Trust the operator not to log or leak; self-hosting removes this observer |

More leakage, stated plainly:

- The deposit total proves funding, not distribution.
- Batch size and gas may hint at headcount.
- The URL fragment avoids the app server, but RPC and IP metadata still exist.
- Exiting reveals an address and amount; the app will warn against immediate exact-amount withdrawal.

**Non-claims:** not trustless against the prover, endpoint compromise, network-level anonymity, collusion, ongoing employment, or receipt revocation.

## Planned build

- Receipt schema + pure verifier function (injected RPC and clock, so it is fully testable offline)
- Tests: schema validation, tamper detection, cross-mode and cross-chain replay, mocked RPC, auditor dedupe/reconciliation, fragment hardening
- Zero-wallet verifier page (QR / link in, plain-language verdict out)
- AnomaPay SDK integration once Heliax credentials arrive; Sepolia end-to-end test transaction if the backend supports it (no BSC mainnet funds for testing)
- Auditor reconciliation view for one pay cycle

## Timeline

- Dec 17, 2026: concept, threat model, receipt spec; Heliax credentials requested
- Dec 22, 2026: hackathon office hours; credential go/no-go gate
- Jan 15, 2027 23:59 UTC: submission deadline (codebase + app + X post + video via HackQuest)

## Builder

Rizky Meireza (azeriem / AzeriemX), Bandung area, Indonesia. Solo entry, built in the evenings (GMT+7).
