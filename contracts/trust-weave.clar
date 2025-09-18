;; TrustWeave Protocol - Decentralized Social Infrastructure
;;
;; Summary:
;; TrustWeave establishes the first Bitcoin-secured social networking protocol where 
;; digital relationships are validated through economic commitment, creating authentic 
;; communities built on verifiable trust and peer-to-peer reputation systems.
;;
;; Description:
;; TrustWeave reimagines social networking by anchoring digital identity and relationships 
;; to Bitcoin's immutable ledger through Stacks smart contracts. Users commit STX tokens 
;; to establish verified profiles, endorse quality content, and build measurable reputation 
;; through peer validation. This economic layer eliminates bot networks, spam, and fake 
;; engagement by requiring skin-in-the-game for every interaction. The protocol rewards 
;; valuable contributions through stake-weighted voting, creates transparent influence 
;; metrics, and enables portable digital reputation across applications. Unlike traditional 
;; platforms that extract value from users, TrustWeave returns economic benefits to 
;; community members who contribute genuine value, fostering sustainable social ecosystems 
;; where quality trumps quantity and trust is algorithmically verifiable.
;;
;; Innovation Highlights:
;; - Bitcoin-secured digital identity with economic validation
;; - Stake-based content curation eliminating low-quality noise
;; - Algorithmic reputation scoring through peer endorsement networks
;; - Cross-application social identity with verifiable trust metrics
;; - Community-owned social infrastructure with transparent governance

;; PROTOCOL CONSTANTS AND CONFIGURATION

(define-constant CONTRACT_OWNER tx-sender)

