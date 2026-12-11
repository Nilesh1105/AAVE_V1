// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

/**
 * @title WadRayMath
 * @author Nilesh Shinde (Originally AAVE 😂)
 * @notice Provides fixed-point arithmetic operations using WAD and RAY precision.
 * @dev WAD represents 18 decimal places, while RAY represents 27 decimal places.
 */
library WadRayMath {
    ////////////////////////////////////////
    //Erros                               //
    ////////////////////////////////////////
    /// @notice Thrown when a division operation attempts to divide by zero.
    error WadRayMath__DivisionByZero();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    /// @dev Fixed-point multiplier with 18 decimal places.
    uint256 internal constant WAD = 1e18;
    /// @dev Fixed-point multiplier with 27 decimal places.
    uint256 internal constant RAY = 1e27;
    /// @dev Half of WAD, used for rounding during arithmetic operations.
    uint256 internal constant HALF_WAD = WAD / 2;
    /// @dev Half of RAY, used for rounding during arithmetic operations.
    uint256 internal constant HALF_RAY = RAY / 2;
    /// @dev Conversion ratio between WAD and RAY.
    uint256 internal constant WAD_RAY_RATIO = 1e9;

    //////////////////////////////////////////////
    //Private & Internal - View & Pure Functions//
    //////////////////////////////////////////////
    /// @notice Returns the WAD multiplier.
    /// @return The WAD value (1e18).
    function wad() internal pure returns (uint256) {
        return WAD;
    }

    /// @notice Returns the RAY multiplier.
    /// @return The RAY value (1e27).
    function ray() internal pure returns (uint256) {
        return RAY;
    }

    /// @notice Returns half of the WAD multiplier.
    /// @return The HALF_WAD value (5e17).
    function halfWad() internal pure returns (uint256) {
        return HALF_WAD;
    }

    /// @notice Returns half of the RAY multiplier.
    /// @return The HALF_RAY value (5e26).
    function halfRay() internal pure returns (uint256) {
        return HALF_RAY;
    }

    /// @notice Returns the conversion ratio between WAD and RAY.
    /// @return The WAD_RAY_RATIO value (1e9).
    function wadRayRatio() internal pure returns (uint256) {
        return WAD_RAY_RATIO;
    }

    /// @notice Multiplies two WAD-scaled numbers.
    /// @dev Uses HALF_WAD to round the result to the nearest integer.
    /// @param a First WAD-scaled operand.
    /// @param b Second WAD-scaled operand.
    /// @return The WAD-scaled multiplication result.
    function wadMul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0 || b == 0) {
            return 0;
        }

        return ((a * b) + HALF_WAD) / WAD;
    }

    /// @notice Divides one WAD-scaled number by another.
    /// @dev Uses half of the divisor for rounding.
    /// @param a WAD-scaled numerator.
    /// @param b WAD-scaled denominator.
    /// @return The WAD-scaled division result.
    function wadDiv(uint256 a, uint256 b) internal pure returns (uint256) {
        if (b == 0) {
            revert WadRayMath__DivisionByZero();
        }

        return ((a * WAD) + b / 2) / b;
    }

    /// @notice Multiplies two RAY-scaled numbers.
    /// @dev Uses HALF_RAY to round the result to the nearest integer.
    /// @param a First RAY-scaled operand.
    /// @param b Second RAY-scaled operand.
    /// @return The RAY-scaled multiplication result.
    function rayMul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0 || b == 0) {
            return 0;
        }

        return ((a * b) + HALF_RAY) / RAY;
    }

    /// @notice Divides one RAY-scaled number by another.
    /// @dev Uses half of the divisor for rounding.
    /// @param a RAY-scaled numerator.
    /// @param b RAY-scaled denominator.
    /// @return The RAY-scaled division result.
    function rayDiv(uint256 a, uint256 b) internal pure returns (uint256) {
        if (b == 0) {
            revert WadRayMath__DivisionByZero();
        }

        return ((a * RAY) + b / 2) / b;
    }

    /// @notice Raises a RAY-scaled number to an integer power.
    /// @dev Uses exponentiation by squaring to reduce the number of multiplications.
    /// @dev Performs multiplication using rayMul to preserve RAY precision.
    /// @param x RAY-scaled base.
    /// @param n Unsigned integer exponent.
    /// @return z RAY-scaled exponentiation result.
    function rayPow(uint256 x, uint256 n) internal pure returns (uint256 z) {
        z = n % 2 == 0 ? RAY : x;

        for (n /= 2; n != 0; n /= 2) {
            x = rayMul(x, x);

            if (n % 2 != 0) {
                z = rayMul(z, x);
            }
        }
    }

    /// @notice Converts a WAD-scaled number into RAY precision.
    /// @dev Multiplies the input by the WAD-to-RAY conversion ratio.
    /// @param a WAD-scaled input value.
    /// @return The equivalent RAY-scaled value.
    function wadToRay(uint256 a) internal pure returns (uint256) {
        return (a * WAD_RAY_RATIO);
    }

    /// @notice Converts a RAY-scaled number into WAD precision.
    /// @dev Uses the conversion ratio and rounding to convert to WAD precision.
    /// @param a RAY-scaled input value.
    /// @return The equivalent WAD-scaled value.
    function rayToWad(uint256 a) internal pure returns (uint256) {
        return ((a + WAD_RAY_RATIO / 2) / WAD_RAY_RATIO);
    }
}
