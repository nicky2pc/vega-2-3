// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {TokenV2} from "./TokenV2.sol";

/// @title TokenV3
/// @notice Adds burn() and optional maxSupply cap.
/// @dev Extra storage uses ERC-7201 namespaced slot to prevent collisions
///      with OZ's ERC20 storage or any future implementation variables.
///      Storage location: erc7201:vega.token.v3
contract TokenV3 is TokenV2 {
    // ─── ERC-7201 Namespaced Storage ────────────────────────────────────────
    // @custom:storage-location erc7201:vega.token.v3
    struct TokenV3Storage {
        uint256 maxSupply; // 0 = unlimited
    }

    /// @dev Returns the storage pointer for TokenV3's namespaced slot.
    ///      Slot = keccak256(abi.encode(uint256(keccak256("vega.token.v3")) - 1)) & ~bytes32(uint256(0xff))
    function _getTokenV3Storage() private pure returns (TokenV3Storage storage $) {
        assembly {
            $.slot := 0xf8617b8a2ece47fbecb4fe99717c03f4071124431a740fb1889bcd77030b6000
        }
    }

    // ─── Errors ─────────────────────────────────────────────────────────────
    error MaxSupplyExceeded(uint256 maxSupply, uint256 totalAfterMint);

    // ─── Functions ──────────────────────────────────────────────────────────

    /// @notice Set the maximum total supply. 0 means unlimited.
    function setMaxSupply(uint256 maxSupply_) external onlyOwner {
        _getTokenV3Storage().maxSupply = maxSupply_;
    }

    /// @notice Returns the configured max supply (0 = unlimited).
    function maxSupply() external view returns (uint256) {
        return _getTokenV3Storage().maxSupply;
    }

    /// @notice Burns `amount` tokens from caller's balance.
    function burn(uint256 amount) external {
        _burn(msg.sender, amount);
    }

    /// @notice Mints tokens, enforcing maxSupply if set.
    function mint(address to, uint256 amount) external override onlyOwner {
        TokenV3Storage storage $ = _getTokenV3Storage();
        if ($.maxSupply != 0 && totalSupply() + amount > $.maxSupply) {
            revert MaxSupplyExceeded($.maxSupply, totalSupply() + amount);
        }
        _mint(to, amount);
    }

    function version() external pure override returns (string memory) {
        return "V3";
    }
}
