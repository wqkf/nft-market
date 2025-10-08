const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("NFT Marketplace AMM", function () {
  let nftMarketplace;
  let nftCollection;
  let owner, user1, user2;

  beforeEach(async function () {
    [owner, user1, user2] = await ethers.getSigners();

    // 部署NFT合约
    const NFTCollection = await ethers.getContractFactory("NFTCollection");
    const NFTCollectionDeploy = await NFTCollection.deploy(owner.address);
    nftCollection = await NFTCollectionDeploy.waitForDeployment();
    const nftAddress = await nftCollection.getAddress();
    console.log("NFTCollection deployed to:", nftAddress);
    // 部署市场合约
    const NFTMarketplaceAMM = await ethers.getContractFactory("NFTMarketplaceAMM");
    const NFTMarketplaceAMMDeploy  = await NFTMarketplaceAMM.deploy(nftAddress);
    nftMarketplace = await NFTMarketplaceAMMDeploy.waitForDeployment();
    console.log("NFTMarketplaceAMM deployed to:", await nftMarketplace.getAddress());

    // 设置市场地址并预铸造
    await nftCollection.setMarketplace(await nftMarketplace.getAddress());
    await nftCollection.premintToMarketplace(20);
    
    // 初始化流动性池
    await nftMarketplace.initializePool({ value: ethers.parseEther("10") });
  });

  describe("初始状态", function () {
    it("应该正确初始化池子储备", async function () {
      const [ethReserve, nftReserve] = await nftMarketplace.getPoolReserves();
      expect(ethReserve).to.equal(ethers.parseEther("10"));
      expect(nftReserve).to.equal(20);
    });

    it("应该计算正确初始价格", async function () {
      const price = await nftMarketplace.getCurrentPrice();
      expect(price).to.equal(ethers.parseEther("0.5")); // 10 ETH / 20 NFTs
    });
  });

  describe("购买NFT", function () {
    it("应该允许以正确价格购买NFT", async function () {
      const initialPrice = await nftMarketplace.getCurrentPrice();
      
      await expect(nftMarketplace.connect(user1).buyNFT({ 
        value: initialPrice 
      })).to.changeTokenBalance(nftCollection, user1, 1);
      
      // 验证价格更新
      const newPrice = await nftMarketplace.getCurrentPrice();
      expect(newPrice).to.be.gt(initialPrice);
    });
  });

  describe("卖出NFT", function () {
    it("应该允许卖出NFT并获得正确金额", async function () {
      // 先购买一个NFT
      const price = await nftMarketplace.getCurrentPrice();
      await nftMarketplace.connect(user1).buyNFT({ value: price });
      
      // 然后卖出
      const tokenId = 0; // 假设我们卖出第一个NFT
      await nftCollection.connect(user1).approve(nftMarketplace.getAddress(), tokenId);
      
      await expect(() => 
        nftMarketplace.connect(user1).sellNFT(tokenId)
      ).to.changeEtherBalance(user1, await nftMarketplace.getSellPrice());
    });
  });

  describe("手续费计算", function () {
    it("应该正确计算2%的手续费", async function () {
      const sellPrice = await nftMarketplace.getSellPrice();
      const currentPrice = await nftMarketplace.getCurrentPrice();
      const expectedFee = (currentPrice * 2n) / 100n;
      expect(sellPrice).to.equal(currentPrice - expectedFee);
    });
  });

  describe("滑点保护", function () {
    it("应该防止高滑点交易", async function () {
      // 大额交易测试滑点保护
      const largeAmount = ethers.parseEther("5");
      await expect(
        nftMarketplace.connect(user1).buyNFT({ value: largeAmount })
      ).to.be.revertedWith("Price impact too high");
    });
  });
});