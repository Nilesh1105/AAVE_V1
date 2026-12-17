// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {CoreLibrary} from "../../../src/libraries/CoreLibrary.sol";
import {WadRayMath} from "../../../src/libraries/WadRayMath.sol";

contract CoreLibraryHarness {
    CoreLibrary.ReserveData internal reserveData;

    function calculateLinearInterestRateFactor(uint256 _rate, uint256 _lastUpdateTimestamp)
        external
        view
        returns (uint256)
    {
        return CoreLibrary.calculateLinearInterestRateFactor(_rate, _lastUpdateTimestamp);
    }

    function calculateCompoundInterestRateFactor(uint256 _rate, uint256 _lastUpdateTimestamp)
        external
        view
        returns (uint256)
    {
        return CoreLibrary.calculateCompoundInterestRateFactor(_rate, _lastUpdateTimestamp);
    }

    function updateCumulativeIndexes() external {
        CoreLibrary.updateCumulativeIndexes(reserveData);
    }

    function updateReserveDataDefaultValues() public returns (CoreLibrary.ReserveData memory) {
        reserveData.lastLiquidityCumulativeIndex = WadRayMath.ray();
        reserveData.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        reserveData.lastUpdateTimestamp = 1;

        return reserveData;
    }

    function setReserveData(CoreLibrary.ReserveData memory _reserveData) public {
        reserveData = _reserveData;
    }

    function getCurrentIndexes() public view returns (uint256, uint256) {
        return (reserveData.lastLiquidityCumulativeIndex, reserveData.lastVariableBorrowCumulativeIndex);
    }

    function getNormalizedIncome() public view returns (uint256) {
        return CoreLibrary.getNormalizedIncome(reserveData);
    }
}
