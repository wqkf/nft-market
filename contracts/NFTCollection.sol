// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts-4.7.3/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts-4.7.3/access/Ownable.sol";
import "@openzeppelin/contracts-4.7.3/token/ERC721/extensions/ERC721Enumerable.sol";

contract NFTCollection is ERC721, ERC721Enumerable, Ownable {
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
    
    function totalSupply() public view override returns (uint256) {
        return _nextTokenId;
    }

    function _beforeTokenTransfer(address from, address to, uint256 tokenId) 
            internal 
            virtual 
            override(ERC721, ERC721Enumerable)
        {
            // 调用父合约的实现，确保所有必要的逻辑都被执行
            super._beforeTokenTransfer(from, to, tokenId);
        }

    function supportsInterface(bytes4 interfaceId) public
        view
        override(ERC721, ERC721Enumerable)
        returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}