### 安装依赖
```bash
npm install

### 安装依赖
npx hardhat compile

###运行测试
npx hardhat test

###部署到sepolia
npx hardhat run scripts/deploy.ts --network sepolia

### 运行前端
npm run dev

设计决策
定价模型: 使用线性绑定曲线 price = ETH_reserve / NFT_reserve

手续费: 固定2%，保留在池中增加流动性

滑点保护: 最大5%，防止价格操纵

安全性: 使用ReentrancyGuard和Ownable模式

已知限制

池中NFT跟踪简化实现

价格计算为整数除法，可能精度损失

前端需要钱包连接支持

<img width="683" height="554" alt="5b45af761d17826e6206da49e8d42983" src="https://github.com/user-attachments/assets/f1e17ecc-e747-4b31-9382-c505f04161f8?raw=true" />



