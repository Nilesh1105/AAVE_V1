// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {WadRayMath, WadRayMathHarness} from "./WadRayMathHarness.t.sol";

contract WadRayMathHarnessTest is Test {
    WadRayMathHarness public wr;
    uint256 public wadC = 1e18;
    uint256 public rayC = 1e27;
    uint256 public halfWadC = wadC / 2;
    uint256 public halfRayC = rayC / 2;
    uint256 public wadRayRatioC = 1e9;

    function setUp() public {
        wr = new WadRayMathHarness();
    }

    function test__constantAlwaysReturnsAsExpected() public view {
        assertEq(wr.wad(), wadC);
        assertEq(wr.ray(), rayC);
        assertEq(wr.halfWad(), halfWadC);
        assertEq(wr.halfRay(), halfRayC);
        assertEq(wr.wadRayRatio(), wadRayRatioC);
    }

    ////////////////////////////////////////
    //wadMul                              //
    ////////////////////////////////////////
    function test__wadMulExecutedSuccessfully() public view {
        uint256 a = 3e18;
        uint256 b = 6e18;

        assertEq(wr.wadMul(a, b), 18e18);
    }

    function test__wadMulRoundsCorrectly() public view {
        uint256 a = 1;
        uint256 b = 5e17;

        assertEq(wr.wadMul(a, b), 1);
    }

    function test__wadMulReturnsZeroIfFirstValueIsZero() public view {
        uint256 a = 0;
        uint256 b = 6e18;

        assertEq(wr.wadMul(a, b), 0);
    }

    function test__wadMulReturnsZeroIfSecondValueIsZero() public view {
        uint256 a = 3e18;
        uint256 b = 0;

        assertEq(wr.wadMul(a, b), 0);
    }

    ////////////////////////////////////////
    //wadDiv                              //
    ////////////////////////////////////////
    function test__wadDivExecutedAsExpected() public view {
        uint256 a = 10e18;
        uint256 b = 2e18;

        assertEq(wr.wadDiv(a, b), 5e18);
    }

    function test__wadDivRoundsCorrectly() public view {
        uint256 a = 1;
        uint256 b = 6;

        assertEq(wr.wadDiv(a, b), 166666666666666667);
    }

    function test__wadDivrevertsIfDivisionAmountIsZero() public {
        uint256 a = 10e18;

        vm.expectRevert(WadRayMath.WadRayMath__DivisionByZero.selector);
        wr.wadDiv(a, 0);
    }

    ////////////////////////////////////////
    //rayMul                              //
    ////////////////////////////////////////
    function test__rayMulExectesAsExpected() public view {
        uint256 a = 5e27;
        uint256 b = 6e27;

        assertEq(wr.rayMul(a, b), 30e27);
    }

    function test__rayMulRoundsCorrectly() public view {
        uint256 a = 1;
        uint256 b = 0.5e27;

        assertEq(wr.rayMul(a, b), 1);
    }

    function test__rayMulReturnsZeroIsFirstAmountIsZero() public view {
        uint256 a = 0;
        uint256 b = 6e27;

        assertEq(wr.rayMul(a, b), 0);
    }

    function test__rayMulReturnsZeroIsSecondAmountIsZero() public view {
        uint256 a = 9e27;
        uint256 b = 0;

        assertEq(wr.rayMul(a, b), 0);
    }

    ////////////////////////////////////////
    //rayDiv                              //
    ////////////////////////////////////////
    function test__rayDivExecutedSuccessfully() public view {
        uint256 a = 15e27;
        uint256 b = 3e27;

        assertEq(wr.rayDiv(a, b), 5e27);
    }

    function rayDivRoundUpCorrectly() public view {
        uint256 a = 1;
        uint256 b = 6;

        assertEq(wr.rayDiv(a, b), 166666666666666666666666667);
    }

    function test__rayDivRevertsIfDivionByZero() public {
        uint256 a = 15e27;
        uint256 b = 0;

        vm.expectRevert(WadRayMath.WadRayMath__DivisionByZero.selector);
        wr.rayDiv(a, b);
    }

    ////////////////////////////////////////
    //rayPow                              //
    ////////////////////////////////////////
    function test__rayPowExecutedAsExpected() public view {
        uint256 x = 2e27;
        uint256 n = 7;
        uint256 result = 128e27;

        assertEq(wr.rayPow(x, n), result);
    }

    function test__rayPowReturnsOneIfPowIsZero() public view {
        uint256 x = 27e27;
        uint256 n = 0;

        assertEq(wr.rayPow(x, n), 1e27);
    }

    function test__rayPowReturnsSameNumberIfPowIsOne() public view {
        uint256 x = 27e27;
        uint256 n = 1;

        assertEq(wr.rayPow(x, n), 27e27);
    }

    function test__rayPowReturnsZeroNumberIsZero() public view {
        uint256 x = 0;
        uint256 n = 5;

        assertEq(wr.rayPow(x, n), 0);
    }

    ////////////////////////////////////////
    //wadToRay                            //
    ////////////////////////////////////////
    function test__wadToRayConversSuccessfully() public view {
        uint256 a = 5e18;

        assertEq(wr.wadToRay(a), 5e27);
    }

    ////////////////////////////////////////
    //rayToWad                            //
    ////////////////////////////////////////
    function test__rayToWadConvertsSuccessfully() public view {
        uint256 a = 2e27;

        assertEq(wr.rayToWad(a), 2e18);
    }
}
