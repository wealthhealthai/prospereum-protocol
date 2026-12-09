// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../contracts/core/PartnerVault.sol";
import "../contracts/core/CustomerVault.sol";
import "../contracts/core/PSRE.sol";
import "../contracts/periphery/StakingVault.sol";
import "./mocks/MockVaultFactory.sol";
import "./mocks/MockRewardEngine.sol";
import "./mocks/MockERC20.sol";

/**
 * @title MinimalSmartAccount
 * @notice The smallest possible "smart account": a contract that forwards an arbitrary call to a target.
 *         It has NO signature logic at all — no ecrecover, no EIP-712, no ERC-1271 — because the point of
 *         these tests is that the protocol never asks the account how a transaction was authorised. Any
 *         ERC-4337 account, a Safe, or a future EIP-8141 native account would look exactly like this to the
 *         vault contracts: an address that is msg.sender.
 */
contract MinimalSmartAccount {
    function exec(address target, bytes calldata data) external returns (bytes memory) {
        (bool ok, bytes memory ret) = target.call(data);
        require(ok, _revertReason(ret));
        return ret;
    }

    function _revertReason(bytes memory ret) private pure returns (string memory) {
        if (ret.length < 68) return "MinimalSmartAccount: call failed";
        assembly { ret := add(ret, 0x04) }
        return abi.decode(ret, (string));
    }
}

/**
 * @title SignatureAgnosticTest
 * @notice Pins the design rule from the PSRE post-quantum plan v1 (9 Dec 2026), section 4, item A1:
 *
 *         "Vaults identify partners and members by address; signature validation is the account's job."
 *
 *         Every authorisation in PartnerVault, CustomerVault and StakingVault is a plain `msg.sender`
 *         comparison (PartnerVault.onlyOwner, CustomerVault.onlyCustomer / claimVault, StakingVault's
 *         per-caller stake accounting). Nothing reads a signature, nothing requires the caller to be an
 *         EOA, nothing stores a public key. A contract account therefore works as a partner and as a
 *         member today, and keeps working when the account's own signature scheme changes (ERC-4337 now,
 *         EIP-8141 later, post-quantum signers when vendors ship them).
 *
 *         If a future edit adds an EOA-only guard (tx.origin, code.length == 0) or a signature path to any
 *         of these entry points, these two tests fail. That is their job.
 */
