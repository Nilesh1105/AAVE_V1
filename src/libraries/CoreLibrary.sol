// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {WadRayMath} from "./WadRayMath.sol";

library CoreLibrary {
    using WadRayMath for uint256;

    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error CoreLibrary__ReserveAlreadyInitialized();

    ////////////////////////////////////////
    //Type Declarations                   //
    ////////////////////////////////////////
    // Stores a user's borrowing and collateral settings for a specific reserve.
    struct UserReserveData {
        // Principal amount currently borrowed by the user, in the reserve asset's decimals.
        uint256 principalBorrowBalance;
        // Variable-borrow index recorded when the user's debt was last updated, expressed in ray.
        uint256 lastVariableBorrowCumulativeIndex;
        // Cumulative origination fee owed by the user, in the reserve asset's decimals.
        uint256 originationFee;
        // Stable annual borrow rate for the user's debt, expressed in ray.
        uint256 stableBorrowRate;
        // Unix timestamp of the user's most recent reserve-data update.
        uint40 lastUpdateTimestamp;
        // Whether the user's deposit in this reserve is enabled as collateral.
        bool useAsCollateral;
    }

    // Stores the global accounting, configuration, and interest-rate state for a reserve.
    struct ReserveData {
        /// @dev See whitepaper section 1.1, “Basic concepts,” for a formal description of these properties.
        // Cumulative liquidity index used to account for supplier income, expressed in ray.
        uint256 lastLiquidityCumulativeIndex;
        // Current annual liquidity rate paid to suppliers, expressed in ray.
        uint256 currentLiquidityRate;
        // Total outstanding stable-rate debt, in the reserve asset's decimals.
        uint256 totalBorrowsStable;
        // Total outstanding variable-rate debt, in the reserve asset's decimals.
        uint256 totalBorrowsVariable;
        // Current annual variable borrow rate, expressed in ray.
        uint256 currentVariableBorrowRate;
        // Current annual stable borrow rate, expressed in ray.
        uint256 currentStableBorrowRate;
        // Weighted-average annual stable borrow rate across all stable-rate debt, expressed in ray.
        uint256 currentAverageStableBorrowRate;
        // Cumulative variable-borrow index used to account for variable-rate debt, expressed in ray.
        uint256 lastVariableBorrowCumulativeIndex;
        // Maximum loan-to-value when the reserve asset is collateral, expressed as a percentage from 0 to 100.
        uint256 baseLTVasCollateral;
        // Collateral value threshold below which a position becomes liquidatable, expressed as a percentage from 0 to 100.
        uint256 liquidationThreshold;
        // Bonus awarded to liquidators, expressed as a percentage.
        uint256 liquidationBonus;
        // Number of decimals used by the reserve asset.
        uint256 decimals;
        // Address of the aToken representing deposits of the reserve asset.
        address aTokenAddress;
        // Address of the interest-rate strategy contract for this reserve.
        address interestRateStrategyAddress;
        // Unix timestamp of the reserve's most recent update.
        uint40 lastUpdateTimestamp;
        // Whether users can borrow this reserve asset.
        bool borrowingEnabled;
        // Whether this reserve asset can be used as collateral.
        bool usageAsCollateralEnabled;
        // Whether stable-rate borrowing is enabled for this reserve.
        bool isStableBorrowRateEnabled;
        // Whether this reserve has been activated and configured.
        bool isActive;
        // Whether the reserve is frozen, allowing only repayments and redemptions.
        bool isFreezed;
    }

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    uint40 internal constant SECONDS_IN_YEAR = 365 days;

    ////////////////////////////////////////
    //External & Public Functions         //
    ////////////////////////////////////////
    function init(
        ReserveData storage _self,
        address _aTokenAddress,
        uint256 _decimals,
        address _interestRateStrategyAddress
    ) external {
        if (_self.aTokenAddress != address(0)) {
            revert CoreLibrary__ReserveAlreadyInitialized();
        }

        if (_self.lastLiquidityCumulativeIndex == 0) {
            _self.lastLiquidityCumulativeIndex = WadRayMath.ray();
        }

        if (_self.lastVariableBorrowCumulativeIndex == 0) {
            _self.lastVariableBorrowCumulativeIndex = WadRayMath.ray();
        }

        _self.aTokenAddress = _aTokenAddress;
        _self.decimals = _decimals;
        _self.interestRateStrategyAddress = _interestRateStrategyAddress;
        _self.isActive = true;
        _self.isFreezed = false;
    }
}
