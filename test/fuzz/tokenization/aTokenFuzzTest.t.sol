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

    ////////////////////////////////////////
    //_cumulatedBalance                   //
    ////////////////////////////////////////
    function testFuzz__cumulateBalanceReturnsAllValuesCorrectlyWhenUserEntersAtInitialStage(
        uint256 _userInitialBalance,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 userInitialBalance = bound(_userInitialBalance, 1 ether, type(uint80).max);
        uint256 minReserveNormalizedIncome = 1.05e27;
        uint256 userIndex = 1e27;

        if (_reserveNormalizedIncome < 1.05e27) {
            _reserveNormalizedIncome = 1.05e27;
        }

        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, minReserveNormalizedIncome, 2e27);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        uint256 expectedUserCurrentBalance = (userInitialBalance * reserveNormalizedIncome) / userIndex;
        uint256 expectedInterestAccrued = expectedUserCurrentBalance - userInitialBalance;

        (
            uint256 actualUserCurrentBalance,
            uint256 actualUserPreviousPrincipleBalance,
            uint256 actualUserInterestAccrued,
            uint256 actualCurrentUserIndex
        ) = aTokenH.cumulateBalance(user);

        console.log("actualUserCurrentBalance", actualUserCurrentBalance);
        console.log("actualUserPreviousPrincipleBalance", actualUserPreviousPrincipleBalance);
        console.log("actualUserInterestAccrued", actualUserInterestAccrued);
        console.log("actualCurrentUserIndex", actualCurrentUserIndex);

        assertApproxEqAbs(actualUserCurrentBalance, expectedUserCurrentBalance, 1);
        assertApproxEqAbs(actualUserPreviousPrincipleBalance, userInitialBalance, 1);
        assertApproxEqAbs(actualUserInterestAccrued, expectedInterestAccrued, 1);
        assertEq(actualCurrentUserIndex, reserveNormalizedIncome);
    }

    function testFuzz__cumulateBalanceReturnsAllValuesCorrectlyWhenUserEntersAfterSomeTime(
        uint256 _userInitialBalance,
        uint256 _reserveNormalizedIncome,
        uint256 _userIndex
    ) public {
        uint256 userInitialBalance = bound(_userInitialBalance, 1 ether, type(uint80).max);
        uint256 maxReserveNormalizedIncome = 5e27;
        uint256 minUserIndex = 1.05e27;
        uint256 maxUserIndex = 1.5e27;

        uint256 userIndex = bound(_userIndex, minUserIndex, maxUserIndex);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, userIndex + 1e26, maxReserveNormalizedIncome);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        uint256 expectedCurrentBalance = (userInitialBalance * reserveNormalizedIncome) / userIndex;
        uint256 expectedInterestAccrued = expectedCurrentBalance - userInitialBalance;

        (
            uint256 actualCurrentBalance,
            uint256 previousPrincipleBalance,
            uint256 actualInterestAccrued,
            uint256 currentUserIndex
        ) = aTokenH.cumulateBalance(user);

        assertApproxEqAbs(actualCurrentBalance, expectedCurrentBalance, 1);
        assertEq(previousPrincipleBalance, userInitialBalance);
        assertApproxEqAbs(actualInterestAccrued, expectedInterestAccrued, 1);
        assertEq(currentUserIndex, reserveNormalizedIncome);
    }

    function testFuzz__cumulateBalanceDoesNotUpdateValuesIfUserBalanceIsZero(
        uint256 _userIndex,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 userInitialBalance = 0 ether;
        uint256 maxReserveNormalizedIncome = 5e27;
        uint256 minUserIndex = 1e27;
        uint256 maxUserIndex = 2e27;

        uint256 userIndex = bound(_userIndex, minUserIndex, maxUserIndex);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, userIndex, maxReserveNormalizedIncome);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        (
            uint256 actualCurrentBalance,
            uint256 previousPrincipleBalance,
            uint256 actualInterestAccrued,
            uint256 currentUserIndex
        ) = aTokenH.cumulateBalance(user);

        assertEq(actualCurrentBalance, 0);
        assertEq(previousPrincipleBalance, 0);
        assertEq(actualInterestAccrued, 0);
        assertEq(currentUserIndex, reserveNormalizedIncome);
    }

    function testFuzz__cumulateBalanceDoesNoUpdatesIfReserveNormalizedIncomeDoesNotChanged(
        uint256 _userInitialBalance,
        uint256 _userIndex
    ) public {
        uint256 userInitialBalance = bound(_userInitialBalance, 1e18, type(uint80).max);
        uint256 minUserIndex = 1e27;
        uint256 maxUserIndex = 5e27;

        uint256 userIndex = bound(_userIndex, minUserIndex, maxUserIndex);
        uint256 reserveNormalizedIncome = userIndex;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        (uint256 currentBalance, uint256 previousPrincipleBalance, uint256 interestAccrued, uint256 currentUserIndex) =
            aTokenH.cumulateBalance(user);

        assertEq(currentBalance, userInitialBalance);
        assertEq(previousPrincipleBalance, userInitialBalance);
        assertEq(interestAccrued, 0 ether);
        assertEq(currentUserIndex, userIndex);
    }

    function testFuzz__cumulateBalanceRevertsIfUserIndexIsZero(
        uint256 _userInitialBalance,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 userInitialBalance = bound(_userInitialBalance, 1e18, type(uint80).max);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, 1.1e27, 5e27);
        uint256 userIndex;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        vm.expectRevert();
        aTokenH.cumulateBalance(user);
    }

    ////////////////////////////////////////
    //mintOnDeposit                       //
    ////////////////////////////////////////
    // Scenario: `reserveNormalizedIncome` already grown at randomIndex & now user want to deposit his amount
    function testFuzz__mintOnDepositMintsTokensCorrectlyForNewUser(
        uint256 _tokensToMint,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 tokensToMint = bound(_tokensToMint, 1 ether, type(uint80).max);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, 1.05e27, 2e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectEmit(true, false, false, true, address(aTokenH));
        emit aToken.MintOnDeposit(user, tokensToMint, 0, reserveNormalizedIncome);

        vm.prank(address(lendingPool));
        aTokenH.mintOnDeposit(user, tokensToMint);

        assertEq(aTokenH.balanceOf(user), tokensToMint);
        assertEq(aTokenH.getUserIndex(user), reserveNormalizedIncome);
    }

    // Scenario: `reserveNormalizedIncome` is at initial stage (1e27) & now user want to deposit his amount
    function testFuzz__mintOnDepositWorksCorrectlyAtInitialStage(uint256 _tokensToDeposit) public {
        uint256 tokensToDeposit = bound(_tokensToDeposit, 1e18, type(uint80).max);
        uint256 reserveNormalizedIncome = 1e27;

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectEmit(true, false, false, true, address(aTokenH));
        emit aToken.MintOnDeposit(user, tokensToDeposit, 0, reserveNormalizedIncome);

        vm.prank(address(lendingPool));
        aTokenH.mintOnDeposit(user, tokensToDeposit);

        assertEq(aTokenH.balanceOf(user), tokensToDeposit);
        assertEq(aTokenH.getUserIndex(user), reserveNormalizedIncome);
    }

    // Scenario: `reserveNormalizedIncome` is "random"
    // User index : "random" with deposits of "random" tokens.
    function testFuzz__mintOnDepositCumulatesAccruedInterestBeforeMintingDeposit(
        uint256 _oldDeposits,
        uint256 _newDeposits,
        uint256 _userIndexAtLastDeposit,
        uint256 _reserveNormalizedIncome
    ) public {
        uint256 oldDeposits = bound(_oldDeposits, 1e18, type(uint80).max);
        uint256 newDeposits = bound(_newDeposits, 1e18, type(uint80).max);
        uint256 userIndexAtLastDeposit = bound(_userIndexAtLastDeposit, 1.01e27, 1.5e27);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, userIndexAtLastDeposit, 5e27);

        aTokenH.setUserIndex(user, userIndexAtLastDeposit);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.mint(user, oldDeposits);

        uint256 expectedCurrentBalance =
            ((oldDeposits * reserveNormalizedIncome) + (userIndexAtLastDeposit / 2)) / userIndexAtLastDeposit;
        uint256 expectedInterestAccrued = expectedCurrentBalance - oldDeposits;

        vm.expectEmit(true, false, false, true, address(aTokenH));
        emit aToken.MintOnDeposit(user, newDeposits, expectedInterestAccrued, reserveNormalizedIncome);

        vm.prank(address(lendingPool));
        aTokenH.mintOnDeposit(user, newDeposits);

        assertEq(aTokenH.balanceOf(user), oldDeposits + expectedInterestAccrued + newDeposits);
        assertEq(aTokenH.getUserIndex(user), reserveNormalizedIncome);
    }

    function testFuzz__mintOnDepositRevertsIfItIsCalledByAnyOtherContractThanLendingPool(
        uint256 _tokensToMint,
        uint256 _reserveNormalizedIncome,
        uint256 _randomNumber
    ) public {
        uint256 tokensToMint = bound(_tokensToMint, 1e18, type(uint80).max);
        uint256 reserveNormalizedIncome = bound(_reserveNormalizedIncome, 1.1e27, 1.5e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        address randomAddress = address(uint160(uint256(keccak256(abi.encodePacked(_randomNumber)))));

        vm.expectRevert(aToken.aToken__NotLendingPoolAddress.selector);
        vm.prank(randomAddress);
        aTokenH.mintOnDeposit(user, tokensToMint);
    }
}