contract SignatureAgnosticTest is Test {
    PSRE               public psre;
    PartnerVault       public vault;
    MockVaultFactory   public factoryStub;
    address            public factory;
    address            public rewardEngine;
    StakingVault       public stakingVault;
    MockERC20          public lpToken;

    address public admin       = makeAddr("admin");
    address public treasury    = makeAddr("treasury");
    address public teamVesting = makeAddr("teamVesting");
    address public eoaStranger = makeAddr("eoaStranger");

    MinimalSmartAccount public partnerAccount;  // a contract account acting as the PARTNER
    MinimalSmartAccount public memberAccount;   // a contract account acting as the MEMBER / customer

    uint256 public constant INITIAL_PSRE = 500e18;
    uint256 public genesis;

    function setUp() public {
        genesis = block.timestamp;
        psre = new PSRE(admin, treasury, teamVesting, genesis);

        factoryStub  = new MockVaultFactory();
        factory      = address(factoryStub);
        rewardEngine = address(new MockRewardEngine());

        partnerAccount = new MinimalSmartAccount();
        memberAccount  = new MinimalSmartAccount();

        // The PARTNER is a contract account from the very first call: the factory path hands ownership to
        // whatever address created the vault (PartnerVaultFactory.createVault: caller becomes owner).
        // The mock factory stands in for the factory, exactly as PartnerVault.t.sol does.
        vault = new PartnerVault();
        vm.prank(factory);
        vault.initialize(address(partnerAccount), address(psre), rewardEngine, factory);
        deal(address(psre), address(vault), INITIAL_PSRE);
        vm.prank(factory);
        vault.factoryInit(INITIAL_PSRE);

        // Fund the contract-account partner and approve the vault — through the account itself.
        deal(address(psre), address(partnerAccount), 100_000e18);
        partnerAccount.exec(address(psre), abi.encodeWithSelector(IERC20.approve.selector, address(vault), type(uint256).max));

        // Staking vault for the member path.
        lpToken      = new MockERC20("LP Token", "LP", 18);
        stakingVault = new StakingVault(address(psre), address(lpToken), genesis, admin);
        vm.prank(admin);
        stakingVault.setRewardEngine(rewardEngine);
    }

    // ────────────────────────────────────────────────────────────────────────
    // Test 1 — a contract account as the PARTNER, end to end through the vault path
    // ────────────────────────────────────────────────────────────────────────

    /// @notice Authorisation in PartnerVault is `msg.sender == owner` (modifier onlyOwner). The owner here is a
    ///         contract with no signature logic; every owner-only call succeeds from it and the same call reverts
    ///         from an EOA that is not the owner. Nothing in the path reads a signature or checks code.length on
    ///         the caller.
    function test_partner_contractAccount_ownsAndOperatesVault() public {
        assertEq(vault.owner(), address(partnerAccount), "vault owner is the contract account");
        assertGt(address(partnerAccount).code.length, 0, "the partner really is a contract");

        // buy(): owner-only, from the contract account — succeeds
        uint256 ecoBefore = vault.ecosystemBalance();
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.buy.selector, 1_000e18));
        assertGt(vault.ecosystemBalance(), ecoBefore, "buy() from the contract account moved the ecosystem balance");

        // registerCustomerVault() + distributeToCustomer(): owner-only, from the contract account — succeed
        CustomerVault cv = new CustomerVault();
        cv.initialize(address(vault), address(psre), address(partnerAccount), address(memberAccount));
        factoryStub.setIsCustomerVaultOf(address(cv), address(vault));
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.registerCustomerVault.selector, address(cv)));
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.distributeToCustomer.selector, address(cv), 100e18));
        assertEq(psre.balanceOf(address(cv)), 100e18, "distribution from the contract-account partner landed");

        // The same owner-only call from an EOA that is not the owner reverts on the address comparison —
        // the message is the modifier's, i.e. the check is msg.sender == owner and nothing else.
        vm.prank(eoaStranger);
        vm.expectRevert(bytes("PartnerVault: not owner"));
        vault.buy(1e18);
    }

    // ────────────────────────────────────────────────────────────────────────
    // Test 2 — a contract account as the MEMBER / customer: CustomerVault + StakingVault
    // ────────────────────────────────────────────────────────────────────────

    /// @notice CustomerVault.claimVault authorises `msg.sender == intendedCustomer` (or the parent's owner) and
    ///         withdraw() authorises `msg.sender == customer`; StakingVault keys every stake to msg.sender. The
    ///         member here is a contract with no signature logic: claim, withdraw, stake and unstake all succeed
    ///         from it; a stranger EOA is refused by the address comparison. The RewardEngine's code.length
    ///         guards (new implementation / factory must be contracts) are untouched by this path.
    function test_member_contractAccount_claimsWithdrawsAndStakes() public {
        // Partner (contract account) registers a vault intended for the member (contract account) and funds it.
        CustomerVault cv = new CustomerVault();
        cv.initialize(address(vault), address(psre), address(partnerAccount), address(memberAccount));
        factoryStub.setIsCustomerVaultOf(address(cv), address(vault));
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.buy.selector, 1_000e18));
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.registerCustomerVault.selector, address(cv)));
        partnerAccount.exec(address(vault), abi.encodeWithSelector(PartnerVault.distributeToCustomer.selector, address(cv), 200e18));

        // A stranger EOA cannot claim a vault intended for the contract account.
        vm.prank(eoaStranger);
        vm.expectRevert(bytes("CustomerVault: unauthorized"));
        cv.claimVault(eoaStranger);

        // The contract account claims it for itself — msg.sender == intendedCustomer.
        memberAccount.exec(address(cv), abi.encodeWithSelector(CustomerVault.claimVault.selector, address(memberAccount)));
        assertTrue(cv.customerClaimed(), "claimed");
        assertEq(cv.customer(), address(memberAccount), "the contract account is the customer");

        // withdraw(): onlyCustomer — from the contract account succeeds, from a stranger EOA reverts.
        memberAccount.exec(address(cv), abi.encodeWithSelector(CustomerVault.withdraw.selector, 50e18));
        assertEq(psre.balanceOf(address(memberAccount)), 50e18, "withdrawn to the contract account");
        vm.prank(eoaStranger);
        vm.expectRevert(bytes("CustomerVault: only customer"));
        cv.withdraw(1e18);

        // StakingVault: stake and unstake keyed to msg.sender, from the contract account.
        memberAccount.exec(address(psre), abi.encodeWithSelector(IERC20.approve.selector, address(stakingVault), type(uint256).max));
        memberAccount.exec(address(stakingVault), abi.encodeWithSelector(StakingVault.stakePSRE.selector, 30e18));
        (uint256 stakedBal, ) = stakingVault.totalStakeOf(address(memberAccount));
        assertEq(stakedBal, 30e18, "stake credited to the contract account");
        memberAccount.exec(address(stakingVault), abi.encodeWithSelector(StakingVault.unstakePSRE.selector, 10e18));
        (stakedBal, ) = stakingVault.totalStakeOf(address(memberAccount));
        assertEq(stakedBal, 20e18, "unstake debited from the contract account");
        assertEq(psre.balanceOf(address(memberAccount)), 50e18 - 30e18 + 10e18, "tokens round-tripped to the contract account");

        // A stranger cannot unstake what the contract account staked: the accounting is per msg.sender.
        vm.prank(eoaStranger);
        vm.expectRevert();
        stakingVault.unstakePSRE(1e18);
    }
}
