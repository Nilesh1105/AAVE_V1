// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
import {WadRayMath} from "../../../src/libraries/WadRayMath.sol";
import {MockLendingPoolAddressProvider} from "../../Mocks/Configuration/MockLendingPoolAddressProvider.sol";
import {MockLendingPoolCore} from "../../Mocks/LendingPool/MockLendingPoolCore.sol";
import {MockLendingPool} from "../../Mocks/LendingPool/MockLendingPool.sol";
import {aTokenHarness} from "../../Harness/aTokenHarness.sol";
import {aToken} from "../../../src/tokenization/aToken.sol";

contract ATokenUnitTest is Test {
    aTokenHarness public aTokenH;

    MockLendingPoolAddressProvider public addressesProvider;
    MockLendingPoolCore public lendingPoolCore;
    MockLendingPool public lendingPool;
    ERC20Mock public underlyingAsset;
    uint256 public underlyingAssetDecimals;

    address public owner = makeAddr("owner");
    address public lpOne = makeAddr("lpOne");
    address public bOne = makeAddr("bOne");
    address public user = makeAddr("user");

    function setUp() public {
        vm.startPrank(owner);
        addressesProvider = new MockLendingPoolAddressProvider();
        lendingPoolCore = new MockLendingPoolCore();

        addressesProvider.setLendingPoolCore(address(lendingPoolCore));

        lendingPool = new MockLendingPool();
        underlyingAsset = new ERC20Mock();
        underlyingAssetDecimals = underlyingAsset.decimals();

        addressesProvider.setLendingPool(address(lendingPool));
        vm.stopPrank();

        aTokenH = new aTokenHarness(
            address(addressesProvider), address(underlyingAsset), underlyingAssetDecimals, "aTokenOne", "aTO"
        );
    }

    ////////////////////////////////////////
    //_calculateCumulatedBalance          //
    ////////////////////////////////////////
    function testFuzz__calculateCumulatedBalanceWithFivePercentInterestRate(uint256 _userBalance) public {
        _userBalance = bound(_userBalance, 1, type(uint128).max);

        uint256 userIndex = 1e27;
        uint256 reserveIndex = 105e25;

        aTokenH.setUserIndex(user, userIndex);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveIndex);

        uint256 actualBalance = aTokenH.exposedCalculateCumulatedBalance(user, _userBalance);

        uint256 expectedBalance = (_userBalance * 105) / 100;

        assertApproxEqAbs(actualBalance, expectedBalance, 1);
    }

    function testFuzz__calculateCumulatedBalanceWithNoInterestRate(uint256 _userBalance) public {
        _userBalance = bound(_userBalance, 0, type(uint128).max);

        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 1e27);

        uint256 actualBalance = aTokenH.exposedCalculateCumulatedBalance(user, _userBalance);

        assertEq(actualBalance, _userBalance);
    }

    function testFuzz__calculateCumulatedBalanceOnlyAppliesGrowthSinceUserIndex(uint256 _userBalance) public {
        _userBalance = bound(_userBalance, 1, type(uint128).max);

        uint256 userIndex = 105e25;
        uint256 reserveIndex = 110e25;

        aTokenH.setUserIndex(user, userIndex);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveIndex);

        uint256 actualBalance = aTokenH.exposedCalculateCumulatedBalance(user, _userBalance);

        uint256 expectedBalance = (_userBalance * 110) / 105;

        assertApproxEqAbs(actualBalance, expectedBalance, 1);
    }

    function testFuzz__calculateCumulatedBalanceWithZeroBalance(uint256 _userIndex, uint256 _reserveIndex) public {
        _userIndex = bound(_userIndex, 1, type(uint128).max);
        _reserveIndex = bound(_reserveIndex, 1, type(uint128).max);

        aTokenH.setUserIndex(user, _userIndex);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), _reserveIndex);

        uint256 actualBalance = aTokenH.exposedCalculateCumulatedBalance(user, 0);

        assertEq(actualBalance, 0);
    }

    function test__calculateCumulatedBalanceRevertsWhenNoUserIndex() public {
        uint256 principleBalance = 1000 ether;

        aTokenH.setUserIndex(user, 0);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 105e25);

        vm.expectRevert();
        aTokenH.exposedCalculateCumulatedBalance(user, principleBalance);
    }

    ////////////////////////////////////////
    //balanceOf                           //
    ////////////////////////////////////////
    function testFuzz__balanceOfReturnsCorrectNumberForFivePercentageInterestrateAtInitialStage(uint256 _principleBalance)
        public
    {
        uint256 principleBalance = bound(_principleBalance, 1 ether, type(uint112).max);
        uint256 userIndex = 1e27;
        uint256 reserveIndex = 1.05e27;

        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, userIndex);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveIndex);

        uint256 actualBalance = aTokenH.balanceOf(user);
        uint256 expectedBalance = ((principleBalance * reserveIndex) + (userIndex / 2)) / userIndex;

        assertEq(actualBalance, expectedBalance);
    }

    function testFuzz__balanceOfReturnsCorrectValueForExistingLiquidityIndex(
        uint256 _principleBalance,
        uint256 _userEntryIndex,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 principleBalance = bound(_principleBalance, 1 ether, type(uint112).max);

        if (_userEntryIndex < 1e27) {
            _userEntryIndex = 1e27;
        }

        uint256 indexWhenUserEntered = bound(_userEntryIndex, 1e27, 1.1e27);

        if (_reserveNormalizedIncome < indexWhenUserEntered) {
            _reserveNormalizedIncome = indexWhenUserEntered + 1e26;
        }

        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, indexWhenUserEntered + 1e26, 1.5e27);

        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, indexWhenUserEntered);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        uint256 actualBalance = aTokenH.balanceOf(user);
        uint256 expectedBalance =
            (((principleBalance * reserveNormalizedIncome) + (indexWhenUserEntered / 2)) / indexWhenUserEntered);

        (actualBalance, expectedBalance);
    }

    function testFuzz__balanceOfReturnsZeroIfUserBalanceIsZero(
        uint256 _userEntryIndex,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 principleBalance = 0 ether;

        if (_userEntryIndex < 1e27) {
            _userEntryIndex = 1e27;
        }

        uint256 indexWhenUserEntered = bound(_userEntryIndex, 1e27, 1.1e27);

        if (_reserveNormalizedIncome < indexWhenUserEntered) {
            _reserveNormalizedIncome = indexWhenUserEntered + 1e26;
        }

        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, indexWhenUserEntered + 1e26, 1.5e27);

        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, indexWhenUserEntered);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        uint256 balance = aTokenH.balanceOf(user);

        assertEq(balance, 0);
    }

    function testFuzz__balanceOfRevertsIfUserIndexIsZero(uint256 _principleBalance, uint256 _reserveNormalizedIncome)
        public
    {
        uint256 principleBalance = bound(_principleBalance, 1 ether, type(uint112).max);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, 1.05e27, 10e27);

        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, 0);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectRevert();
        aTokenH.balanceOf(user);
    }

    ////////////////////////////////////////
    //totalSupply                         //
    ////////////////////////////////////////
    function testFuzz__totalSupplyReturnsCorrectCountForFivePercentInterestRate(
        uint256 _firstUserBalance,
        uint256 _secondUserBalance,
        uint256 _currentLiquidityIndex
    ) public {
        uint256 firstUserBalance = bound(_firstUserBalance, 1 ether, type(uint80).max);
        uint256 secondUserBalance = bound(_secondUserBalance, 1 ether, type(uint80).max);

        uint256 initiaLiquidityIndex = 1e27;
        if (_currentLiquidityIndex < initiaLiquidityIndex) {
            _currentLiquidityIndex = initiaLiquidityIndex;
        }
        uint256 currentLiquidityIndex = bound(_currentLiquidityIndex, 1e27, 10e27);

        address userTwo = makeAddr("userTwo");

        aTokenH.mint(user, firstUserBalance);
        aTokenH.mint(userTwo, secondUserBalance);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();
        uint256 totalPrincipleBalance = (firstUserBalance + secondUserBalance);
        uint256 expectedSupply = WadRayMath.rayMul(totalPrincipleBalance, currentLiquidityIndex);

        console.log(currentSupply, expectedSupply);
        assertEq(currentSupply, expectedSupply);
    }

    function test__totalSupplyReturnsZeroIfPrincipleSupplyIsZero(uint256 _currentLiquidityIndex) public {
        if (_currentLiquidityIndex < 1e27) {
            _currentLiquidityIndex = 1e27;
        }

        uint256 currentLiquidityIndex = bound(_currentLiquidityIndex, 1e27, 1e28);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();

        assertEq(currentSupply, 0);
    }

    function testFuzz__totalSupplyRemainsSameIfNormalizedIncomeDoesNotChanges(
        uint256 _firstUserBalance,
        uint256 _secondUserBalance
    ) public {
        uint256 firstUserBalance = bound(_firstUserBalance, 1 ether, type(uint80).max);
        uint256 secondUserBalance = bound(_secondUserBalance, 1 ether, type(uint80).max);

        uint256 currentLiquidityIndex = 1e27;

        address userTwo = makeAddr("userTwo");

        aTokenH.mint(user, firstUserBalance);
        aTokenH.mint(userTwo, secondUserBalance);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();

        assertEq(currentSupply, firstUserBalance + secondUserBalance);
    }
}
