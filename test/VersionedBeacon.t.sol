// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {VersionedBeacon} from "../src/VersionedBeacon.sol";

contract MockImpl {
    function version() external pure returns (string memory) { return "mock"; }
}

contract VersionedBeaconTest is Test {
    VersionedBeacon beacon;
    address owner;
    MockImpl implA;
    MockImpl implB;
    MockImpl implC;

    function setUp() public {
        owner = makeAddr("owner");
        implA = new MockImpl();
        implB = new MockImpl();
        implC = new MockImpl();
        vm.prank(owner);
        beacon = new VersionedBeacon(address(implA), owner);
    }

    function test_constructor_setsInitialVersion() public view {
        assertEq(beacon.versionHistory(0), address(implA));
        assertEq(beacon.currentVersionIndex(), 0);
    }

    function test_implementation_returnsCurrentImpl() public view {
        assertEq(beacon.implementation(), address(implA));
    }

    function test_getVersionCount_returnsOne() public view {
        assertEq(beacon.getVersionCount(), 1);
    }

    function test_upgradeToVersion_addsToHistory() public {
        vm.prank(owner);
        beacon.upgradeToVersion(address(implB));

        assertEq(beacon.versionHistory(1), address(implB));
        assertEq(beacon.currentVersionIndex(), 1);
        assertEq(beacon.getVersionCount(), 2);
        assertEq(beacon.implementation(), address(implB));
    }

    function test_upgradeToVersion_multipleUpgrades() public {
        vm.prank(owner);
        beacon.upgradeToVersion(address(implB));
        vm.prank(owner);
        beacon.upgradeToVersion(address(implC));

        assertEq(beacon.getVersionCount(), 3);
        assertEq(beacon.currentVersionIndex(), 2);
        assertEq(beacon.implementation(), address(implC));
    }

    function test_upgradeToVersion_revertsForNonOwner() public {
        address attacker = makeAddr("attacker");
        vm.prank(attacker);
        vm.expectRevert();
        beacon.upgradeToVersion(address(implB));
    }

    function test_upgradeToVersion_revertsForEOA() public {
        address eoa = makeAddr("eoa");
        vm.prank(owner);
        vm.expectRevert(VersionedBeacon.InvalidImplementation.selector);
        beacon.upgradeToVersion(eoa);
    }

    function test_rollbackTo_switchesIndex() public {
        vm.prank(owner);
        beacon.upgradeToVersion(address(implB));
        vm.prank(owner);
        beacon.upgradeToVersion(address(implC));

        vm.prank(owner);
        beacon.rollbackTo(0);

        assertEq(beacon.currentVersionIndex(), 0);
        assertEq(beacon.implementation(), address(implA));
        // history is preserved — not truncated
        assertEq(beacon.getVersionCount(), 3);
    }

    function test_rollbackTo_revertsForNonOwner() public {
        vm.prank(makeAddr("attacker"));
        vm.expectRevert();
        beacon.rollbackTo(0);
    }

    function test_rollbackTo_revertsForInvalidIndex() public {
        vm.prank(owner);
        vm.expectRevert(abi.encodeWithSelector(VersionedBeacon.InvalidIndex.selector, 5, 1));
        beacon.rollbackTo(5);
    }

    function test_upgradeToVersion_emitsVersionAdded() public {
        vm.prank(owner);
        vm.expectEmit(true, false, false, true);
        emit VersionedBeacon.VersionAdded(1, address(implB));
        beacon.upgradeToVersion(address(implB));
    }

    function test_rollbackTo_emitsRolledBack() public {
        vm.prank(owner);
        beacon.upgradeToVersion(address(implB));

        vm.prank(owner);
        vm.expectEmit(true, false, false, true);
        emit VersionedBeacon.RolledBack(0, address(implA));
        beacon.rollbackTo(0);
    }
}
