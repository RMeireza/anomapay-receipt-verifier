// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {externalEuint64, euint64, ebool} from "encrypted-types/EncryptedTypes.sol";
import {TestFhevm} from "@fhevm/forge/TestFhevm.sol";
import {PayrollReceipts} from "../src/PayrollReceipts.sol";
import {FHE} from "@fhevm/solidity/lib/FHE.sol";

contract PayrollReceiptsTest is TestFhevm {
    PayrollReceipts internal payroll;
    address internal employer = makeAddr("employer");
    address internal alice = makeAddr("alice");
    address internal bob = makeAddr("bob");
    address internal bank = makeAddr("bank");

    function setUp() public override {
        super.setUp();
        payroll = new PayrollReceipts();
    }

    function _batch(uint64 declared) internal returns (uint256 id) {
        (externalEuint64 enc, bytes memory proof) = encryptUint64(declared, address(payroll), employer);
        vm.prank(employer);
        id = payroll.createBatch(202612, enc, proof);
    }

    function _pay(uint256 id, address employee, uint64 amount) internal {
        (externalEuint64 enc, bytes memory proof) = encryptUint64(amount, address(payroll), employer);
        vm.prank(employer);
        payroll.recordReceipt(id, employee, enc, proof);
    }

    function test_sealedSumMatchesDeclared_publishesOnlyBoolean() public {
        uint256 id = _batch(5000);
        _pay(id, alice, 3000);
        _pay(id, bob, 2000);
        vm.prank(employer);
        payroll.sealBatch(id);
        assertTrue(decryptPublic(payroll.sumMatchesDeclaredHandle(id)));
    }

    function test_sealedSumMismatch_isFalse() public {
        uint256 id = _batch(5000);
        _pay(id, alice, 3000);
        vm.prank(employer);
        payroll.sealBatch(id);
        assertFalse(decryptPublic(payroll.sumMatchesDeclaredHandle(id)));
    }

    function test_thresholdProof_trueAndFalse() public {
        uint256 id = _batch(3000);
        _pay(id, alice, 3000);
        vm.prank(alice);
        payroll.proveAtLeast(id, bank, 2500);
        assertTrue(decrypt(payroll.thresholdProofHandle(id, alice, bank), address(payroll), "bank"));
        // verifier can read back exactly which bound was proven
        assertEq(payroll.thresholdValue(id, alice, bank), 2500);

        vm.prank(alice);
        payroll.proveAtLeast(id, bank, 3500);
        assertFalse(decrypt(payroll.thresholdProofHandle(id, alice, bank), address(payroll), "bank"));
        assertEq(payroll.thresholdValue(id, alice, bank), 3500);
    }

    function test_exactDisclosure_employeeDecryptsOwn() public {
        uint256 id = _batch(3000);
        _pay(id, alice, 3000);
        vm.prank(alice);
        payroll.grantExactDisclosure(id, bank);
        assertEq(decrypt(payroll.receiptHandle(id, alice), address(payroll), "bank"), 3000);
        assertEq(decrypt(payroll.receiptHandle(id, alice), address(payroll), "alice"), 3000);
    }

    function test_guards() public {
        uint256 id = _batch(3000);
        _pay(id, alice, 3000);
        // duplicate receipt
        (externalEuint64 enc, bytes memory proof) = encryptUint64(1, address(payroll), employer);
        vm.prank(employer);
        vm.expectRevert(PayrollReceipts.DuplicateReceipt.selector);
        payroll.recordReceipt(id, alice, enc, proof);
        // non-employer cannot record or seal
        vm.prank(bob);
        vm.expectRevert(PayrollReceipts.NotEmployer.selector);
        payroll.sealBatch(id);
        // bob has no receipt, cannot disclose alice's
        vm.prank(bob);
        vm.expectRevert(PayrollReceipts.NoReceipt.selector);
        payroll.grantExactDisclosure(id, bank);
        // sealed batch rejects more receipts
        vm.prank(employer);
        payroll.sealBatch(id);
        (externalEuint64 enc2, bytes memory proof2) = encryptUint64(1, address(payroll), employer);
        vm.prank(employer);
        vm.expectRevert(PayrollReceipts.BatchAlreadySealed.selector);
        payroll.recordReceipt(id, bob, enc2, proof2);
    }

    // External wrappers so vm.expectRevert can observe decrypt failures.
    function decryptAmountAs(euint64 handle, string memory label) external returns (uint64) {
        return decrypt(handle, address(payroll), label);
    }
    function decryptBoolAs(ebool handle, string memory label) external returns (bool) {
        return decrypt(handle, address(payroll), label);
    }

    function test_unauthorizedDecrypt_denied() public {
        uint256 id = _batch(1250);
        _pay(id, alice, 1250);
        // Employee can decrypt own receipt.
        assertEq(decrypt(payroll.receiptHandle(id, alice), address(payroll), "alice"), 1250);
        // ACL: only alice (+contract) allowed; bob/bank/employer are not.
        // NOTE: forge cleartext mock decrypt() does not enforce ACL, so the
        // authoritative local check is FHE.isAllowed; live relayer
        // userDecrypt denial still needs testnet run (manual tap).
        assertTrue(payroll.receiptDecryptAllowed(id, alice, alice));
        assertFalse(payroll.receiptDecryptAllowed(id, alice, bob));
        assertFalse(payroll.receiptDecryptAllowed(id, alice, bank));
        // v2 ACL fix (Dec 28): employer must NOT hold ACL on the receipt
        // handle, even in a single-receipt batch where runningSum would
        // previously alias the receipt. Employer knows the salary it
        // issued offchain, but exact-disclosure control stays employee-only.
        assertFalse(payroll.receiptDecryptAllowed(id, alice, employer));
    }

    function test_singleReceiptBatch_sealStillMatches() public {
        // Regression guard for the v2 runningSum = amount + enc(0) change:
        // one-bit reconciliation must still publish TRUE for batch of one.
        uint256 id = _batch(1250);
        _pay(id, alice, 1250);
        vm.prank(employer);
        payroll.sealBatch(id);
        assertTrue(decryptPublic(payroll.sumMatchesDeclaredHandle(id)));
    }

    function test_verifierDisclosure_booleanOnly() public {
        uint256 id = _batch(1250);
        _pay(id, alice, 1250);
        vm.prank(alice);
        payroll.proveAtLeast(id, bank, 1000);
        // Verifier decrypts TRUE boolean, threshold bound is public/checkable.
        assertTrue(decrypt(payroll.thresholdProofHandle(id, alice, bank), address(payroll), "bank"));
        assertEq(payroll.thresholdValue(id, alice, bank), 1000);
        // Verifier allowed boolean only, NOT exact salary (ACL check).
        assertTrue(payroll.thresholdDecryptAllowed(id, alice, bank, bank));
        assertFalse(payroll.receiptDecryptAllowed(id, alice, bank));
        assertFalse(payroll.thresholdDecryptAllowed(id, alice, bank, bob));
    }
}
