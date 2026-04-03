
## Contracts

| Contract | Description |
|----------|-------------|
| `VersionedBeacon` | Core versioning logic. Implements `IBeacon` + `Ownable`. |
| `TokenV1` | Upgradeable ERC-20: initialize, transfer, approve. |
| `TokenV2` | Adds `mint(address, uint256) onlyOwner`. |
| `TokenV3` | Adds `burn(uint256)` + `maxSupply` cap via ERC-7201 namespaced storage. |

