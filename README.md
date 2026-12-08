# Foundry ERC-20 Token (`OurToken`)

A standard ERC-20 token smart contract built, deployed, and tested with **Solidity** and **Foundry**, following the Cyfrin Updraft Foundry Fundamentals curriculum.

## Overview

- **`OurToken.sol`**: An ERC-20 token implementation built on OpenZeppelin's audited `ERC20` standard, minting an initial supply to the deployer upon construction.
- **`DeployOurToken.s.sol`**: Automated Foundry deployment script configuring the initial token supply (`1000 ether`).
- **`OurTokenTest.t.sol`**: Unit test suite verifying initial token balances, transfers, allowances, and `transferFrom` behavior.

## Tech Stack

- **Solidity** (`^0.8.18`)
- **Foundry** (`forge`, `anvil`, `cast`)
- **OpenZeppelin Contracts**

## Quickstart

### Prerequisites

- [Git](https://git-scm.com/)
- [Foundry](https://book.getfoundry.sh/getting-started/installation)

### Installation

```bash
git clone https://github.com/Sagiri00/Understanding-ERC20.git
cd Understanding-ERC20
forge install