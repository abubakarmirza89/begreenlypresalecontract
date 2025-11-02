// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract BGreenlyPresale is ReentrancyGuard, Ownable {
    IERC20 public immutable token;

    uint256 public constant RATE = 25000;                    // 1 POL = 25,000 BGREEN
    uint256 public constant HARD_CAP = 25_000_000 * 1e18;     // 25M tokens
    uint256 public constant MIN_BUY = 0.1 ether;             // 0.1 POL
    uint256 public constant MAX_BUY = 50_000 ether;          // 50,000 POL

    uint256 public totalSold;
    bool public active = false;

    mapping(address => uint256) public bought;

    event Bought(address indexed buyer, uint256 pol, uint256 tokens);
    event Started();
    event Stopped();

    // CORRECT CONSTRUCTOR — Ownable ko owner chahiye!
    constructor(address initialOwner) Ownable(initialOwner) {
        token = IERC20(0xDdAAdeef9990a45CB0FA6508d474BeC20e273Db3); // BGREEN Token
    }

    // BUY FUNCTION
    function buy() external payable nonReentrant {
        _executeBuy(msg.sender, msg.value);
    }

    // INTERNAL LOGIC
    function _executeBuy(address buyer, uint256 polAmount) internal {
        require(active, "Presale not active");
        require(polAmount >= MIN_BUY, "Min 0.1 POL");
        require(bought[buyer] + polAmount <= MAX_BUY, "Max 50k POL");

        uint256 tokens = polAmount * RATE;
        require(totalSold + tokens <= HARD_CAP, "Hard cap reached");

        totalSold += tokens;
        bought[buyer] += polAmount;

        require(token.transfer(buyer, tokens), "Transfer failed");
        emit Bought(buyer, polAmount, tokens);
    }

    // ADMIN
    function start() external onlyOwner { 
        active = true; 
        emit Started(); 
    }

    function stop() external onlyOwner { 
        active = false; 
        emit Stopped(); 
    }

    function withdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }

    function pullTokens(uint256 amount) external onlyOwner {
        token.transfer(owner(), amount);
    }

    // RECEIVE — NO CALL, DIRECT LOGIC
    receive() external payable {
        _executeBuy(msg.sender, msg.value);
    }
}