import {ethers, network } from "hardhat";
import * as fs from "fs";

async function main() {
    const [deployer] = await ethers.getSigners();
    
    console.log("使用账户:", deployer.address);
	console.log("网络名称:", network.name);
    console.log("账户余额:", (await deployer.provider.getBalance(deployer.address)).toString());
  
    // 部署NFT合约
    const NFTCollection = await ethers.getContractFactory("NFTCollection");
    const nftCollection = await NFTCollection.deploy(deployer.address);
    await nftCollection.waitForDeployment();
    console.log("NFT合约部署地址:", await nftCollection.getAddress());
  
    // 部署市场合约
    const NFTMarketplaceAMM = await ethers.getContractFactory("NFTMarketplaceAMM");
    const nftMarketplace = await NFTMarketplaceAMM.deploy(await nftCollection.getAddress());
    await nftMarketplace.waitForDeployment();
	const nftMarketplaceAddress = await nftMarketplace.getAddress();
    console.log("市场合约部署地址:", nftMarketplaceAddress);
  
  //  设置市场合约地址
	console.log("Setting marketplace address...");
	const setMarketplaceTx = await nftCollection.setMarketplace(nftMarketplaceAddress);
	await setMarketplaceTx.wait(); // 等待交易确认
	console.log("Marketplace address set successfully");

	// 预铸造 NFT
	console.log("Start preminting NFTs...");
	const premintTx = await nftCollection.premintToMarketplace(20);
	await premintTx.wait(); // 等待交易确认
	console.log("20 NFTs preminted successfully");
  
    // 初始化流动性池
	console.log("Initializing pool...");
	const initPoolTx = await nftMarketplace.initializePool({ value: ethers.parseEther("0.02") });
	await initPoolTx.wait(); // 等待交易确认
	console.log("Pool initialized successfully");
  
    // 保存部署信息
    const deploymentInfo = {
      nftCollection: await nftCollection.getAddress(),
      nftMarketplace: await nftMarketplace.getAddress(),
      network: network.name
    };
  
    await fs.writeFileSync("deployment.json", JSON.stringify(deploymentInfo, null, 2));
    console.log("部署信息已保存到 deployment.json");
  }
  
main().catch((error) => {
    console.log(error);
    process.exitCode = 1;
});