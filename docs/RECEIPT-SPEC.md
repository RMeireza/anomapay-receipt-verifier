# Receipt spec

Status: design spec, implementation in progress. Waiting on Heliax credentials
for Anoma Pay backend / indexer / Envio access (asked Dec 17, 2026). Nothing
here claims a live on-chain integration yet.

## Modes, kept strictly separate

1. **Exact**: employer-signed receipt bound to employer key, pay period,
   amount, and deposit transaction/resource.
2. **Threshold attestation**: employer-signed statement that pay met a
   threshold. This is an attestation, **not zero-knowledge**, and the
   verifier must never label it as ZK.
3. **Threshold ZK**: only if a real circuit is implemented and verified.
   Until then this mode does not exist in the product.

The verifier always shows which mode it checked. Cross-mode replay must fail:
each mode uses a distinct EIP-712 primary type, domain-bound to the chain,
and the signer must match the employer named in the receipt.

## Receipt fields (strict schema)

- Amounts are base-unit integer strings. No floats, ever.
- Pay period is `YYYY-MM`.
- Supported chains are locked only after verification against the AnomaPay
  backend (docs list Base, Ethereum, Ethereum Sepolia, and BSC; no BSC
  testnet is listed, so Sepolia is the free test path if Heliax confirms it).
- Unknown fields are rejected, not ignored.

## Verifier checks

- Signature recovers to the employer key; domain chain matches the receipt.
- Deposit Transfer log matches on asset, sender, forwarder, and value.
- Claimed amount never exceeds the public deposit total.
- Timestamp/expiry problems are visible warnings (amber), not silent passes.
- Receipt data travels in the URL fragment (base64url, size limit enforced
  before parsing), so it is not sent to the app server.
- The verifier is a pure function with injected RPC and clock, so it is fully
  testable offline. Zero wallet, zero account, zero install for the checker.

## Auditor reconciliation

- Exact mode only.
- Dedupe key: chainId + batchRef + period + commitment.
- Sum of receipts plus declared change must equal the public deposit.
- Declared change is flagged as not proven on-chain unless verified.

## Test targets

Schema validation, tamper detection, cross-mode and cross-chain replay,
mocked RPC, auditor dedupe/reconciliation, fragment hardening.
