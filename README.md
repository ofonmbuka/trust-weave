# TrustWeave Protocol

**Decentralized Social Infrastructure Anchored on Bitcoin Security**

---

## 📖 Overview

**TrustWeave Protocol** establishes the first Bitcoin-secured decentralized social networking layer, where digital relationships and identities are **validated through economic commitment**. Built with **Stacks smart contracts**, the protocol reimagines social interactions as stake-backed commitments, eliminating spam, fake engagement, and bot-driven networks.

Instead of extracting value from users, TrustWeave **returns economic benefits to communities**, rewarding authentic contributions and building portable digital reputation across applications.

---

## 🚀 Key Innovations

* **Bitcoin-Secured Identity** – User profiles require an STX stake for verification.
* **Stake-Weighted Content Curation** – Posts and endorsements require skin-in-the-game, filtering out noise.
* **Algorithmic Reputation Scoring** – Multi-dimensional reputation system derived from staking, following, posting, and endorsements.
* **Peer-to-Peer Trust Validation** – Social graph and endorsements backed by economic commitments.
* **Cross-Application Portability** – Reputation and identity can be leveraged across multiple dApps.
* **Community-Owned Governance** – Transparent parameters (fees, thresholds) controlled on-chain.

---

## 🏗️ System Overview

At its core, TrustWeave introduces an **economic trust layer** for social interaction:

1. **Identity Verification**

   * Users create profiles by staking a minimum amount of STX.
   * Username uniqueness and principal mapping are enforced at the protocol level.

2. **Social Graph**

   * Following/unfollowing relationships are **verified and timestamped**.
   * Counts for followers/following update dynamically.

3. **Content Publishing & Amplification**

   * Users publish posts (on-chain metadata).
   * Posts can be **boosted** by committing STX, amplifying visibility.

4. **Reputation Mechanism**

   * **Endorsements**: Stake-backed validation of posts and profiles.
   * **Reputation Score**: Derived from cumulative stake, followers, endorsements, and contributions.

5. **Governance**

   * Protocol fee rates and parameters can be updated by the contract owner (or DAO governance in extensions).

---

## 🔑 Contract Architecture

The Clarity contract defines **modular registries and mappings** to track identity, relationships, and interactions:

### Core Registries

* **Profiles Registry** – User identity metadata with STX stake commitments.
* **Social Graph (Following Map)** – Tracks bidirectional relationships.
* **Posts Registry** – Content storage with metadata (boosts, endorsements).
* **Endorsements Registry** – Stake-backed validation of both posts and profiles.
* **Stake Pools** – Tracks STX staked toward identity/reputation.

### Key Components

| Component                | Description                                                       |
| ------------------------ | ----------------------------------------------------------------- |
| **profiles**             | Core user identity registry with stake, reputation, and metadata. |
| **username-to-profile**  | Ensures username uniqueness and resolution.                       |
| **principal-to-profile** | Maps principals to active profiles.                               |
| **following**            | Tracks verifiable follow relationships.                           |
| **posts**                | Content registry with boost and endorsement metadata.             |
| **post-endorsements**    | Tracks stake-backed post validation.                              |
| **profile-endorsements** | Peer-to-peer trust commitments with stake + message.              |
| **profile-stakes**       | Stake records per user identity.                                  |
| **post-boosts**          | Captures amplification commitments for content.                   |

---

## 🔄 Data Flow

### Example: Profile Creation

1. User calls `create-profile` with username, bio, and avatar.
2. Contract checks:

   * Principal doesn’t already own a profile.
   * Username is available.
   * User has ≥ **1 STX**.
3. **1 STX stake** is transferred to protocol treasury.
4. Profile record is created, linked to username and principal.

### Example: Post Endorsement

1. Endorser calls `endorse-post` with post ID and stake.
2. Contract checks:

   * Stake ≥ **0.5 STX**.
   * Post exists.
   * Endorser has not already endorsed.
3. Stake is locked into treasury.
4. Post endorsement counter is incremented.
5. Author’s reputation score increases.

---

## 📊 Reputation Model

Reputation is a **composite score** calculated from:

* **Staked Amount** (identity + reputation stake).
* **Followers** (weighted bonus).
* **Endorsements** (profile + post validation).
* **Post Count** (content contribution).

This algorithmic score powers **influence metrics** and ranking logic for applications built on TrustWeave.

---

## ⚙️ Protocol Parameters

* **Profile Creation Stake**: `1 STX` (minimum identity verification).
* **Post Boost Fee**: `0.1 STX` minimum.
* **Endorsement Stake**: `0.5 STX` minimum.
* **Protocol Fee Rate**: Default **1%**, capped at **10%**.

---

## 📂 Repository Structure

```
/contracts
  └── trustweave.clar   # Core protocol contract (Clarity)
/docs
  └── architecture.md   # Extended architecture and diagrams (optional)
/tests
  └── trustweave_test.clar  # Unit tests for profiles, posts, endorsements
README.md               # Project overview
```

---

## ✅ Getting Started

1. **Clone repository**

   ```bash
   git clone https://github.com/your-org/trustweave-protocol.git
   cd trustweave-protocol
   ```

2. **Deploy contract** (using Clarinet)

   ```bash
   clarinet contract deploy contracts/trustweave.clar
   ```

3. **Run tests**

   ```bash
   clarinet test
   ```

---

## 🛠️ Future Extensions

* **DAO Governance** – Transition from single owner to token-governed parameter updates.
* **Reputation Portability** – Export/import mechanisms across dApps.
* **NFT Identity Anchors** – Integration with NFT-based avatars and DID standards.
* **Cross-Layer Communication** – Hooks for Bitcoin-native proofs and cross-chain messaging.

---

## 📜 License

MIT License. Open for use, modification, and integration in decentralized applications.
