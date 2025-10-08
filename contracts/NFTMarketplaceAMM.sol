// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-4.7.3/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts-4.7.3/access/Ownable.sol";
import "@openzeppelin/contracts-4.7.3/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts-4.7.3/utils/math/Math.sol";
import "@openzeppelin/contracts-4.7.3/token/ERC721/IERC721Receiver.sol";
import "@openzeppelin/contracts-4.7.3/utils/structs/EnumerableSet.sol";

contract NFTMarketplaceAMM is ReentrancyGuard, Ownable, IERC721Receiver {
    using Math for uint256;
    
    IERC721 public nftToken;
    
    uint256 public ethReserve;
    uint256 public nftReserve;
    
     // 使用EnumerableSet来跟踪池中的NFT tokenId
    EnumerableSet.UintSet private nftPool;

    uint256 public constant FEE_PERCENT = 1; // 1% 手续费
    uint256 public constant SLIPPAGE_LIMIT = 10; // 10% 滑点限制
    
    event NFTBought(address indexed buyer, uint256 tokenId, uint256 price);
    event NFTSold(address indexed seller, uint256 tokenId, uint256 price);
    
    constructor(address _nftToken) Ownable() {
        nftToken = IERC721(_nftToken);
    }
    
    // 初始化流动性池
    function initializePool() external payable onlyOwner {
        require(ethReserve == 0, "Pool already initialized");
        require(msg.value > 0, "Must provide ETH liquidity");
        
        ethReserve = msg.value;
        nftReserve = nftToken.balanceOf(address(this));
        require(nftReserve > 0, "Must have NFTs in pool");
    }
    
    // 获取当前买入价格
    function getCurrentPrice() public view returns (uint256) {
        if (nftReserve == 0) return 0;
        return ethReserve / nftReserve;
    }
    
    // 获取当前卖出价格（考虑手续费）
    function getSellPrice() public view returns (uint256) {
        uint256 price = getCurrentPrice();
        uint256 fee = (price * FEE_PERCENT) / 100;
        return price - fee;
    }
    
    // 获取池子储备
    function getPoolReserves() public view returns (uint256 eth, uint256 nft) {
        return (ethReserve, nftReserve);
    }
    
    // 计算价格影响
    function calculatePriceImpact(uint256 amount, bool isBuy) public view returns (uint256) {
        uint256 currentPrice = getCurrentPrice();
        
        if (isBuy) {
            uint256 newEthReserve = ethReserve + amount;
            uint256 newNftReserve = nftReserve - 1;
            if (newNftReserve == 0) return type(uint256).max;
            
            uint256 newPrice = newEthReserve / newNftReserve;
            if (newPrice <= currentPrice) return 0;
            
            return ((newPrice - currentPrice) * 100) / currentPrice;
        } else {
            uint256 newEthReserve = ethReserve - amount;
            uint256 newNftReserve = nftReserve + 1;
            
            uint256 newPrice = newEthReserve / newNftReserve;
            if (newPrice >= currentPrice) return 0;
            
            return ((currentPrice - newPrice) * 100) / currentPrice;
        }
    }
    
    // 购买NFT
    function buyNFT() external payable nonReentrant returns (uint256) {
        require(nftReserve > 0, "No NFTs available in pool");
        require(msg.value > 0, "Must send ETH to buy");
        
        uint256 currentPrice = getCurrentPrice();
        require(msg.value >= currentPrice, "Insufficient ETH sent");
        
        // 计算手续费
        uint256 fee = (msg.value * FEE_PERCENT) / 100;
        uint256 netAmount = msg.value - fee;
        
         // 滑点保护
        uint256 priceImpact = calculatePriceImpact(netAmount, true);
        require(priceImpact <= SLIPPAGE_LIMIT, "Price impact too high");

        // 更新储备
        ethReserve += netAmount;
        nftReserve -= 1;
        
        // 转移NFT给买家
        uint256 tokenId = getFirstNFTInPool();
        EnumerableSet.remove(nftPool,tokenId);
        nftToken.transferFrom(address(this), msg.sender, tokenId);
        
        // 退还多余ETH
        if (msg.value > currentPrice) {
            payable(msg.sender).transfer(msg.value - currentPrice);
        }
        
        emit NFTBought(msg.sender, tokenId, currentPrice);
        return tokenId;
    }
    
    // 卖出NFT
    function sellNFT(uint256 tokenId) external nonReentrant {
        require(nftToken.ownerOf(tokenId) == msg.sender, "Not NFT owner");
        
        uint256 sellPrice = getSellPrice();
        require(ethReserve >= sellPrice, "Insufficient ETH in pool");
        
        // 滑点保护
        uint256 priceImpact = calculatePriceImpact(sellPrice, false);
        require(priceImpact <= SLIPPAGE_LIMIT, "Price impact too high");
        
        // 更新储备
        ethReserve -= sellPrice;
        nftReserve += 1;
        EnumerableSet.add(nftPool,tokenId);
        
        // 转移NFT和ETH
        nftToken.transferFrom(msg.sender, address(this), tokenId);
        payable(msg.sender).transfer(sellPrice);
        
        emit NFTSold(msg.sender, tokenId, sellPrice);
    }
    
    // 获取池中第一个NFT的tokenId
    function getFirstNFTInPool() internal view returns (uint256) {
        require(EnumerableSet.length(nftPool) > 0, "No NFT found in pool");
        return EnumerableSet.at(nftPool,0);
    }
    
    // 提取协议手续费（仅所有者）
    function withdrawFees() external onlyOwner {
        uint256 contractBalance = address(this).balance;
        uint256 excessBalance = contractBalance - ethReserve;
        require(excessBalance > 0, "No fees to withdraw");
        
        payable(owner()).transfer(excessBalance);
    }

    // 实现IERC721Receiver接口，接收NFT并添加到池中
    function onERC721Received(address ,address ,uint256 tokenId,
    bytes calldata ) external override returns (bytes4) {
        EnumerableSet.add(nftPool,tokenId);
        // 这个魔法值就是函数的选择器：`bytes4(keccak256("onERC721Received(address,address,uint256,bytes)"))`
        return this.onERC721Received.selector;
    }   

    // 接收ETH
    receive() external payable {}
}