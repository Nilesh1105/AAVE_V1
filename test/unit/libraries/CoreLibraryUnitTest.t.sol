// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CoreLibraryHarness} from "./CoreLibraryHarness.t.sol";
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
}
