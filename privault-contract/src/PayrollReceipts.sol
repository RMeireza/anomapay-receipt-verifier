// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {FHE, ebool, euint64, externalEuint64} from "@fhevm/solidity/lib/FHE.sol";
import {ZamaMultiChainConfig} from "@fhevm/solidity/config/ZamaConfig.sol";

/// @title PayrollReceipts - encrypted payroll receipts on Zama FHEVM (BSC testnet)
/// @notice Employer records each salary as an encrypted euint64. Salaries and
/// the batch total never appear in plaintext onchain. The employee alone can
/// grant a verifier exact-amount decryption, or create a threshold proof
/// (amount >= threshold) whose encrypted boolean only that verifier can
/// decrypt. Sealing a batch publishes exactly one bit: whether the encrypted
/// sum of receipts equals the employer's encrypted declared total. That is
/// auditor reconciliation without revealing any salary or the total.
/// @dev Addresses, employee count, period and timing stay public (Zama
/// confidential-token property). This contract records receipts; moving
/// cUSDCMock (ERC-7984) is the frontend/payment leg, not claimed here.
contract PayrollReceipts is ZamaMultiChainConfig {
    struct Batch {
        address employer;
        uint32 period; // YYYYMM
        euint64 declaredTotal;
        euint64 runningSum;
        ebool sumMatchesDeclared;
        uint32 receiptCount;
        bool isSealed;
    }

    uint256 public nextBatchId = 1;
    mapping(uint256 => Batch) private _batches;
    mapping(uint256 => mapping(address => euint64)) private _receipts;
    mapping(uint256 => mapping(address => bool)) private _hasReceipt;
    // batchId => employee => verifier => latest threshold-proof handle
    mapping(uint256 => mapping(address => mapping(address => ebool))) private _thresholdProofs;
    // batchId => employee => verifier => plaintext threshold that proof used.
    // The threshold is public by design: a verifier must be able to check
    // WHICH bound was proven, or an employee could prove ">= 1" and claim
    // ">= 500". Only the salary stays encrypted.
    mapping(uint256 => mapping(address => mapping(address => uint64))) private _thresholdValues;

    event BatchCreated(uint256 indexed batchId, address indexed employer, uint32 period);
    event ReceiptRecorded(uint256 indexed batchId, address indexed employee);
    event BatchSealed(uint256 indexed batchId, uint32 receiptCount);
    event ExactDisclosureGranted(uint256 indexed batchId, address indexed employee, address indexed verifier);
    event ThresholdProofCreated(
        uint256 indexed batchId, address indexed employee, address indexed verifier, uint64 threshold
    );

    error BatchNotFound();
    error NotEmployer();
    error BatchAlreadySealed();
    error DuplicateReceipt();
    error NoReceipt();
    error ZeroAddress();
    error BadPeriod();

    function createBatch(uint32 period, externalEuint64 encryptedDeclaredTotal, bytes calldata inputProof)
        external
        returns (uint256 batchId)
    {
        uint32 month = period % 100;
        if (period < 200001 || month == 0 || month > 12) revert BadPeriod();
        batchId = nextBatchId++;
        Batch storage b = _batches[batchId];
        b.employer = msg.sender;
        b.period = period;
        b.declaredTotal = FHE.fromExternal(encryptedDeclaredTotal, inputProof);
        FHE.allowThis(b.declaredTotal);
        FHE.allow(b.declaredTotal, msg.sender);
        emit BatchCreated(batchId, msg.sender, period);
    }

    function recordReceipt(
        uint256 batchId,
        address employee,
        externalEuint64 encryptedAmount,
        bytes calldata inputProof
    ) external {
        Batch storage b = _batch(batchId);
        if (msg.sender != b.employer) revert NotEmployer();
        if (b.isSealed) revert BatchAlreadySealed();
        if (employee == address(0) || employee == b.employer) revert ZeroAddress();
        if (_hasReceipt[batchId][employee]) revert DuplicateReceipt();

        euint64 amount = FHE.fromExternal(encryptedAmount, inputProof);
        _receipts[batchId][employee] = amount;
        _hasReceipt[batchId][employee] = true;
        b.receiptCount += 1;
        // v2 ACL fix: the first receipt must NOT alias runningSum to the
        // receipt handle. Aliasing meant the employer grant on the sum was
        // also a grant on that employee's exact salary handle, breaking
        // "employee alone controls exact disclosure" for single-receipt
        // batches (found onchain Dec 27, batch 1). Adding encrypted zero
        // forces a distinct handle. The employer gets no ACL on the sum at
        // all: they declared the total and the seal bit is public, so sum
        // decryption would only ever re-reveal known values.
        b.runningSum = b.receiptCount == 1 ? FHE.add(amount, FHE.asEuint64(0)) : FHE.add(b.runningSum, amount);

        FHE.allowThis(amount);
        FHE.allow(amount, employee);
        FHE.allowThis(b.runningSum);
        emit ReceiptRecorded(batchId, employee);
    }

    /// @notice Seal and publish one bit: encrypted sum == encrypted declared total.
    function sealBatch(uint256 batchId) external {
        Batch storage b = _batch(batchId);
        if (msg.sender != b.employer) revert NotEmployer();
        if (b.isSealed) revert BatchAlreadySealed();
        b.isSealed = true;
        b.sumMatchesDeclared = FHE.eq(b.runningSum, b.declaredTotal);
        FHE.allowThis(b.sumMatchesDeclared);
        FHE.makePubliclyDecryptable(b.sumMatchesDeclared);
        emit BatchSealed(batchId, b.receiptCount);
    }

    /// @notice Employee grants one verifier decryption of their exact amount.
    function grantExactDisclosure(uint256 batchId, address verifier) external {
        if (verifier == address(0)) revert ZeroAddress();
        euint64 amount = _receipt(batchId, msg.sender);
        FHE.allow(amount, verifier);
        emit ExactDisclosureGranted(batchId, msg.sender, verifier);
    }

    /// @notice Employee creates amount >= threshold proof for one verifier.
    /// The verifier learns the boolean only, never the amount. The threshold
    /// itself is plaintext and stored, so the verifier can confirm the exact
    /// bound that was proven (an encrypted, employee-chosen threshold would
    /// let ">= 1" masquerade as ">= 500").
    function proveAtLeast(uint256 batchId, address verifier, uint64 threshold) external returns (ebool) {
        if (verifier == address(0)) revert ZeroAddress();
        euint64 amount = _receipt(batchId, msg.sender);
        ebool ok = FHE.ge(amount, FHE.asEuint64(threshold));
        FHE.allowThis(ok);
        FHE.allow(ok, msg.sender);
        FHE.allow(ok, verifier);
        _thresholdProofs[batchId][msg.sender][verifier] = ok;
        _thresholdValues[batchId][msg.sender][verifier] = threshold;
        emit ThresholdProofCreated(batchId, msg.sender, verifier, threshold);
        return ok;
    }

    function batchInfo(uint256 batchId)
        external
        view
        returns (address employer, uint32 period, uint32 receiptCount, bool isSealed)
    {
        Batch storage b = _batch(batchId);
        return (b.employer, b.period, b.receiptCount, b.isSealed);
    }

    function receiptHandle(uint256 batchId, address employee) external view returns (euint64) {
        return _receipt(batchId, employee);
    }

    function sumMatchesDeclaredHandle(uint256 batchId) external view returns (ebool) {
        return _batch(batchId).sumMatchesDeclared;
    }

    function thresholdProofHandle(uint256 batchId, address employee, address verifier)
        external
        view
        returns (ebool)
    {
        return _thresholdProofs[batchId][employee][verifier];
    }

    /// @notice Plaintext threshold bound to the latest proof for this verifier.
    function thresholdValue(uint256 batchId, address employee, address verifier) external view returns (uint64) {
        return _thresholdValues[batchId][employee][verifier];
    }

    /// @notice ACL check for security center / unauthorized-decrypt evidence.
    function receiptDecryptAllowed(uint256 batchId, address employee, address account)
        external view returns (bool) { return FHE.isAllowed(_receipt(batchId, employee), account); }
    function thresholdDecryptAllowed(uint256 batchId, address employee, address verifier, address account)
        external view returns (bool) { return FHE.isAllowed(_thresholdProofs[batchId][employee][verifier], account); }

    function _batch(uint256 batchId) internal view returns (Batch storage b) {
        b = _batches[batchId];
        if (b.employer == address(0)) revert BatchNotFound();
    }

    function _receipt(uint256 batchId, address employee) internal view returns (euint64) {
        _batch(batchId);
        if (!_hasReceipt[batchId][employee]) revert NoReceipt();
        return _receipts[batchId][employee];
    }
}
