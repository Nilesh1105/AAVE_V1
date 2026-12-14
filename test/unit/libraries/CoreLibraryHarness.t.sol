// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {CoreLibrary} from "../../../src/libraries/CoreLibrary.sol";

contract CoreLibraryHarness {
    function calculateLinearInterestRateFactor(uint256 _rate, uint256 _lastUpdateTimestamp)
        external
        view
        returns (uint256)
    {
        return CoreLibrary.calculateLinearInterestRateFactor(_rate, _lastUpdateTimestamp);
    }

    function calculateCompountInterestRateFactor(uint256 _rate, uint256 _lastUpdateTimestamp)
        external
        view
        returns (uint256)
    {
        return CoreLibrary.calculateCompoundInterestRateFactor(_rate, _lastUpdateTimestamp);
    }
}