;; Protocol Error Definitions
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_PROFILE_EXISTS (err u101))
(define-constant ERR_PROFILE_NOT_FOUND (err u102))
(define-constant ERR_INSUFFICIENT_FUNDS (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_ALREADY_FOLLOWING (err u105))
(define-constant ERR_NOT_FOLLOWING (err u106))
(define-constant ERR_SELF_FOLLOW (err u107))
(define-constant ERR_ALREADY_ENDORSED (err u108))
(define-constant ERR_POST_NOT_FOUND (err u109))
(define-constant ERR_INVALID_POST_ID (err u110))

;; Economic Parameters (in microSTX)
(define-constant MIN_PROFILE_STAKE u1000000)    ;; 1 STX - Identity verification stake
(define-constant MIN_POST_BOOST u100000)        ;; 0.1 STX - Content amplification fee
(define-constant MIN_ENDORSEMENT_STAKE u500000) ;; 0.5 STX - Peer validation commitment

;; PROTOCOL STATE MANAGEMENT

(define-data-var next-profile-id uint u1)
(define-data-var next-post-id uint u1)
(define-data-var protocol-fee-rate uint u100) ;; 1% = 100 basis points

;; CORE DATA STRUCTURES

;; Digital Identity Registry - Verified user profiles with stake commitment
(define-map profiles
  { profile-id: uint }
  {
    owner: principal,
    username: (string-ascii 50),
    bio: (string-utf8 280),
    avatar-url: (string-ascii 200),
    created-at: uint,
    staked-amount: uint,
    reputation-score: uint,
    follower-count: uint,
    following-count: uint,
    post-count: uint,
    total-endorsements: uint,
    is-active: bool
  }
)

;; Username Resolution System - Mapping usernames to profile IDs
(define-map username-to-profile (string-ascii 50) uint)

;; Principal Identity Mapping - Linking blockchain addresses to profiles
(define-map principal-to-profile principal uint)

;; Social Connection Graph - Verified follow relationships
(define-map following
  { follower: uint, following: uint }
  { followed-at: uint, is-active: bool }
)

;; Content Publication Registry - User-generated content with metadata
(define-map posts
  { post-id: uint }
  {
    author: uint,
    content: (string-utf8 500),
    created-at: uint,
    boosted-amount: uint,
    endorsement-count: uint,
    is-active: bool
  }
)

;; Content Endorsement Tracking - Stake-backed content validation
(define-map post-endorsements
  { post-id: uint, endorser: uint }
  { endorsed-at: uint, stake-amount: uint }
)

;; Peer Reputation Validation - Profile endorsements with economic backing
(define-map profile-endorsements
  { endorser: uint, endorsed: uint }
  { endorsed-at: uint, stake-amount: uint, message: (string-utf8 140) }
)

;; Individual Stake Pools - User-specific reputation staking
(define-map profile-stakes
  { profile-id: uint, staker: principal }
  { amount: uint, staked-at: uint }
)

;; Content Amplification System - Economic content boosting mechanism
(define-map post-boosts
  { post-id: uint, booster: principal }
  { amount: uint, boosted-at: uint }
)

;; READ-ONLY QUERY INTERFACE

;; Retrieve complete profile information by unique identifier
(define-read-only (get-profile (profile-id uint))
  (map-get? profiles { profile-id: profile-id })
)

;; Resolve profile information using username lookup
(define-read-only (get-profile-by-username (username (string-ascii 50)))
  (match (map-get? username-to-profile username)
    profile-id (get-profile profile-id)
    none
  )
)

;; Find profile associated with blockchain principal address
(define-read-only (get-profile-by-principal (user principal))
  (match (map-get? principal-to-profile user)
    profile-id (get-profile profile-id)
    none
  )
)

;; Check username availability for registration
(define-read-only (is-username-available (username (string-ascii 50)))
  (is-none (map-get? username-to-profile username))
)

;; Verify active follow relationship between users
(define-read-only (is-following (follower-id uint) (following-id uint))
  (match (map-get? following { follower: follower-id, following: following-id })
    follow-data (get is-active follow-data)
    false
  )
)

;; Retrieve published content by unique post identifier
(define-read-only (get-post (post-id uint))
  (map-get? posts { post-id: post-id })
)

;; Get next available profile identifier for registration
(define-read-only (get-next-profile-id)
  (var-get next-profile-id)
)

;; Get next available post identifier for content creation
(define-read-only (get-next-post-id)
  (var-get next-post-id)
)

;; Calculate comprehensive reputation score using multiple metrics
(define-read-only (calculate-reputation-score (profile-id uint))
  (match (get-profile profile-id)
    profile-data
    (let
      (
        (base-score (get staked-amount profile-data))
        (follower-bonus (* (get follower-count profile-data) u1000))
        (endorsement-bonus (* (get total-endorsements profile-data) u2000))
        (post-bonus (* (get post-count profile-data) u500))
      )
      (+ base-score (+ follower-bonus (+ endorsement-bonus post-bonus)))
    )
    u0
  )
)

;; CORE PROTOCOL FUNCTIONS

;; Create verified user profile with economic stake commitment
(define-public (create-profile 
  (username (string-ascii 50))
  (bio (string-utf8 280))
  (avatar-url (string-ascii 200))
)
  (let
    (
      (profile-id (var-get next-profile-id))
      (current-block stacks-block-height)
    )
    ;; Ensure no existing profile for this principal
    (asserts! (is-none (map-get? principal-to-profile tx-sender)) ERR_PROFILE_EXISTS)
    
    ;; Guarantee username uniqueness across the protocol
    (asserts! (is-username-available username) ERR_PROFILE_EXISTS)
    
    ;; Verify user meets minimum stake requirement for identity verification
    (asserts! (>= (stx-get-balance tx-sender) MIN_PROFILE_STAKE) ERR_INSUFFICIENT_FUNDS)
    
    ;; Lock identity verification stake in protocol treasury
    (try! (stx-transfer? MIN_PROFILE_STAKE tx-sender (as-contract tx-sender)))
    
    ;; Initialize complete profile record with metadata
    (map-set profiles
      { profile-id: profile-id }
      {
        owner: tx-sender,
        username: username,
        bio: bio,
        avatar-url: avatar-url,
        created-at: current-block,
        staked-amount: MIN_PROFILE_STAKE,
        reputation-score: MIN_PROFILE_STAKE,
        follower-count: u0,
        following-count: u0,
        post-count: u0,
        total-endorsements: u0,
        is-active: true
      }
    )
    
    ;; Establish bidirectional identity resolution mappings
    (map-set username-to-profile username profile-id)
    (map-set principal-to-profile tx-sender profile-id)
    (map-set profile-stakes 
      { profile-id: profile-id, staker: tx-sender }
      { amount: MIN_PROFILE_STAKE, staked-at: current-block }
    )
    
    ;; Increment global profile counter for next registration
    (var-set next-profile-id (+ profile-id u1))
    
    (ok profile-id)
  )
)