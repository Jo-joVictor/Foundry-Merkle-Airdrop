// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {IERC20, SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import {EIP712} from "@openzeppelin/contracts/utils/cryptography/EIP712.sol";
import {ECDSA} from "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title MerkleAirdrop
 * @author Jojo Victor
 * @notice Airdrop contract using both Merkle proofs and EIP-712 signatures for dual verification
 * @dev Demonstrates advanced cryptographic verification patterns for portfolio purposes
 */
contract MerkleAirdrop is EIP712, Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // ERRORS

    error MerkleAirdrop__InvalidProof();
    error MerkleAirdrop__AlreadyClaimed();
    error MerkleAirdrop__InvalidSignature();
    error MerkleAirdrop__AirdropExpired();
    error MerkleAirdrop__AirdropNotStarted();
    error MerkleAirdrop__InsufficientBalance();
    error MerkleAirdrop__NoTokensToRecover();

    // STATE VARIABLES

    bytes32 private immutable i_merkleRoot;
    IERC20 private immutable i_airdropToken;
    uint256 private immutable i_expirationTime;
    uint256 private immutable i_startTime;
    
    mapping(address => bool) private s_hasClaimed;
    uint256 private s_totalClaimed;

    bytes32 private constant MESSAGE_TYPEHASH = keccak256("AirdropClaim(address account,uint256 amount)");

    // EVENTS
    event Claimed(address indexed account, uint256 amount);
    event TokensRecovered(address indexed token, uint256 amount);

    // CONSTRUCTOR

    /**
     * @param merkleRoot The root of the merkle tree containing eligible addresses and amounts
     * @param airdropToken The ERC20 token to be airdropped
     * @param startTime Timestamp when claiming starts (use block.timestamp for immediate start)
     * @param duration Duration in seconds for which the airdrop is active (e.g., 30 days = 2592000)
     */
    constructor(
        bytes32 merkleRoot, 
        IERC20 airdropToken,
        uint256 startTime,
        uint256 duration
    ) EIP712("MerkleAirdrop", "1") Ownable(msg.sender) {
        i_merkleRoot = merkleRoot;
        i_airdropToken = airdropToken;
        i_startTime = startTime;
        i_expirationTime = startTime + duration;
    }

    function claim(
        address account, 
        uint256 amount, 
        bytes32[] calldata merkleProof, 
        uint8 v, 
        bytes32 r, 
        bytes32 s
    ) external nonReentrant {
        // Time checks
        if (block.timestamp < i_startTime) {
            revert MerkleAirdrop__AirdropNotStarted();
        }
        if (block.timestamp > i_expirationTime) {
            revert MerkleAirdrop__AirdropExpired();
        }

        // Double claim check
        if (s_hasClaimed[account]) {
            revert MerkleAirdrop__AlreadyClaimed();
        }

        // Balance check
        if (i_airdropToken.balanceOf(address(this)) < amount) {
            revert MerkleAirdrop__InsufficientBalance();
        }

        // Verify EIP-712 signature
        if (!_isValidSignature(account, getMessageHash(account, amount), v, r, s)) {
            revert MerkleAirdrop__InvalidSignature();
        }

        // Verify merkle proof
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(account, amount))));
        if (!MerkleProof.verify(merkleProof, i_merkleRoot, leaf)) {
            revert MerkleAirdrop__InvalidProof();
        }

        // Update state
        s_hasClaimed[account] = true;
        s_totalClaimed += amount;

        // Effects: emit event
        emit Claimed(account, amount);

        // Interactions: transfer tokens
        i_airdropToken.safeTransfer(account, amount);
    }

    /**
     * @notice Recover unclaimed tokens after expiration (only owner)
     * @param token The token address to recover (use address(0) for ETH)
     */
    function recoverTokens(address token) external onlyOwner {
        if (block.timestamp <= i_expirationTime) {
            revert MerkleAirdrop__AirdropExpired();
        }

        if (token == address(0)) {
            // Recover ETH
            uint256 balance = address(this).balance;
            if (balance == 0) revert MerkleAirdrop__NoTokensToRecover();
            payable(owner()).transfer(balance);
            emit TokensRecovered(address(0), balance);
        } else {
            // Recover ERC20
            IERC20 tokenContract = IERC20(token);
            uint256 balance = tokenContract.balanceOf(address(this));
            if (balance == 0) revert MerkleAirdrop__NoTokensToRecover();
            tokenContract.safeTransfer(owner(), balance);
            emit TokensRecovered(token, balance);
        }
    }

    /**
     * @notice Get the EIP-712 hash for a claim
     * @param account The claiming address
     * @param amount The claim amount
     * @return The typed data hash to be signed
     */

    function getMessageHash(address account, uint256 amount) public view returns (bytes32) {
        return _hashTypedDataV4(
            keccak256(abi.encode(MESSAGE_TYPEHASH, account, amount))
        );
    }

    function getMerkleRoot() external view returns (bytes32) {
        return i_merkleRoot;
    }

    function getAirdropToken() external view returns (IERC20) {
        return i_airdropToken;
    }

    function getExpirationTime() external view returns (uint256) {
        return i_expirationTime;
    }

    function getStartTime() external view returns (uint256) {
        return i_startTime;
    }

    function hasClaimed(address account) external view returns (bool) {
        return s_hasClaimed[account];
    }

    function getTotalClaimed() external view returns (uint256) {
        return s_totalClaimed;
    }

    function isActive() external view returns (bool) {
        return block.timestamp >= i_startTime && block.timestamp <= i_expirationTime;
    }

    /**
     * @dev Validates EIP-712 signature
     * @param account Expected signer address
     * @param digest EIP-712 message hash
     * @param v ECDSA signature parameter
     * @param r ECDSA signature parameter
     * @param s ECDSA signature parameter
     * @return bool True if signature is valid and from the account
     */
    
    function _isValidSignature(
        address account, 
        bytes32 digest, 
        uint8 v, 
        bytes32 r, 
        bytes32 s
    ) internal pure returns (bool) {
        (address actualSigner,,) = ECDSA.tryRecover(digest, v, r, s);
        return actualSigner == account;
    }
}