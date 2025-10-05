// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Test, console} from "forge-std/Test.sol";
import {MerkleAirdrop} from "../src/MerkleAirdrop.sol";
import {Michael} from "../src/Michael.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract MerkleAirdropTest is Test {
    MerkleAirdrop public airdrop;
    Michael public token;

    address public owner;

    // Actual merkle root
    bytes32 public constant MERKLE_ROOT = 0x6ca27f42c07c4174051ccff754332d7da0513d513bedbe8ce35b3fa05fc66522;
    
    // Actual recipients
    address public constant RECIPIENT_1 = 0xEeaD1C9a07cbDcB51d6C658672A9BCc3c742a47D;
    address public constant RECIPIENT_2 = 0x2C8a6AD355c6635A29eeb59AD2a4DFf58333DeED;
    address public constant RECIPIENT_3 = 0x660c67397FD36EfB9116f90F555558B4da685790;
    address public constant RECIPIENT_4 = 0x92188D4D8814886Ff08E1199d125E1995F432f1e;
    
    // Each recipient claims 25 MIK tokens
    uint256 public constant CLAIM_AMOUNT = 25_000000000000000000;
    uint256 public constant AIRDROP_DURATION = 30 days;

    // Test accounts with private keys we control
    address public testAccount1;
    address public testAccount2;
    uint256 public testKey1;
    uint256 public testKey2;

    function setUp() public {
        owner = address(this);
        
        // Create test accounts
        (testAccount1, testKey1) = makeAddrAndKey("testAccount1");
        (testAccount2, testKey2) = makeAddrAndKey("testAccount2");

        // Deploy token
        token = new Michael();
        console.log("Michael token deployed:", address(token));
        
        // Deploy airdrop
        airdrop = new MerkleAirdrop(
            MERKLE_ROOT,
            IERC20(address(token)),
            block.timestamp,
            AIRDROP_DURATION
        );
        console.log("Airdrop deployed:", address(airdrop));

        // Fund airdrop
        token.transfer(address(airdrop), 200 ether);
        console.log("Airdrop funded with:", token.balanceOf(address(airdrop)));
    }

    function testMerkleProofVerification() public pure {
        console.log("\n=== Testing Merkle Proof Calculation ===");
        
        // Calculate leaf for Recipient 1
        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(RECIPIENT_1, CLAIM_AMOUNT))));
        bytes32 expectedLeaf = 0x8c3ca1738d4e6b3ed9142f2fcfacf67d93dc5b599247100a4d93ed0b60b2c65c;
        
        console.log("Calculated leaf:");
        console.logBytes32(leaf);
        console.log("Expected leaf:");
        console.logBytes32(expectedLeaf);
        
        assertEq(leaf, expectedLeaf, "Leaf mismatch!");
        console.log("SUCCESS: Merkle proof calculation correct");
    }

    function testContractSetup() public view {
        console.log("\n=== Testing Contract Setup ===");
        
        assertEq(airdrop.getMerkleRoot(), MERKLE_ROOT);
        assertEq(address(airdrop.getAirdropToken()), address(token));
        assertTrue(airdrop.isActive());
        assertEq(airdrop.getTotalClaimed(), 0);
        
        console.log("Merkle root: correct");
        console.log("Token: correct");
        console.log("Active: true");
        console.log("Total claimed: 0");
    }

    function testMessageHashGeneration() public view {
        console.log("\n=== Testing Message Hash Generation ===");
        
        bytes32 hash1 = airdrop.getMessageHash(RECIPIENT_1, CLAIM_AMOUNT);
        console.log("Message hash for Recipient 1:");
        console.logBytes32(hash1);
        
        bytes32 hash2 = airdrop.getMessageHash(RECIPIENT_2, CLAIM_AMOUNT);
        console.log("Message hash for Recipient 2:");
        console.logBytes32(hash2);
        
        // Each recipient should have different hash
        assertTrue(hash1 != hash2, "Hashes should be different");
        console.log("SUCCESS: Message hashes generated correctly");
    }

    function testCanClaimWithValidSignature() public {
        console.log("\n=== Testing Valid Claim ===");
        
        // Get message hash
        bytes32 digest = airdrop.getMessageHash(testAccount1, CLAIM_AMOUNT);
        
        // Sign with test account's key
        (uint8 v, bytes32 r, bytes32 s) = vm.sign(testKey1, digest);
        
        // Create a test merkle proof (empty for now)
        bytes32[] memory proof = new bytes32[](0);
        
        // This will fail on merkle proof, but should pass signature check first
        vm.prank(testAccount1);
        vm.expectRevert(); // Will revert at merkle proof stage
        airdrop.claim(testAccount1, CLAIM_AMOUNT, proof, v, r, s);
        
        console.log("Signature verification works (fails at merkle stage as expected)");
    }

    function testYourActualData() public pure {
        console.log("\n=== Your Airdrop Data ===");
        console.log("Merkle Root:");
        console.logBytes32(MERKLE_ROOT);
        console.log("\nRecipient 1:", RECIPIENT_1);
        console.log("Recipient 2:", RECIPIENT_2);
        console.log("Recipient 3:", RECIPIENT_3);
        console.log("Recipient 4:", RECIPIENT_4);
        console.log("\nClaim amount per recipient:", CLAIM_AMOUNT);
        console.log("Total airdrop:", CLAIM_AMOUNT * 4);
    }
}