// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {CoreLibrary, CoreLibraryHarness} from "./CoreLibraryHarness.t.sol";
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
    // rate is zero
    function test__calculateLinearInterestRateFactorReturnsOneRayIfRateIsZero() public {
        uint256 rate = 0;
        uint256 timeElapsed = 365 days / 2; // 6 months or half year

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(actualFactor, expectedFactor);
    }

    // rate is 5%/Y but time is not elapsed
    function test__calculateLinearInterestRateFactorReturnsOneRayIfTimeIsNotElapsed() public view {
        uint256 rate = 5e25;

        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(actualFactor, expectedFactor);
    }

    // rate at 5% / y with one month passed
    function test__calculateLinearInterestRateFactorForOneMonthAtFivePercentage() public {
        uint256 rate = 5e25;
        uint256 timeElapsed = 365 days / 12; // 1 month passed

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27 + 4166666666666666666666667;

        assertEq(actualFactor, expectedFactor);
    }

    // rate at 12% / y with one year passed
    function test__calculateLinearInterestRateFactorForOneYearAtTwelvePercentage() public {
        uint256 rate = 12e25;
        uint256 timeElapsed = 365 days; // 1 month passed

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateLinearInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27 + 12e25;

        assertEq(actualFactor, expectedFactor);
    }

    ////////////////////////////////////////
    //calculateCompoundInterestRateFactor //
    ////////////////////////////////////////
    // rate = 0%
    function test__calculateCompoundInterestWithZeroInterest() public {
        uint256 rate = 0;
        uint256 timeElapsed = 365 days / 12;

        vm.warp(timeElapsed + 1);
        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(expectedFactor, actualFactor);
    }

    // rate = 5%, timeElapsed = nothing
    function test__calculateCompoundInterestWithZeroTimeElapsed() public view {
        uint256 rate = 5e27;

        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 expectedFactor = 1e27;

        assertEq(expectedFactor, actualFactor);
    }

    // rate = 5%, timeElapsed = 1 month
    function test__calculateCompoundInterestWithFivePercentAndOneMonthPassed() public {
        uint256 rate = 5e25;
        uint256 timeElapsed = 365 days / 12;

        vm.warp(timeElapsed + 1);

        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 ratePerSecond = rate / SECONDS_PER_YEAR;
        uint256 expectedFactor = (1e27 + ratePerSecond).rayPow(timeElapsed);

        assertEq(expectedFactor, actualFactor);
    }

    // rate = 12%, timeElapsed = 1 year
    function test__calculateCompoundInterestWithTwelvePercentAndOneYearPassed() public {
        uint256 rate = 12e25;
        uint256 timeElapsed = 365 days;

        vm.warp(timeElapsed + 1);

        uint256 actualFactor = cl.calculateCompoundInterestRateFactor(rate, 1);

        uint256 ratePerSecond = rate / SECONDS_PER_YEAR;
        uint256 expectedFactor = (1e27 + ratePerSecond).rayPow(timeElapsed);

        assertEq(expectedFactor, actualFactor);
    }

    ////////////////////////////////////////
    //updateCumulativeIndexes             //
    ////////////////////////////////////////
    function test__updateCumulativeIndexesWorksFineAtInitialStage() public {
        uint256 liquidityRate = 5e25;
        uint256 variableBorrowRate = 9e25;

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = WadRayMath.ray();
        reserveData.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        reserveData.totalBorrowsStable = 100e18;
        reserveData.totalBorrowsVariable = 120e18;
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

    function test__updateCumulativeIndexesWorksSuccessfullyForExistingLiquidityIndexes() public {
        uint256 previousLiquidityIndex = 13e27;
        uint256 previousBorrowLiquidityIndex = 11e27;
        uint256 liquidityRate = 5e25;
        uint256 variableBorrowRate = 9e25;

        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = previousLiquidityIndex;
        reserveData.lastVariableBorrowCumulativeIndex = previousBorrowLiquidityIndex;
        reserveData.currentLiquidityRate = liquidityRate;
        reserveData.currentVariableBorrowRate = variableBorrowRate;
        reserveData.totalBorrowsStable = 500e18;
        reserveData.totalBorrowsVariable = 560e18;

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

    function test__updateCumulativeIndexesDoesNothingWhenTotalBorrowsIsZero() public {
        uint256 liquidityRate = 5e25;
        uint256 variableBorrowRate = 9e25;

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

    function test__updateCumulativeIndexesDoesNothingWhenNoTimeElapsed() public {
        uint256 liquidityRate = 5e25;
        uint256 borrowRate = 9e25;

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
    // Rate: 5%, InitialLiquidityIndex = 1e27.
    function test__getNormalizedIncomeAfterWithInitialLiquidityIndex() public {
        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = 5e25;
        reserveData.totalBorrowsStable = 100e18;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 actualIndex = cl.getNormalizedIncome();
        assertEq(actualIndex, 1.05e27);
    }

    // Rate: 7%, LiquidityIndex = 1.05
    function test__getNormalizedIncomeReturnsCorrectValueIfAlreadyLastLiquidityCumulativeIndexUpdated() public {
        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.lastLiquidityCumulativeIndex = 1.05e27;
        reserveData.currentLiquidityRate = 7e25;
        reserveData.totalBorrowsVariable = 100e18;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 expectedValue = cl.calculateLinearInterestRateFactor(
                reserveData.currentLiquidityRate, reserveData.lastUpdateTimestamp
            ).rayMul(reserveData.lastLiquidityCumulativeIndex);
        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, expectedValue);
    }

    function test__getNormalizedIncomeDoesNotUpdateLiquidityIndexWhenTotalBorrowsIsZero() public {
        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = 5e25;
        cl.setReserveData(reserveData);

        vm.warp(365 days + 1);
        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, 1e27);
    }

    function test__getNormalizedIncomeDoesNothingIfNoTimeElapsed() public {
        CoreLibrary.ReserveData memory reserveData = cl.updateReserveDataDefaultValues();
        reserveData.currentLiquidityRate = 5e25;
        reserveData.totalBorrowsStable = 100e18;
        cl.setReserveData(reserveData);

        uint256 actualValue = cl.getNormalizedIncome();
        assertEq(actualValue, 1e27);
    }
}
