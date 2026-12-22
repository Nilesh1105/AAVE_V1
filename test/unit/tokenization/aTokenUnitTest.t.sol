// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test, console} from "forge-std/Test.sol";
import {ERC20Mock} from "@openzeppelin/contracts/mocks/token/ERC20Mock.sol";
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
    //Costructor Tests                    //
    ////////////////////////////////////////
    function test__constructorSetsProviderAddressesCorrectly() public view {
        assertEq(address(aTokenH.getAddressesProvider()), address(addressesProvider));
    }

    function test__constructorSetsUnderlyingAssetsCorrectly() public view {
        assertEq(address(aTokenH.getUnderlyingAssetAddress()), address(underlyingAsset));
    }

    function test__constructorSetsAccurateDecimals() public view {
        assertEq(aTokenH.decimals(), underlyingAssetDecimals);
    }

    function test__constructorSetsLendingPoolCoreCorrectly() public view {
        assertEq(aTokenH.getLendingPoolCoreAddress(), address(lendingPoolCore));
    }

    function test__constructorSetsLendingPoolCorrectly() public view {
        assertEq(aTokenH.getLendingPoolAddress(), address(lendingPool));
    }

    function test__constructorSetsNameAndSymbolCorrectly() public view {
        assertEq(aTokenH.name(), "aTokenOne");
        assertEq(aTokenH.symbol(), "aTO");
    }

    function test__constructorRevertsIfAddressesProviderIsZero() public {
        address newAddressesProvider;
        ERC20Mock newUnderlyingAsset = new ERC20Mock();
        uint256 newUnderlyingAssetDecimals = newUnderlyingAsset.decimals();

        vm.expectRevert(aToken.aToken__AddressIsZero.selector);
        new aTokenHarness(
            newAddressesProvider, address(newUnderlyingAsset), newUnderlyingAssetDecimals, "NewAToken", "NAT"
        );
    }

    function test__constructorRevertsIfUnderlyingAssetIsZero() public {
        vm.prank(owner);
        MockLendingPoolAddressProvider newAddressesProvider = new MockLendingPoolAddressProvider();

        vm.expectRevert(aToken.aToken__AddressIsZero.selector);
        new aTokenHarness(address(newAddressesProvider), address(0), 18, "NewAToken", "NAT");
    }

    function test__constructorRevertsIfUnderlyingAssetDecimalsIsZero() public {
        vm.prank(owner);
        MockLendingPoolAddressProvider newAddressesProvider = new MockLendingPoolAddressProvider();

        ERC20Mock newUnderlyingAsset = new ERC20Mock();

        vm.expectRevert(aToken.aToken__DecimalsAreZero.selector);
        new aTokenHarness(address(newAddressesProvider), address(newUnderlyingAsset), 0, "NewAToken", "NAT");
    }

    function test__constructorRevertsIfLendingPoolCoreAddressIsZero() public {
        vm.prank(owner);
        MockLendingPoolAddressProvider newAddressesProvider = new MockLendingPoolAddressProvider();
        ERC20Mock newUnderlyingAsset = new ERC20Mock();
        uint256 newUnderlyingAssetDecimals = newUnderlyingAsset.decimals();

        vm.expectRevert(aToken.aToken__AddressIsZero.selector);
        new aTokenHarness(
            address(newAddressesProvider), address(newUnderlyingAsset), newUnderlyingAssetDecimals, "NewAToken", "NAT"
        );
    }

    function test__constructorRevertsIfLendingPoolAddressIsZero() public {
        vm.startPrank(owner);
        MockLendingPoolAddressProvider newAddressesProvider = new MockLendingPoolAddressProvider();
        MockLendingPoolCore newLendingPoolCore = new MockLendingPoolCore();
        newAddressesProvider.setLendingPoolCore(address(newLendingPoolCore));
        ERC20Mock newUnderlyingAsset = new ERC20Mock();
        uint256 newUnderlyingAssetDecimals = newUnderlyingAsset.decimals();
        vm.stopPrank();

        vm.expectRevert(aToken.aToken__AddressIsZero.selector);
        new aTokenHarness(
            address(newAddressesProvider), address(newUnderlyingAsset), newUnderlyingAssetDecimals, "NewAToken", "NAT"
        );
    }

    ////////////////////////////////////////
    //_calculateCumulatedBalance          //
    ////////////////////////////////////////
    function test__calculateCumulatedBalanceWithFivePercenteInterestRate() public {
        uint256 userPrinciple = 100 ether;

        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 105e25);

        uint256 balance = aTokenH.exposedCalculateCumulatedBalance(user, userPrinciple);

        assertEq(balance, 105 ether);
    }

    function test__calculateCumulatedBalanceWithNoInterestRate() public {
        uint256 principleBalance = 100 ether;

        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 1e27);

        uint256 balance = aTokenH.exposedCalculateCumulatedBalance(user, principleBalance);

        assertEq(balance, principleBalance);
    }

    function test__calculateCumulatedBalanceOnlyAppliesGrowthSinceUserIndex() public {
        uint256 principleBalance = 100 ether;

        aTokenH.setUserIndex(user, 105e25);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 110e25);

        uint256 balance = aTokenH.exposedCalculateCumulatedBalance(user, principleBalance);

        assertEq(balance, 104_761904761904761905);
    }

    function test__calculateCumulatedBalanceWithZeroUserBalance() public {
        uint256 principleBalance = 0 ether;

        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 105e25);

        uint256 balance = aTokenH.exposedCalculateCumulatedBalance(user, principleBalance);

        assertEq(balance, 0);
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
    function test__balanceOfReturnsCorrectNumberForFivePercentageInterestrateAtInitialStage() public {
        uint256 principleBalance = 100 ether;
        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 1.05e27);

        uint256 balance = aTokenH.balanceOf(user);

        assertEq(balance, 105 ether);
    }

    function test__balanceOfReturnsCorrectValueForExistingLiquidityIndex() public {
        uint256 principleBalance = 100 ether;
        uint256 indexWhenUserEntered = 1.05e27;
        uint256 updatedIndex = 1.1e27;
        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, indexWhenUserEntered);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), updatedIndex);

        uint256 actualBalance = aTokenH.balanceOf(user);
        uint256 expectedBalance =
            (((principleBalance * updatedIndex) + (indexWhenUserEntered / 2)) / indexWhenUserEntered);

        (actualBalance, expectedBalance);
    }

    function test__balanceOfReturnsZeroIfUserBalanceIsZero() public {
        uint256 principleBalance = 0 ether;
        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, 1e27);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 1.05e27);

        uint256 balance = aTokenH.balanceOf(user);

        assertEq(balance, 0);
    }

    function test__balanceOfRevertsIfUserIndexIsZero() public {
        uint256 principleBalance = 100 ether;
        aTokenH.mint(user, principleBalance);
        aTokenH.setUserIndex(user, 0);
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), 1.05e27);

        vm.expectRevert();
        aTokenH.balanceOf(user);
    }

    ////////////////////////////////////////
    //totalSupply                         //
    ////////////////////////////////////////
    function test__totalSupplyReturnsCorrectCountForFivePercentInterestRate() public {
        uint256 firstUserBalance = 1000 ether;
        uint256 secondUserBalance = 500 ether;
        uint256 currentLiquidityIndex = 1.05e27;

        address userTwo = makeAddr("userTwo");

        aTokenH.mint(user, firstUserBalance);
        aTokenH.mint(userTwo, secondUserBalance);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();

        assertEq(currentSupply, 1575 ether);
    }

    function test__totalSupplyReturnsZeroIfPrincipleSupplyIsZero() public {
        uint256 currentLiquidityIndex = 1.05e27;

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();

        assertEq(currentSupply, 0);
    }

    function test__totalSupplyRemainsSameIfNormalizedIncomeDoesNotChanges() public {
        uint256 firstUserBalance = 1000 ether;
        uint256 secondUserBalance = 500 ether;
        uint256 currentLiquidityIndex = 1e27;

        address userTwo = makeAddr("userTwo");

        aTokenH.mint(user, firstUserBalance);
        aTokenH.mint(userTwo, secondUserBalance);

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), currentLiquidityIndex);

        uint256 currentSupply = aTokenH.totalSupply();

        assertEq(currentSupply, 1500 ether);
    }

    ////////////////////////////////////////
    //_cumulateBalance                    //
    ////////////////////////////////////////
    function test__cumulateBalanceReturnsAllValuesCorrectlyWhenUserEntersAtInitialStage() public {
        uint256 userInitialBalance = 100 ether;
        uint256 reserveNormalizedIncome = 1.05e27;
        uint256 userIndex = 1e27;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        (uint256 currentBalance, uint256 previousPrincipleBalance, uint256 interestAccrued, uint256 currentUserIndex) =
            aTokenH.cumulateBalance(user);

        assertEq(currentBalance, 105 ether);
        assertEq(previousPrincipleBalance, 100 ether);
        assertEq(interestAccrued, 5 ether);
        assertEq(currentUserIndex, 1.05e27);
    }

    function test__cumulateBalanceReturnsAllValuesCorrectlyWhenUserEntersAfterSomeTime() public {
        uint256 userInitialBalance = 200 ether;
        uint256 reserveNormalizedIncome = 1.1e27;
        uint256 userIndex = 1.05e27;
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
        assertEq(previousPrincipleBalance, 200 ether);
        assertApproxEqAbs(actualInterestAccrued, expectedInterestAccrued, 1);
        assertEq(currentUserIndex, 1.1e27);
    }

    function test__cumulateBalanceDoesNotUpdateValuesIfUserBalanceIsZero() public {
        uint256 userInitialBalance = 0 ether;
        uint256 reserveNormalizedIncome = 1.1e27;
        uint256 userIndex = 1.05e27;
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
        assertEq(currentUserIndex, 1.1e27);
    }

    function test__cumulateBalanceDoesNoUpdatesIfReserveNormalizedIncomeDoesNotChanged() public {
        uint256 userInitialBalance = 150 ether;
        uint256 reserveNormalizedIncome = 1.06e27;
        uint256 userIndex = 1.06e27;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);
        aTokenH.setUserIndex(user, userIndex);
        aTokenH.mint(user, userInitialBalance);

        (uint256 currentBalance, uint256 previousPrincipleBalance, uint256 interestAccrued, uint256 currentUserIndex) =
            aTokenH.cumulateBalance(user);

        assertEq(currentBalance, 150 ether);
        assertEq(previousPrincipleBalance, 150 ether);
        assertEq(interestAccrued, 0 ether);
        assertEq(currentUserIndex, 1.06e27);
    }

    function test__cumulateBalanceRevertsIfUserIndexIsZero() public {
        uint256 userInitialBalance = 100 ether;
        uint256 reserveNormalizedIncome = 1.05e27;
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
    // Scenario: `reserveNormalizedIncome` already grown at 105e25 & now user want to deposit his amount
    function test__mintOnDepositMintsTokensCorrectlyForNewUser() public {
        uint256 tokensToMint = 100 ether;
        uint256 reserveNormalizedIncome = 1.05e27;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectEmit(true, false, false, true, address(aTokenH));
        emit aToken.MintOnDeposit(user, tokensToMint, 0, reserveNormalizedIncome);

        vm.prank(address(lendingPool));
        aTokenH.mintOnDeposit(user, tokensToMint);

        assertEq(aTokenH.balanceOf(user), 100 ether);
        assertEq(aTokenH.getUserIndex(user), reserveNormalizedIncome);
    }

    // Scenario: `reserveNormalizedIncome` is at initial stage (1e27) & now user want to deposit his amount
    function test__mintOnDepositWorksCorrectlyAtInitialStage() public {
        uint256 tokensToDeposit = 200 ether;
        uint256 reserveNormalizedIncome = 1e27;

        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectEmit(true, false, false, true, address(aTokenH));
        emit aToken.MintOnDeposit(user, tokensToDeposit, 0, reserveNormalizedIncome);

        vm.prank(address(lendingPool));
        aTokenH.mintOnDeposit(user, tokensToDeposit);

        assertEq(aTokenH.balanceOf(user), 200 ether);
        assertEq(aTokenH.getUserIndex(user), reserveNormalizedIncome);
    }

    // Scenario: `reserveNormalizedIncome` is 1.10e27
    // User index : 1.05e27 with deposits of 300 tokens.
    function test__mintOnDepositCumulatesAccruedInterestBeforeMintingDeposit() public {
        uint256 oldDeposits = 300 ether;
        uint256 newDeposits = 200 ether;
        uint256 userIndexAtLastDeposit = 1.05e27;
        uint256 reserveNormalizedIncome = 1.1e27;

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

    function test__mintOnDepositRevertsIfItIsCalledByAnyOtherContractThanLendingPool() public {
        uint256 tokensToMint = 100 ether;
        uint256 reserveNormalizedIncome = 1.05e27;
        lendingPoolCore.setReserveNormalizedIncome(address(underlyingAsset), reserveNormalizedIncome);

        vm.expectRevert(aToken.aToken__NotLendingPoolAddress.selector);
        vm.prank(makeAddr("randomAddress"));
        aTokenH.mintOnDeposit(user, tokensToMint);
    }
}
