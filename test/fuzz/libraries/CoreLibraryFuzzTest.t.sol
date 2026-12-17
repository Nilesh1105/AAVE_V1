// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CoreLibraryHarness, CoreLibrary} from "../../unit/libraries/CoreLibraryHarness.t.sol";
import {WadRayMath} from "../../../src/libraries/WadRayMath.sol";

contract CoreLibraryUnitTest is Test {
    using WadRayMath for uint256;

    CoreLibraryHarness public cl;
    uint256 lastUserActivity = 1;
    uint256 public SECONDS_PER_YEAR = 365 days;

    function setUp() public {
        cl = new CoreLibraryHarness();
    }

    ////////////////////////////////////////
    //calculateLinearInterestRateFactor   //
    ////////////////////////////////////////
    // rate = 0%, timeElapsed = random
    function test__calculateLinearInterestRateFactorReturnsOneRayIfRateIsZeroF(uint256 timeElapsed) public {
        uint256 rate = 0;
        timeElapsed = bound(timeElapsed, (1 * 60 * 60 * 24), type(uint32).max);

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(actualFactor, expectedFactor);
    }

    // rate = random, timeElapsed = 0
    function test__calculateLinearInterestRateFactorReturnsOneRayIfTimeIsNotElapsedF(uint256 rate) public view {
        rate = bound(rate, 1, 50);
        uint256 ratePS = rate * 5e25;

        uint256 actualFactor = cl.calculateLinearInterestRateFactor(ratePS, 1);

        uint256 expectedFactor = 1e27;

        assertEq(actualFactor, expectedFactor);
    }

    // rate = random, timeElapsed = random
    function test__calculateLinearInterestRateFactorForRandomYearsAtRandomPercentageF(uint256 _rate, uint256 _time)
        public
    {
        _rate = bound(_rate, 1, 50);
        _time = bound(_time, 1 * 60 * 60 * 24, type(uint32).max);
        uint256 rate = _rate * 1e25;
        uint256 timeElapsed = _time;

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 timeDelta = timeElapsed.rayDiv(SECONDS_PER_YEAR);
        uint256 expectedFactor = 1e27 + rate.rayMul(timeDelta);

        assertEq(actualFactor, expectedFactor);
    }

    // ////////////////////////////////////////
    // //calculateCompoundInterestRateFactor //
    // ////////////////////////////////////////
    // rate = 0%, timeElapsed = random
    function test__calculateCompoundInterestWithZeroInterestF(uint256 _timeElapsed) public {
        uint256 rate = 0;
        uint256 timeElapsed = bound(_timeElapsed, (1 * 60 * 60 * 24), type(uint32).max);

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(expectedFactor, actualFactor);
    }

    // rate = random, timeElapsed = 0
    function test__calculateCompoundInterestWithZeroTimeElapsedF(uint256 _rate) public view {
        _rate = bound(_rate, 1, 50);
        uint256 rate = _rate * 1e25;

        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(expectedFactor, actualFactor);
    }

    // rate = random, timeElapsed = random
    function test__calculateCompoundInterestWithRandomPercentAndRandomTimePassedF(uint256 _rate, uint256 _timeElapsed)
        public
    {
        _rate = bound(_rate, 1, 80);
        _timeElapsed = bound(_timeElapsed, (1 * 60 * 60 * 24), type(uint24).max); // Showing overflow error with `type(uint32).max`

        uint256 rate = _rate * 1e25;
        uint256 timeElapsed = _timeElapsed;

        vm.warp(timeElapsed + 1);

        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 ratePerSecond = rate / SECONDS_PER_YEAR;
        uint256 expectedFactor = (1e27 + ratePerSecond).rayPow(timeElapsed);

        assertEq(expectedFactor, actualFactor);
    }

    ////////////////////////////////////////
    //updateCumulativeIndexes             //
    ////////////////////////////////////////
    function test__updateCumulativeIndexesWorksFineAtInitialStageF(
        uint256 liquidityRate,
        uint256 variableBorrowRate,
        uint256 totalBorrowsStable,
        uint256 totalBorrowsVariable
    ) public {
        uint256 minLiquidityRate = 1e25;
        uint256 minVariableBorrowRate = minLiquidityRate + 1e25;
        uint256 minTotalBorrowsStable = 100e18;
        uint256 minTotalBorrowsVariable = 100e18;

        if (liquidityRate < minLiquidityRate) {
            liquidityRate = minLiquidityRate;
        }

        if (variableBorrowRate < minVariableBorrowRate) {
            variableBorrowRate = minVariableBorrowRate;
        }

        if (totalBorrowsStable < minTotalBorrowsStable) {
            totalBorrowsStable = minTotalBorrowsStable;
        }

        if (totalBorrowsVariable < minTotalBorrowsVariable) {
            totalBorrowsVariable = minTotalBorrowsVariable;
        }

        liquidityRate = bound(liquidityRate, minLiquidityRate, 5e25);
        variableBorrowRate = bound(variableBorrowRate, minVariableBorrowRate, 10e25);
        totalBorrowsStable = bound(totalBorrowsStable, minTotalBorrowsStable, type(uint72).max);
        totalBorrowsVariable = bound(totalBorrowsVariable, minTotalBorrowsVariable, type(uint72).max);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = WadRayMath.ray();
        reserveData.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        reserveData.totalBorrowsStable = totalBorrowsStable;
        reserveData.totalBorrowsVariable = totalBorrowsVariable;
        reserveData.currentLiquidityRate = liquidityRate;
        reserveData.currentVariableBorrowRate = variableBorrowRate;

        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 expectedLastLiquidityCumulativeIndex = cl.calculateLinearInterestRateFactor(
                liquidityRate, reserveData.lastUpdateTimestamp
            ).rayMul(reserveData.lastLiquidityCumulativeIndex);
        uint256 expectedLastVariableBorrowCumulativeIndex = cl.calculateCompoundInterestRateFactor(
                variableBorrowRate, reserveData.lastUpdateTimestamp
            ).rayMul(reserveData.lastVariableBorrowCumulativeIndex);

        cl.updateCumulativeIndexes();

        (uint256 actualLastLiquidityCumulativeIndex, uint256 actualLastVariableBorrowCumulativeIndex) =
            cl.getCurrentIndexes();

        assertEq(actualLastLiquidityCumulativeIndex, expectedLastLiquidityCumulativeIndex);
        assertEq(actualLastVariableBorrowCumulativeIndex, expectedLastVariableBorrowCumulativeIndex);
    }

    function test__updateCumulativeIndexesWorksSuccessfullyForExistingLiquidityIndexesF(
        uint256 previousLiquidityIndex,
        uint256 previousBorrowLiquidityIndex,
        uint256 liquidityRate,
        uint256 variableBorrowRate,
        uint256 totalBorrowsStable,
        uint256 totalBorrowsVariable
    ) public {
        uint256 minPreviousLiquidityIndex = 13e27;
        uint256 minPreviousBorrowLiquidityIndex = 15e27;
        uint256 minLiquidityRate = 5e25;
        uint256 minVariableBorrowRate = 9e25;

        if (previousLiquidityIndex < minPreviousLiquidityIndex) {
            previousLiquidityIndex = minPreviousLiquidityIndex;
        }

        if (previousBorrowLiquidityIndex < minPreviousBorrowLiquidityIndex) {
            previousBorrowLiquidityIndex = minPreviousBorrowLiquidityIndex;
        }

        if (liquidityRate < minLiquidityRate) {
            liquidityRate = minLiquidityRate;
        }

        if (variableBorrowRate < minVariableBorrowRate) {
            variableBorrowRate = minVariableBorrowRate;
        }

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = bound(previousLiquidityIndex, minPreviousLiquidityIndex, 15e27);
        reserveData.lastVariableBorrowCumulativeIndex =
            bound(previousBorrowLiquidityIndex, minPreviousLiquidityIndex, 18e27);
        reserveData.currentLiquidityRate = bound(liquidityRate, minLiquidityRate, 7e25);
        reserveData.currentVariableBorrowRate = bound(variableBorrowRate, minLiquidityRate + 1, 14e25);
        reserveData.totalBorrowsStable = bound(totalBorrowsStable, 1, 1000e18);
        reserveData.totalBorrowsVariable = bound(totalBorrowsVariable, 1, 560e18);

        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        (uint256 lastLiquidityCumulativeIndex, uint256 lastVariableBorrowCumulativeIndex) = cl.getCurrentIndexes();
        assertEq(lastLiquidityCumulativeIndex, reserveData.lastLiquidityCumulativeIndex);
        assertEq(lastVariableBorrowCumulativeIndex, reserveData.lastVariableBorrowCumulativeIndex);

        uint256 expectedcumutaledLiquidityIndex = cl.calculateLinearInterestRateFactor(
                reserveData.currentLiquidityRate, reserveData.lastUpdateTimestamp
            ).rayMul(lastLiquidityCumulativeIndex);
        uint256 expectedVariableBorrowCumulativeIndex = cl.calculateCompoundInterestRateFactor(
                reserveData.currentVariableBorrowRate, reserveData.lastUpdateTimestamp
            ).rayMul(lastVariableBorrowCumulativeIndex);

        cl.updateCumulativeIndexes();
        (uint256 lastLiquidityCumulativeIndexAfter, uint256 lastVariableBorrowCumulativeIndexAfter) =
            cl.getCurrentIndexes();

        assertEq(expectedcumutaledLiquidityIndex, lastLiquidityCumulativeIndexAfter);
        assertEq(expectedVariableBorrowCumulativeIndex, lastVariableBorrowCumulativeIndexAfter);
    }

    function test__updateCumulativeIndexesDoesNothingWhenTotalBorrowsIsZero(
        uint256 liquidityRate,
        uint256 variableBorrowRate
    ) public {
        uint256 minLiquidityRate = 1e25;
        uint256 minVariableBorrowRate = 5e25;

        if (liquidityRate < minLiquidityRate) {
            liquidityRate = minLiquidityRate;
        }

        if (variableBorrowRate < minVariableBorrowRate) {
            variableBorrowRate = minVariableBorrowRate;
        }

        liquidityRate = bound(liquidityRate, 1e25, 5e25);
        variableBorrowRate = bound(variableBorrowRate, liquidityRate + 1e25, 15e25);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = WadRayMath.ray();
        reserveData.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        reserveData.currentLiquidityRate = liquidityRate;
        reserveData.currentVariableBorrowRate = variableBorrowRate;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        cl.updateCumulativeIndexes();
        (uint256 lastLiquidityCumulativeIndex, uint256 lastVariableBorrowCumulativeIndex) = cl.getCurrentIndexes();

        assertEq(lastLiquidityCumulativeIndex, WadRayMath.ray());
        assertEq(lastVariableBorrowCumulativeIndex, WadRayMath.ray());
    }

    function test__updateCumulativeIndexesDoesNothingWhenNoTimeElapsed(uint256 liquidityRate, uint256 borrowRate)
        public
    {
        uint256 minLiquidityRate = 5e25;
        uint256 minBorrowRate = 9e25;

        if (liquidityRate < minLiquidityRate) {
            liquidityRate = minLiquidityRate;
        }

        if (borrowRate < minBorrowRate) {
            borrowRate = minBorrowRate;
        }

        liquidityRate = bound(liquidityRate, minLiquidityRate, 7e25);
        borrowRate = bound(borrowRate, minLiquidityRate + 1e25, 18e25);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = WadRayMath.ray();
        reserveData.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        reserveData.currentLiquidityRate = liquidityRate;
        reserveData.currentVariableBorrowRate = borrowRate;
        reserveData.totalBorrowsStable = 100e18;
        reserveData.totalBorrowsVariable = 80e18;

        cl.setReserveData(reserveData);

        vm.warp(1);
        cl.updateCumulativeIndexes();

        (uint256 lastLiquidityCumulativeIndex, uint256 lastVariableBorrowCumulativeIndex) = cl.getCurrentIndexes();

        assertEq(lastLiquidityCumulativeIndex, WadRayMath.ray());
        assertEq(lastVariableBorrowCumulativeIndex, WadRayMath.ray());
    }

    ////////////////////////////////////////
    //getNormalizedIncome                 //
    ////////////////////////////////////////
    function test__getNormalizedIncomeAfterWithInitialLiquidityIndexF(
        uint256 currentLiquidityRate,
        uint256 totalBorrowsStable
    ) public {
        if (currentLiquidityRate <= 5e25) {
            currentLiquidityRate = 5e25;
        }

        if (totalBorrowsStable <= 1e18) {
            totalBorrowsStable = 1e18;
        }

        currentLiquidityRate = bound(currentLiquidityRate, 5e25, 15e25);
        totalBorrowsStable = bound(totalBorrowsStable, 1e18, 5000e18);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = currentLiquidityRate;
        reserveData.totalBorrowsStable = totalBorrowsStable;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 expectedIndex = cl.calculateLinearInterestRateFactor(
                reserveData.currentLiquidityRate, reserveData.lastUpdateTimestamp
            ).rayMul(reserveData.lastLiquidityCumulativeIndex);
        uint256 actualIndex = cl.getNormalizedIncome();
        assertEq(actualIndex, expectedIndex);
    }

    function test__getNormalizedIncomeReturnsCorrectValueIfAlreadyLastLiquidityCumulativeIndexUpdatedF(
        uint256 lastLiquidityCumulativeIndex,
        uint256 currentLiquidityRate,
        uint256 totalBorrowsStable
    ) public {
        if (lastLiquidityCumulativeIndex <= 1.01e27) {
            lastLiquidityCumulativeIndex = 1.01e27;
        }
        if (currentLiquidityRate <= 3e25) {
            currentLiquidityRate = 3e25;
        }

        if (totalBorrowsStable <= 1e18) {
            totalBorrowsStable = 1e18;
        }

        lastLiquidityCumulativeIndex = bound(lastLiquidityCumulativeIndex, 1.01e27, 1.5e27);
        currentLiquidityRate = bound(currentLiquidityRate, 3e25, 20e25);
        totalBorrowsStable = bound(totalBorrowsStable, 1e18, 1000e18);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = lastLiquidityCumulativeIndex;
        reserveData.currentLiquidityRate = currentLiquidityRate;
        reserveData.totalBorrowsVariable = totalBorrowsStable;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 expectedValue = cl.calculateLinearInterestRateFactor(
                reserveData.currentLiquidityRate, reserveData.lastUpdateTimestamp
            ).rayMul(reserveData.lastLiquidityCumulativeIndex);
        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, expectedValue);
    }

    function test__getNormalizedIncomeDoesNotUpdateLiquidityIndexWhenTotalBorrowsIsZeroF(uint256 currentLiquidityRate)
        public
    {
        uint256 minLiquidityRate = 2e25;

        if (currentLiquidityRate < minLiquidityRate) {
            currentLiquidityRate = minLiquidityRate;
        }

        currentLiquidityRate = bound(currentLiquidityRate, minLiquidityRate, 20e25);

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = currentLiquidityRate;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, 1e27);
    }

    function test__getNormalizedIncomeDoesNothingIfNoTimeElapsedF(
        uint256 currentLiquidityRate,
        uint256 totalBorrowsStable
    ) public {
        uint256 minCurrentLiquidityRate = 2e25;
        uint256 minTotalBorrowsStable = 1e18;

        if (currentLiquidityRate < minCurrentLiquidityRate) {
            currentLiquidityRate = minCurrentLiquidityRate;
        }

        if (totalBorrowsStable < minTotalBorrowsStable) {
            totalBorrowsStable = minTotalBorrowsStable;
        }

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = currentLiquidityRate;
        reserveData.totalBorrowsStable = totalBorrowsStable;
        cl.setReserveData(reserveData);

        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, 1e27);
    }
}
