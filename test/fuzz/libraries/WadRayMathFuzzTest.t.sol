// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {WadRayMath, WadRayMathHarness} from "../../unit/libraries/WadRayMathHarness.t.sol";

contract WadRayMathHarnessTest is Test {
    WadRayMathHarness public wr;

    function setUp() public {
        wr = new WadRayMathHarness();
    }

    function testFuzz__wadMul(uint112 a, uint112 b) public view {
        uint256 expected = ((uint256(a) * uint256(b)) + 5e17) / 1e18;

        assertEq(wr.wadMul(a, b), expected);
    }

    function testFuzz__wadDiv(uint128 a, uint128 b) public view {
        b = uint128(bound(b, 1, type(uint128).max));

        uint256 expected = ((uint256(a) * 1e18) + uint256(b) / 2) / uint256(b);

        assertEq(wr.wadDiv(a, b), expected);
    }

    function testFuzz__rayMul(uint112 a, uint112 b) public view {
        uint256 expected = ((uint256(a) * uint256(b)) + 5e26) / 1e27;

        assertEq(wr.rayMul(a, b), expected);
    }

    function testFuzz__rayDiv(uint128 a, uint128 b) public view {
        b = uint128(bound(b, 1, type(uint128).max));

        uint256 expected = ((uint256(a) * 1e27) + uint256(b) / 2) / uint256(b);

        assertEq(wr.rayDiv(a, b), expected);
    }

    function testFuzz__rayPow(uint256 x, uint256 n) public view {
        x = bound(x, 0, 2e27);
        n = bound(n, 0, 8);

        uint256 expected = 1e27;

        for (uint256 i = 0; i < n; i++) {
            expected = wr.rayMul(expected, x);
        }

        assertApproxEqAbs(wr.rayPow(x, n), expected, 100);
    }

    function testFuzz__wadToRay(uint216 a) public view {
        assertEq(wr.wadToRay(a), uint256(a) * 1e9);
    }

    function testFuzz__rayToWad(uint216 a) public view {
        uint256 expected = (uint256(a) + 5e8) / 1e9;

        assertEq(wr.rayToWad(a), expected);
    }
}
