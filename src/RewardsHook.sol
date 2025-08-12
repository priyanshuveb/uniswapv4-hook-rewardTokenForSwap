// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Hooks} from "v4-core/libraries/Hooks.sol";
import {BaseHook} from "v4-periphery/src/utils/BaseHook.sol";
import {ERC1155} from "solmate/src/tokens/ERC1155.sol";

import {Currency} from "v4-core/types/Currency.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId} from "v4-core/types/PoolId.sol";
import {SwapParams, ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";
import {BalanceDelta} from "v4-core/types/BalanceDelta.sol";
import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";

contract RewardsHook is BaseHook, ERC1155 {
 constructor(
        IPoolManager _manager
    ) BaseHook(_manager) {}
    /// @notice Returns a struct of permissions to signal which hook functions are to be implemented
    /// @dev Used at deployment to validate the address correctly represents the expected permissions
    /// @return Permissions struct
    function getHookPermissions() public pure override returns(Hooks.Permissions memory) {
        return Hooks.Permissions({
                    beforeInitialize: true,
                    beforeAddLiquidity: true,
                    beforeSwap: true,
                    beforeSwapReturnDelta: true,
                    afterSwap: true,
                    afterInitialize: false,
                    beforeRemoveLiquidity: false,
                    afterAddLiquidity: false,
                    afterRemoveLiquidity: false,
                    beforeDonate: false,
                    afterDonate: false,
                    afterSwapReturnDelta: false,
                    afterAddLiquidityReturnDelta: false,
                    afterRemoveLiquidityReturnDelta: false
                });
    }

    function uri(uint256) public view virtual override returns (string memory) {
        return "https://api.example.com/token/{id}";
    }

    // /// @notice The hook called after a swap
    // /// @param sender The initial msg.sender for the swap call
    // /// @param key The key for the pool
    // /// @param params The parameters for the swap
    // /// @param delta The amount owed to the caller (positive) or owed to the pool (negative)
    // /// @param hookData Arbitrary data handed into the PoolManager by the swapper to be be passed on to the hook
    // /// @return bytes4 The function selector for the hook
    // /// @return int128 The hook's delta in unspecified currency. Positive: the hook is owed/took currency, negative: the hook owes/sent currency
    // function afterSwap(
    //     address sender,
    //     PoolKey calldata key,
    //     SwapParams calldata params,
    //     BalanceDelta delta,
    //     bytes calldata hookData
    // ) external returns (bytes4, int128);

    // /// @notice Returns the key for identifying a pool
    // struct PoolKey {
    //     /// @notice The lower currency of the pool, sorted numerically
    //     Currency currency0;
    //     /// @notice The higher currency of the pool, sorted numerically
    //     Currency currency1;
    //     /// @notice The pool LP fee, capped at 1_000_000. If the highest bit is 1, the pool has a dynamic fee and must be exactly equal to 0x800000
    //     uint24 fee;
    //     /// @notice Ticks that involve positions must be a multiple of tick spacing
    //     int24 tickSpacing;
    //     /// @notice The hooks of the pool
    //     IHooks hooks;
    // }
    
    // /// @notice Parameter struct for `Swap` pool operations
    // struct SwapParams {
    // /// Whether to swap token0 for token1 or vice versa
    // bool zeroForOne;
    // /// The desired input amount if negative (exactIn), or the desired output amount if positive (exactOut)
    // int256 amountSpecified;
    // /// The sqrt price at which, if reached, the swap will stop executing
    // uint160 sqrtPriceLimitX96;
    // }

    function _afterSwap(
        address,
        PoolKey calldata key,
        SwapParams calldata swapParams,
        BalanceDelta delta,
        bytes calldata hookData
    ) internal override returns (bytes4, int128) {
       // A same hook can be utilized by multiple pools, but we only want for pools with ETH asset
       if(!key.currency0.isAddressZero()) return (this.afterSwap.selector, 0);
        // Now we only want to reward users when they swap out Token against the ETH
        // zeroForOne is true when the user is swapping out Token against ETH(give toknen0, get token1)

        if(!swapParams.zeroForOne) return (this.afterSwap.selector, 0);

        // Mint points equal to 20% of the amount of ETH they spent
        // Since its a zeroForOne swap:
        // if amountSpecified < 0:
        //      this is an "exact input for output" swap
        //      amount of ETH they spent is equal to |amountSpecified|
        // if amountSpecified > 0:
        //      this is an "exact output for input" swap
        //      amount of ETH they spent is equal to BalanceDelta.amount0()

        // Type BalanceDelta contains the amount0 and amount1 deltas, so we can use it to get the amount of ETH spent
        uint256 ethSpendAmount = uint256(int256(-delta.amount0()));
        uint256 pointsForSwap = ethSpendAmount / 5;

          // Mint the points
        _assignPoints(key.toId(), hookData, pointsForSwap);

        // Return the selector to signal successful invocation
        return (this.afterSwap.selector, 0);
    }

    // (almost) all hook functions - have a bytes calldata hookData parameter that comes with it. 
    // This param can be used to attach arbitrary data for usage by the hook. We'll use this parameter
    // to encode data about whom the user is (who should get points). We cannot use the address sender 
    //parameter in hook functions to do that since that contains the address of the router contract. 
    //Therefore, we will ask the user to pass in their own address via hookData by simply abi.encode'ing 
    //their own address.
    ///@notice helper _assignPoints function that we can just call when we figure out how many points to assign
    function _assignPoints (
        PoolId poolId,
        bytes calldata hookData,
        uint256 points
     ) internal {
        // If no hookData is passed in, no points will be assigned to anyone
        if(hookData.length == 0) return;
        // extract user address from hookData
        address user = abi.decode(hookData, (address));

        // If there is hookData but not in the format we're expecting and user address is zero
        // nobody gets any points
        if (user == address(0)) return;
 
        // Mint points to the user against the poolId as the token ID
        // PoolId is a type that wraps bytes32, so we need to convert it to uint256
        // to use it as a token ID in ERC1155 
        uint256 poolIdUint = uint256(PoolId.unwrap(poolId));
        _mint(user, poolIdUint, points, "");
    

    }
}