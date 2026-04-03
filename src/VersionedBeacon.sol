// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IBeacon} from "@openzeppelin/contracts/proxy/beacon/IBeacon.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title VersionedBeacon
/// @notice Beacon that tracks full version history and supports rollback.
///         Implements IBeacon so standard BeaconProxy instances work unchanged.
contract VersionedBeacon is IBeacon, Ownable {
    address[] public versionHistory;
    uint256 public currentVersionIndex;

    event VersionAdded(uint256 indexed index, address implementation);
    event RolledBack(uint256 indexed index, address implementation);

    error InvalidImplementation();
    error InvalidIndex(uint256 index, uint256 length);

    constructor(address initialImpl, address initialOwner) Ownable(initialOwner) {
        if (initialImpl.code.length == 0) revert InvalidImplementation();
        versionHistory.push(initialImpl);
        currentVersionIndex = 0;
        emit VersionAdded(0, initialImpl);
    }

    /// @inheritdoc IBeacon
    function implementation() external view override returns (address) {
        return versionHistory[currentVersionIndex];
    }

    /// @notice Deploy a new implementation, add to history, and set it active.
    function upgradeToVersion(address newImpl) external onlyOwner {
        if (newImpl.code.length == 0) revert InvalidImplementation();
        versionHistory.push(newImpl);
        currentVersionIndex = versionHistory.length - 1;
        emit VersionAdded(currentVersionIndex, newImpl);
    }

    /// @notice Switch active implementation to any previously recorded version.
    /// @param index Position in versionHistory array.
    function rollbackTo(uint256 index) external onlyOwner {
        if (index >= versionHistory.length) revert InvalidIndex(index, versionHistory.length);
        currentVersionIndex = index;
        emit RolledBack(index, versionHistory[index]);
    }

    /// @notice Total number of implementations ever registered.
    function getVersionCount() external view returns (uint256) {
        return versionHistory.length;
    }
}
