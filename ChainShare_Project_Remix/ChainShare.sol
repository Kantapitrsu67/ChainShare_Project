// SPDX-License-Identifier: MIT
// ระบุ License ของโค้ด (MIT คืออนุญาตให้ใช้งานได้ฟรีและเปิดเผย)

pragma solidity ^0.8.27;

contract TripSharedWallet {

    // ส่วนที่ 1: ตัวแปรสำหรับเก็บข้อมูล (State Variables)

    mapping(address => uint256) public balances; 
    mapping(address => bool) public isMember; 

    address[] public memberList; 
    uint256 public totalMembers; 
    uint256 public totalBalance; 

    struct Proposal {
        uint256 id;
        address payable recipient;
        string description;
        uint256 amount;
        uint256 timestamp;
        uint256 approvalCount;
        bool executed;
        bool canceled;
        mapping(address => bool) hasVoted;
    }

    uint256 public proposalCount; 
    mapping(uint256 => Proposal) public proposals;

    // ส่วนที่ 2: ฟังก์ชันการทำงาน (Functions)

    function deposit() public payable {
        require(msg.value > 0, "Amount must be greater than 0");

        if (!isMember[msg.sender]) {
            isMember[msg.sender] = true;
            memberList.push(msg.sender);
            totalMembers++;
        }
        balances[msg.sender] += msg.value;
        totalBalance += msg.value;
    }

    function createProposal(string memory _description, uint256 _amount, address payable _recipient) public {
        require(isMember[msg.sender], "Only members can create a proposal"); 
        require(_amount <= totalBalance, "Insufficient funds in wallet"); 

        Proposal storage newProposal = proposals[proposalCount];
        
        newProposal.id = proposalCount;
        newProposal.recipient = _recipient;
        newProposal.description = _description;
        newProposal.amount = _amount;
        newProposal.timestamp = block.timestamp;
        newProposal.approvalCount = 0;
        newProposal.executed = false;
        newProposal.canceled = false;

        proposalCount++;
    }

    function approveProposal(uint256 _proposalId) public {
        require(isMember[msg.sender], "Only members can vote"); 
        
        Proposal storage proposal = proposals[_proposalId];

        require(!proposal.executed, "Proposal already executed");
        require(!proposal.canceled, "Proposal has been canceled");
        require(!proposal.hasVoted[msg.sender], "You have already voted"); 

        proposal.hasVoted[msg.sender] = true;
        proposal.approvalCount++;
    }

    function executeProposal(uint256 _proposalId) public {
        require(isMember[msg.sender], "Only members can execute");

        Proposal storage proposal = proposals[_proposalId]; 

        require(!proposal.executed, "Proposal already executed"); 
        require(!proposal.canceled, "Proposal has been canceled");
        require((proposal.approvalCount * 100) / totalMembers >= 80, "Approval count must be at least 80% of total members");
        require(proposal.amount <= totalBalance, "Insufficient funds");

        proposal.executed = true;
        totalBalance -= proposal.amount;
        
        proposal.recipient.transfer(proposal.amount);
    }
    
    function getAllMembers() public view returns (address[] memory) {
        return memberList;
    }

    function checkVoteStatus(uint256 _proposalId, address _member) public view returns (bool) {
        return proposals[_proposalId].hasVoted[_member];
    }

    function getWalletBalance() public view returns (uint256) {
        return address(this).balance;
    }

    // 3. ฟังก์ชันแก้ไขคำขอ (ผู้สร้างคำขอเท่านั้นที่แก้ได้)

    function editProposal(uint256 _proposalId, string memory _newDescription, uint256 _newAmount) public {
        Proposal storage proposal = proposals[_proposalId];
        
        require(msg.sender == proposal.recipient, "Only the creator can edit this proposal");
        require(!proposal.executed, "Cannot edit an executed proposal");
        require(proposal.approvalCount == 0, "Cannot edit a proposal that already has votes");

        proposal.description = _newDescription;
        proposal.amount = _newAmount;
    }

    // 4. ฟังก์ชันยกเลิก/ลบคำขอ (เปลี่ยนสถานะ)

    function cancelProposal(uint256 _proposalId) public {
        Proposal storage proposal = proposals[_proposalId];
        
        require(msg.sender == proposal.recipient, "Only the creator can cancel this proposal");
        require(!proposal.executed, "Cannot cancel an executed proposal");
        require(!proposal.canceled, "Proposal is already canceled");

        proposal.canceled = true;
    }
}