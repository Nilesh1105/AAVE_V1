// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {aToken} from "../../src/tokenization/aToken.sol";

contract aTokenHarness is aToken {
    constructor(
        address _addressesProvider,
        address _underlyingAsset,
        uint256 _underlyingAssetDecimals,
        string memory _name,
        string memory _symbol
    ) aToken(_addressesProvider, _underlyingAsset, _underlyingAssetDecimals, _name, _symbol) {}

    function setUserIndex(address _user, uint256 _idx) public {
        s_userIndexes[_user] = _idx;
    }

    function exposedCalculateCumulatedBalance(address user, uint256 balance) public view returns (uint256) {
        return _calculateCumulatedBalance(user, balance);
    }

    function mint(address user, uint256 amount) public {
        _mint(user, amount);
    }

    function cumulateBalance(address _user) external returns (uint256, uint256, uint256, uint256) {
        return _cumulateBalance(_user);
    }
}
