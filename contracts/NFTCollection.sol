// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-4.7.3/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts-4.7.3/access/Ownable.sol";

contract NFTCollection is ERC721, Ownable {
    uint256 private _nextTokenId;
    address public marketplace;
    
    constructor(address initialOwner) 
        ERC721("AMMNFT", "AMMNFT") 
        Ownable()
    {
        _transferOwnership(initialOwner);
    }
    
    function setMarketplace(address _marketplace) external onlyOwner {
        marketplace = _marketplace;
    }
    
    function premintToMarketplace(uint256 quantity) external onlyOwner {
        require(marketplace != address(0), "Marketplace not set");
        
        for (uint256 i = 0; i < quantity; i++) {
            uint256 tokenId = _nextTokenId;
            _safeMint(marketplace, tokenId);
            _nextTokenId++;
        }
    }
    
    function totalSupply() external view returns (uint256) {
        return _nextTokenId;
    }
}