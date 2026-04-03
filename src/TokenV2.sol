// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TokenV1} from "./TokenV1.sol";

/// @title TokenV2
/// @notice Adds owner-only minting to TokenV1. No new storage — uses parent's OZ ERC-7201 slots.
contract TokenV2 is TokenV1 {
    function mint(address to, uint256 amount) external virtual onlyOwner {
        _mint(to, amount);
    }

    function version() external pure virtual override returns (string memory) {
        return "V2";
    }
}
