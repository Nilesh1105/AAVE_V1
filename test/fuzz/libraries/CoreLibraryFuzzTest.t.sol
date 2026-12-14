// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CoreLibraryHarness} from "../../unit/libraries/CoreLibraryHarness.t.sol";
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
}
