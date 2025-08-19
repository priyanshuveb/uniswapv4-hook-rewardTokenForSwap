# Distribute Reward Token1 on swap out Token from ETH/TOKEN pools

The idea is to give user rewards in terms of an erc1155 Token1 when she swaps out the erc20 Token against the ETH pools. A generic hook.
The rewards shouldn't get distributed when the user tries to swap out the ETH.
The rewards are protportional to the `amount of ETH user swaps in`

## Prerequisites
- Make sure you are using solidity version >=0.8.24, since uniswap v4 uses transient storage
- also your evm version should be >= cancun

## Which hook?
The hooks that make most sense are the swap hooks, which are following:

- beforeSwap
- afterSwap

```
beforeSwap(
	address sender, 
	PoolKey calldata key, 
	IPoolManager.SwapParams calldata params, 
	bytes calldata hookData
)
 
afterSwap(
	address sender,
	PoolKey calldata key, 
	IPoolManager.SwapParams calldata params, 
	BalanceDelta delta, 
	bytes calldata hookData
)
```

The afterSwap hook has an additional paramter in its signature `BalanceDelta delta`. <br>
There are two ways a swap can happen:
- exact input for output
- exact output for input

The amount of ETH is extractable when via `swapParams` beforehand in `exactInputForOutput` used but not in `exactOutputForInput` <br><br>
To get the ETH amount reliably for both the cases, we cannot rely on beforeSwap. The `BalanceDelta delta` in afterSwap although contains the information how how much ETH has been spent for how much token.<brbr>

We would be using `afterSwap` hook.

## Start Developing
- Initialize the constructor by passing in the instance of PoolManager
- Define a get function which will tell which hooks this pool will be using. Can be done by overriding the `getHookPermissions()` function
- Write `afterSwap` hook. Hooks return their own selector in the functions, this is a pattern used by the protocol to signal “successful” invocation
- write `assignPoints` function to check the type of transaction and assign rewards



## Reference
[How the liquidity is added using modifyLiquidity in test file, calculations of parameters](https://hackmd.io/@vFMCdNzHQNqyPq_Rej0IIw/H12JlwSYA)

[The Uniswap v4-template repo provides a basic foundry environment with required imports already pre-loaded.](https://github.com/uniswapfoundation/v4-template)


