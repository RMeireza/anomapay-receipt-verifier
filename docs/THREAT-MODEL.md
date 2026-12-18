# Threat Model, Private Payroll Receipt

Short version: individual salaries hidden from public chain, co-workers, and verifiers. Not zero-trust. Proving backend may temporarily see witness data, deposit and exit amounts are public, receipt proof strength depends on mode shown in verifier.

Flow: employer public deposit, shielded multi-receiver distribution, employee receipt in URL fragment or QR, zero-wallet verifier checks signature/proof and public deposit tx, auditor reconciles one cycle.

Observers:
- Public chain sees employer, total deposited, batch tx, timestamp, exit address/amount. Cannot see employee addresses or individual salaries from shielded state. Risk amount/timing correlation on immediate exact exit.
- Employee sees own amount/period and employer total. Cannot see co-worker salaries.
- Landlord/bank sees exact receipt mode, or threshold mode only. Cannot see co-workers, other months, employer balance. Risk screenshot/resharing.
- Auditor sees scoped one-cycle receipts and deposit total. No spending keys. Risk omitted receipt unless change verified.
- Proving backend may temporarily see sender, receiver, asset, amount for proof/compliance. Cannot spend funds. Trust operator not to log/leak; self-hosting removes observer.

Leakage: deposit total is funded total, not proof distributed. Batch size/gas may hint headcount. Receipt fragment avoids app server, RPC/IP metadata remains. Exit reveals address/amount, warn against immediate exact withdrawal.

Receipt modes:
- Mode 1 exact signed receipt bound to employer key, period, amount, deposit tx/resource.
- Mode 2 threshold claim. Status to update: real ZK circuit OR signed employer attestation, never label attestation as ZK.

Non-claims: not trustless against prover, endpoint compromise, network anonymity, collusion, ongoing employment, or receipt revocation.
