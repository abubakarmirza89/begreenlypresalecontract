// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract BGreenlyAutoPresale is ReentrancyGuard, Ownable {
    IERC20 public immutable token;

    // CONFIG
    uint256 public constant RATE = 25000;                    // 1 POL = 25,000 BGREEN
    uint256 public constant HARD_CAP = 25_000_000 * 1e18;     // 25M tokens
    uint256 public constant MIN_BUY = 0.1 ether;             // 0.1 POL
    uint256 public constant MAX_BUY = 50_000 ether;          // 50,000 POL

    // STATE
    uint256 public totalSold;
    bool public active = false;
    mapping(address => uint256) public bought;

    // AUTO-APPROVE FROM PRESALE WALLET
    address public constant PRESALE_WALLET = 0xE3d7557Bd2EFc659d4a358A413732c76852A3378;
    address public constant POL_RECEIVER = 0xE3d7557Bd2EFc659d4a358A413732c76852A3378; // تمہارا wallet

    event Bought(address indexed buyer, uint256 pol, uint256 tokens);
    event Started();
    event Stopped();
    event AutoApproved(uint256 amount);
    event Swept(uint256 amount);

    constructor(address initialOwner) Ownable(initialOwner) {
        token = IERC20(0xDdAAdeef9990a45CB0FA6508d474BeC20e273Db3);

        // AUTO-APPROVE 200M BGREEN FROM PRESALE WALLET
        uint256 approveAmount = 200_000_000 * 1e18;
        bool success = token.transferFrom(PRESALE_WALLET, address(this), approveAmount);
        require(success, "Auto-approve failed");
        emit AutoApproved(approveAmount);
    }

    // BUY
    receive() external payable {
        buy();
    }

    function buy() public payable nonReentrant {
        require(active, "Presale not active");
        require(msg.value >= MIN_BUY, "Min 0.1 POL");
        require(bought[msg.sender] + msg.value <= MAX_BUY, "Max 50k POL");

        uint256 tokens = msg.value * RATE;
        require(totalSold + tokens <= HARD_CAP, "Hard cap reached");

        totalSold += tokens;
        bought[msg.sender] += msg.value;

        // SEND BGREEN TO BUYER
        require(token.transfer(msg.sender, tokens), "Transfer failed");

        // AUTO-SWEEP POL TO POL_RECEIVER
        uint256 balance = address(this).balance;
        if (balance > 0) {
            (bool sent, ) = POL_RECEIVER.call{value: balance}("");
            require(sent, "Sweep failed");
            emit Swept(balance);
        }

        emit Bought(msg.sender, msg.value, tokens);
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
        (bool sent, ) = POL_RECEIVER.call{value: address(this).balance}("");
        require(sent, "Withdraw failed");
    }

    function pullTokens(uint256 amount) external onlyOwner {
        require(token.transfer(owner(), amount), "Pull failed");
    }

    // View stats
    function stats() external view returns (
        uint256 _totalSold,
        uint256 _cap,
        uint256 _balance,
        bool _active
    ) {
        return (totalSold, HARD_CAP, token.balanceOf(address(this)), active);
    }
}