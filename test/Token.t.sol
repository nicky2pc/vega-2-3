// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {BeaconProxy} from "@openzeppelin/contracts/proxy/beacon/BeaconProxy.sol";
import {VersionedBeacon} from "../src/VersionedBeacon.sol";
import {TokenV1} from "../src/TokenV1.sol";
import {TokenV2} from "../src/TokenV2.sol";
import {TokenV3} from "../src/TokenV3.sol";

contract TokenV1Test is Test {
    VersionedBeacon beacon;
    BeaconProxy proxy;
    TokenV1 token;
    address owner;
    address alice;
    address bob;

    function setUp() public {
        owner = makeAddr("owner");
        alice = makeAddr("alice");
        bob = makeAddr("bob");

        TokenV1 implV1 = new TokenV1();
        bytes memory initData = abi.encodeCall(
            TokenV1.initialize,
            ("VegaToken", "VGT", 1_000_000e18, owner)
        );

        vm.prank(owner);
        beacon = new VersionedBeacon(address(implV1), owner);
        proxy = new BeaconProxy(address(beacon), initData);

        token = TokenV1(address(proxy));
    }

    function test_initialize_setsNameAndSymbol() public view {
        assertEq(token.name(), "VegaToken");
        assertEq(token.symbol(), "VGT");
    }

    function test_initialize_mintsSupplyToOwner() public view {
        assertEq(token.totalSupply(), 1_000_000e18);
        assertEq(token.balanceOf(owner), 1_000_000e18);
    }

    function test_version_returnsV1() public view {
        assertEq(token.version(), "V1");
    }

    function test_transfer_works() public {
        vm.prank(owner);
        token.transfer(alice, 100e18);
        assertEq(token.balanceOf(alice), 100e18);
        assertEq(token.balanceOf(owner), 1_000_000e18 - 100e18);
    }

    function test_approve_and_transferFrom() public {
        vm.prank(owner);
        token.approve(alice, 50e18);
        assertEq(token.allowance(owner, alice), 50e18);

        vm.prank(alice);
        token.transferFrom(owner, bob, 50e18);
        assertEq(token.balanceOf(bob), 50e18);
    }

    function test_cannotInitializeTwice() public {
        vm.expectRevert();
        token.initialize("Other", "OTH", 1e18, alice);
    }
}

contract TokenV2Test is Test {
    VersionedBeacon beacon;
    BeaconProxy proxy;
    TokenV2 token;
    address owner;
    address alice;

    function setUp() public {
        owner = makeAddr("owner");
        alice = makeAddr("alice");

        // Start with V1, upgrade to V2
        TokenV1 implV1 = new TokenV1();
        TokenV2 implV2 = new TokenV2();

        bytes memory initData = abi.encodeCall(
            TokenV1.initialize,
            ("VegaToken", "VGT", 1_000_000e18, owner)
        );

        vm.prank(owner);
        beacon = new VersionedBeacon(address(implV1), owner);
        proxy = new BeaconProxy(address(beacon), initData);

        // Upgrade beacon to V2
        vm.prank(owner);
        beacon.upgradeToVersion(address(implV2));

        token = TokenV2(address(proxy));
    }

    function test_version_returnsV2() public view {
        assertEq(token.version(), "V2");
    }

    function test_existingBalanceSurvivesUpgrade() public view {
        assertEq(token.balanceOf(owner), 1_000_000e18);
    }

    function test_mint_ownerCanMint() public {
        vm.prank(owner);
        token.mint(alice, 500e18);
        assertEq(token.balanceOf(alice), 500e18);
        assertEq(token.totalSupply(), 1_000_000e18 + 500e18);
    }

    function test_mint_nonOwnerReverts() public {
        vm.prank(alice);
        vm.expectRevert();
        token.mint(alice, 500e18);
    }

    function test_rollback_disablesMint() public {
        // Roll back to V1 — mint should no longer exist
        vm.prank(owner);
        beacon.rollbackTo(0);

        // Call mint via low-level — expect revert (function doesn't exist in V1)
        (bool success,) = address(proxy).call(
            abi.encodeWithSignature("mint(address,uint256)", alice, 1e18)
        );
        assertFalse(success);
    }
}

contract TokenV3Test is Test {
    VersionedBeacon beacon;
    BeaconProxy proxy;
    TokenV3 token;
    address owner;
    address alice;

    function setUp() public {
        owner = makeAddr("owner");
        alice = makeAddr("alice");

        TokenV1 implV1 = new TokenV1();
        TokenV2 implV2 = new TokenV2();
        TokenV3 implV3 = new TokenV3();

        bytes memory initData = abi.encodeCall(
            TokenV1.initialize,
            ("VegaToken", "VGT", 1_000_000e18, owner)
        );

        vm.prank(owner);
        beacon = new VersionedBeacon(address(implV1), owner);
        proxy = new BeaconProxy(address(beacon), initData);

        vm.prank(owner);
        beacon.upgradeToVersion(address(implV2));
        vm.prank(owner);
        beacon.upgradeToVersion(address(implV3));

        token = TokenV3(address(proxy));
    }

    function test_version_returnsV3() public view {
        assertEq(token.version(), "V3");
    }

    function test_burn_reducesSupply() public {
        vm.prank(owner);
        token.burn(100e18);
        assertEq(token.totalSupply(), 1_000_000e18 - 100e18);
        assertEq(token.balanceOf(owner), 1_000_000e18 - 100e18);
    }

    function test_maxSupply_zeroMeansUnlimited() public {
        assertEq(token.maxSupply(), 0);
        // Should mint freely when maxSupply == 0
        vm.prank(owner);
        token.mint(alice, 999_999_999e18);
    }

    function test_setMaxSupply_andEnforced() public {
        vm.prank(owner);
        token.setMaxSupply(2_000_000e18);
        assertEq(token.maxSupply(), 2_000_000e18);

        // Can mint up to cap
        vm.prank(owner);
        token.mint(alice, 999_999e18);

        // Cannot exceed cap — try to mint 2e18, would push total to 2_000_001e18
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(
            TokenV3.MaxSupplyExceeded.selector,
            2_000_000e18,
            1_000_000e18 + 999_999e18 + 2e18
        ));
        token.mint(alice, 2e18);
    }

    function test_setMaxSupply_onlyOwner() public {
        vm.prank(alice);
        vm.expectRevert();
        token.setMaxSupply(1e18);
    }

    function test_maxSupplyStorage_survivesRollbackAndReupgrade() public {
        vm.prank(owner);
        token.setMaxSupply(2_000_000e18);

        // Rollback to V2
        vm.prank(owner);
        beacon.rollbackTo(1);

        // Re-upgrade to V3
        vm.prank(owner);
        beacon.rollbackTo(2);

        // maxSupply is still set in the ERC-7201 slot
        assertEq(token.maxSupply(), 2_000_000e18);
    }
}
