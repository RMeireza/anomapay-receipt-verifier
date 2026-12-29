# Privault evidence pack — Zama track, BSC testnet (chain 97)

Re-verified read-only via public RPC (bsc-testnet-rpc.publicnode.com)
Dec 29 2026 evening, block 151,315,460. No signing, no spend.
Anyone can reproduce every check below with the contract address and
the view functions named; nothing here relies on screenshots alone.

## Contract
- PayrollReceipts: 0x5e54797d81c52d5f185ff6a594ef472f14ab0ec7
  https://testnet.bscscan.com/address/0x5e54797d81c52d5f185ff6a594ef472f14ab0ec7
- Deploy tx: 0x74429eb4347fe408c4d8e38ebfb9aad7d9902f8751ff438e4165401753b2b267
  https://testnet.bscscan.com/tx/0x74429eb4347fe408c4d8e38ebfb9aad7d9902f8751ff438e4165401753b2b267
- Deployed code size 10,133 bytes (Dec 29 read).

## Seeded demo batch 1 (period 202612)
batchInfo(1) Dec 29: employer 0xbd34544a8ffe67382bb5ee32d0393ad4098c70a5,
period 202612, receiptCount 1, isSealed true.
- createBatch:    https://testnet.bscscan.com/tx/0x36e2c46718f7d9bb4d7e52d94cd0ef82101721cfda878a5f1e741d873a9d4d65 (block 150857824)
- recordReceipt:  https://testnet.bscscan.com/tx/0x1908ed8cbf06a4d1cdfd82059bde819b79f5d580ff5b0ddd2d89002f55841a9a (block 150857922)
- sealBatch:      https://testnet.bscscan.com/tx/0xb78eb5cfb6fcbe591540f5cd9b44d7d4f3abb05d73279449ddec84d1187ffe20 (block 150857957)
- proveAtLeast:   https://testnet.bscscan.com/tx/0xdd0ef351fd2896485cf54a2d1f89937cc05abef1380d89768e2f46293c63e229 (block 150858811)

## Live flow results (Dec 27, azeriem's phone, BSC testnet)
- SEAL: salary 1250 recorded encrypted; no plaintext amount onchain.
- BOSS/verifier: proveAtLeast(1, verifier, 1000) decrypted TRUE;
  thresholdValue(1, employee, verifier) = 1000 onchain (re-read Dec 29).
  Verifier learned one boolean, never the amount. FHE boolean, not ZK.
- Stranger unauthorized decrypt: DENIED by relayer (Dec 27 12:09 WIB).
- LOOT: employee decrypted own amount 1250 (Dec 27 12:13 WIB).
- AUDIT: public seal bit sum == declared decrypted TRUE (Dec 27 12:15 WIB).

## ACL matrix (RPC reads, Dec 29, block 151,315,460)
Employee 0xb46c5d2ebc83e313909dd56c60cfb63c63d48c29,
verifier = employer 0xbd34544a8ffe67382bb5ee32d0393ad4098c70a5 in this demo,
unaffiliated test account 0x000000000000000000000000000000000000dEaD.
- receiptDecryptAllowed(1, employee, employee) = true
- receiptDecryptAllowed(1, employee, employer) = true  <- known limit, below
- receiptDecryptAllowed(1, employee, unaffiliated) = false
- thresholdDecryptAllowed(1, employee, verifier, verifier) = true
- thresholdDecryptAllowed(1, employee, verifier, unaffiliated) = false

## Known limit (disclosed, fix ready locally)
In this single-receipt batch the running-sum handle aliases the receipt
handle, so the employer also holds receipt ACL. The employer issued and
knows that salary, so no new party learns it. A v2 fix (first receipt:
runningSum = amount + encrypted 0; employer sum ACL removed) is built
and forge-tested locally 8/8 (Dec 28) but NOT deployed; the live
contract above still has this limit until redeploy + reseed.
Do not claim live = v2.

## Honest scope
The contract records encrypted payroll receipts; it does not move
tokens. cUSDCMock ERC-7984 payment leg is future work, not integrated.
Testnet only; no mainnet funds. Source verification is not an audit.

## Still pending for the submission pack
- TRUE / DENIED screenshot files from azeriem's phone (live results
  above are RPC + session verified; screenshots are presentation only).
- Final public repo URL (MIT LICENSE added locally Dec 29, unpublished).
- Final 3-min video URL, X thread URL, HackQuest submit (target Jan 14).
