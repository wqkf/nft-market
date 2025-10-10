// hardhat.config.js
require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

module.exports = {
  solidity: "0.8.20",
  networks: {
    sepolia: {                                          
      url: "https://sepolia.infura.io/v3/f6922080b67c4b7795e212af5b69368a",
      accounts: ["0x16034b04fc95d97248dd0f7575d523285aa65d7ed61b3f800e6b45dcd43a396e"]
    },
    // mumbai: {
    //   url: process.env.MUMBAI_RPC_URL,
    //   accounts: []
    // }
  },
  etherscan: {
    apiKey: "11WDBX8B376GD9ANrthk78DF1F75N6F4A8J1" // Replace with your actual Etherscan API key
  }
};