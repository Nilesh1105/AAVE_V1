// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {console} from "forge-std/Test.sol";
import {LendingPoolAddressProvider} from "../configuration/LendingPoolAddressProvider.sol";
import {LendingPoolCore} from "../lendingPool/LendingPoolCore.sol";
import {LendingPool} from "../lendingPool/LendingPool.sol";
import {CoreLibrary} from "../libraries/CoreLibrary.sol";
import {WadRayMath} from "../libraries/WadRayMath.sol";

contract aToken is ERC20 {
    using CoreLibrary for uint256;
    using WadRayMath for uint256;

    ////////////////////////////////////////
    //Errors                              //
    ////////////////////////////////////////
    error aToken__AddressIsZero();
    error aToken__DecimalsAreZero();
    error aToken__NotLendingPoolAddress();

    ////////////////////////////////////////
    //State Variables                     //
    ////////////////////////////////////////
    LendingPoolAddressProvider private immutable i_addressesProvider;
    LendingPoolCore private immutable i_lendingPoolCore;
    LendingPool private immutable i_lendingPool;

    mapping(address user => uint256 lastNormalizedIncome) internal s_userIndexes;

    address private immutable i_underlyingAsset;
    uint256 private immutable i_underlyingAssetDecimals;

    ////////////////////////////////////////
    //Events                              //
    ////////////////////////////////////////
    event MintOnDeposit(address indexed account, uint256 amount, uint256 interestAccrued, uint256 newIndex);

    ////////////////////////////////////////
    //Modifiers                           //
    ////////////////////////////////////////
    modifier onlyLendingPool() {
        if (msg.sender != address(i_lendingPool)) {
            revert aToken__NotLendingPoolAddress();
        }
        _;
    }

    ////////////////////////////////////////
    //Functions                           //
    ////////////////////////////////////////
    constructor(
        address _addressesProvider,
        address _underlyingAsset,
        uint256 _underlyingAssetDecimals,
        string memory _name,
        string memory _symbol
    ) ERC20(_name, _symbol) {
        if (_addressesProvider == address(0) || _underlyingAsset == address(0)) {
            revert aToken__AddressIsZero();
        }

        if (_underlyingAssetDecimals == 0) {
            revert aToken__DecimalsAreZero();
        }

        i_addressesProvider = LendingPoolAddressProvider(_addressesProvider);
        i_underlyingAsset = _underlyingAsset;
        i_underlyingAssetDecimals = _underlyingAssetDecimals;

        address lendingPoolCore = i_addressesProvider.getLendingPoolCore();
        address lendingPool = i_addressesProvider.getLendingPool();

        if (lendingPoolCore == address(0) || lendingPool == address(0)) {
            revert aToken__AddressIsZero();
        }

        i_lendingPoolCore = LendingPoolCore(lendingPoolCore);
        i_lendingPool = LendingPool(lendingPool);
    }

    ////////////////////////////////////////
    //Private & Internal Functions        //
    ////////////////////////////////////////
    function _cumulateBalance(address _user) internal returns (uint256, uint256, uint256, uint256) {
        uint256 previousPrincipleBalance = super.balanceOf(_user);

        uint256 interestAccrued = balanceOf(_user) - previousPrincipleBalance;
        uint256 index = s_userIndexes[_user] = i_lendingPoolCore.getReserveNormalizedIncome(i_underlyingAsset);

        // if (s_userIndexes[_user] == 0) {
        //     s_userIndexes[_user] = index;

        //     return (previousPrincipleBalance, previousPrincipleBalance, 0, index);
        // }

        _mint(_user, interestAccrued);

        return (previousPrincipleBalance + interestAccrued, previousPrincipleBalance, interestAccrued, index);
    }

    ////////////////////////////////////////
    //External & Public Functions         //
    ////////////////////////////////////////
    function mintOnDeposit(address _account, uint256 _amount) external onlyLendingPool {
        // Cumulate balance of the user before new minting
        (,, uint256 interestAccrued, uint256 index) = _cumulateBalance(_account);

        _mint(_account, _amount);

        emit MintOnDeposit(_account, _amount, interestAccrued, index);
    }

    //////////////////////////////////////////////
    //Private & Internal - View & Pure Functions//
    //////////////////////////////////////////////
    function _calculateCumulatedBalance(address _user, uint256 _balance) internal view returns (uint256) {
        uint256 userBalanceInRay = _balance.wadToRay();
        uint256 reserveCurrentIndex = i_lendingPoolCore.getReserveNormalizedIncome(i_underlyingAsset);
        uint256 userIndex = s_userIndexes[_user];
        uint256 ansWithRayPrecision = userBalanceInRay.rayMul(reserveCurrentIndex).rayDiv(userIndex);
        return ansWithRayPrecision.rayToWad();
    }

    /////////////////////////////////////////////
    //External & Public - View & Pure Functions//
    /////////////////////////////////////////////
    function balanceOf(address _user) public view override returns (uint256) {
        uint256 userPrincipleBalance = super.balanceOf(_user);
        console.log(userPrincipleBalance);

        if (userPrincipleBalance == 0) {
            return 0;
        }

        return _calculateCumulatedBalance(_user, userPrincipleBalance);
    }

    function totalSupply() public view override returns (uint256) {
        uint256 currentPrincipleSupply = super.totalSupply();

        if (currentPrincipleSupply == 0) {
            return 0;
        }

        uint256 currentPrincipleSupplyInRay = currentPrincipleSupply.wadToRay();
        uint256 reserveNormalizedIncome = i_lendingPoolCore.getReserveNormalizedIncome(i_underlyingAsset);
        uint256 currentTotalSupplyInRay = currentPrincipleSupplyInRay.rayMul(reserveNormalizedIncome);
        return currentTotalSupplyInRay.rayToWad();
    }

    function getAddressesProvider() external view returns (address) {
        return address(i_addressesProvider);
    }

    function getUnderlyingAssetAddress() external view returns (address) {
        return address(i_underlyingAsset);
    }

    function getLendingPoolCoreAddress() external view returns (address) {
        return address(i_lendingPoolCore);
    }

    function getLendingPoolAddress() external view returns (address) {
        return address(i_lendingPool);
    }

    function getDecimals() external view returns (uint256) {
        return i_underlyingAssetDecimals;
    }

    function getUserIndex(address _user) external view returns (uint256) {
        return s_userIndexes[_user];
    }
}
