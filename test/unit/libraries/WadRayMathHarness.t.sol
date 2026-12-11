// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {WadRayMath} from "../../../src/libraries/WadRayMath.sol";

contract WadRayMathHarness {
    function wad() external pure returns (uint256) {
        return WadRayMath.wad();
    }

    function ray() external pure returns (uint256) {
        return WadRayMath.ray();
    }

    function halfWad() external pure returns (uint256) {
        return WadRayMath.halfWad();
    }

    function halfRay() external pure returns (uint256) {
        return WadRayMath.halfRay();
    }

    function wadRayRatio() external pure returns (uint256) {
        return WadRayMath.wadRayRatio();
    }

    function wadMul(uint256 a, uint256 b) external pure returns (uint256) {
        return WadRayMath.wadMul(a, b);
    }

    function wadDiv(uint256 a, uint256 b) external pure returns (uint256) {
        return WadRayMath.wadDiv(a, b);
    }

    function rayMul(uint256 a, uint256 b) external pure returns (uint256) {
        return WadRayMath.rayMul(a, b);
    }

    function rayDiv(uint256 a, uint256 b) external pure returns (uint256) {
        return WadRayMath.rayDiv(a, b);
    }

    function rayPow(uint256 x, uint256 n) external pure returns (uint256 z) {
        return WadRayMath.rayPow(x, n);
    }

    function wadToRay(uint256 a) external pure returns (uint256) {
        return WadRayMath.wadToRay(a);
    }

    function rayToWad(uint256 a) external pure returns (uint256) {
        return WadRayMath.rayToWad(a);
    }
}
