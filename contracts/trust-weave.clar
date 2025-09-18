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

;; Establish verifiable social connection with another user
(define-public (follow-user (following-id uint))
  (let
    (
      (follower-profile-result (map-get? principal-to-profile tx-sender))
      (current-block stacks-block-height)
    )
    ;; Resolve follower's verified identity
    (match follower-profile-result
      follower-id
      (begin
        ;; Prevent circular self-following relationships
        (asserts! (not (is-eq follower-id following-id)) ERR_SELF_FOLLOW)
        
        ;; Validate target profile exists and is active
        (asserts! (is-some (get-profile following-id)) ERR_PROFILE_NOT_FOUND)
        
        ;; Check for existing relationship to prevent duplicates
        (asserts! (not (is-following follower-id following-id)) ERR_ALREADY_FOLLOWING)
        
        ;; Create timestamped follow relationship record
        (map-set following
          { follower: follower-id, following: following-id }
          { followed-at: current-block, is-active: true }
        )
        
        ;; Update follower count metrics for followed user
        (match (get-profile following-id)
          following-profile
          (map-set profiles
            { profile-id: following-id }
            (merge following-profile { follower-count: (+ (get follower-count following-profile) u1) })
          )
          false
        )
        
        ;; Update following count metrics for follower user
        (match (get-profile follower-id)
          follower-profile
          (map-set profiles
            { profile-id: follower-id }
            (merge follower-profile { following-count: (+ (get following-count follower-profile) u1) })
          )
          false
        )
        
        (ok true)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Remove existing social connection between users
(define-public (unfollow-user (following-id uint))
  (let
    (
      (follower-profile-result (map-get? principal-to-profile tx-sender))
    )
    ;; Resolve follower's verified identity
    (match follower-profile-result
      follower-id
      (begin
        ;; Verify active relationship exists before removal
        (asserts! (is-following follower-id following-id) ERR_NOT_FOLLOWING)
        
        ;; Remove follow relationship from social graph
        (map-delete following { follower: follower-id, following: following-id })
        
        ;; Decrement follower count for previously followed user
        (match (get-profile following-id)
          following-profile
          (map-set profiles
            { profile-id: following-id }
            (merge following-profile { follower-count: (- (get follower-count following-profile) u1) })
          )
          false
        )
        
        ;; Decrement following count for unfollowing user
        (match (get-profile follower-id)
          follower-profile
          (map-set profiles
            { profile-id: follower-id }
            (merge follower-profile { following-count: (- (get following-count follower-profile) u1) })
          )
          false
        )
        
        (ok true)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Publish content to decentralized social network
(define-public (create-post (content (string-utf8 500)))
  (let
    (
      (author-profile-result (map-get? principal-to-profile tx-sender))
      (post-id (var-get next-post-id))
      (current-block stacks-block-height)
    )
    ;; Resolve author's verified profile identity
    (match author-profile-result
      author-id
      (begin
        ;; Create immutable content record with metadata
        (map-set posts
          { post-id: post-id }
          {
            author: author-id,
            content: content,
            created-at: current-block,
            boosted-amount: u0,
            endorsement-count: u0,
            is-active: true
          }
        )
        
        ;; Update author's content publication metrics
        (match (get-profile author-id)
          author-profile
          (map-set profiles
            { profile-id: author-id }
            (merge author-profile { post-count: (+ (get post-count author-profile) u1) })
          )
          false
        )
        
        ;; Increment global post counter for next publication
        (var-set next-post-id (+ post-id u1))
        
        (ok post-id)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Amplify content visibility through economic commitment
(define-public (boost-post (post-id uint) (amount uint))
  (let
    (
      (current-block stacks-block-height)
    )
    ;; Validate minimum boost amount meets protocol standards
    (asserts! (>= amount MIN_POST_BOOST) ERR_INVALID_AMOUNT)
    
    ;; Verify target post exists and is accessible
    (asserts! (is-some (get-post post-id)) ERR_POST_NOT_FOUND)
    
    ;; Check user has sufficient balance for boost commitment
    (asserts! (>= (stx-get-balance tx-sender) amount) ERR_INSUFFICIENT_FUNDS)
    
    ;; Transfer boost funds to protocol treasury for content amplification
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record timestamped boost transaction with amount
    (map-set post-boosts
      { post-id: post-id, booster: tx-sender }
      { amount: amount, boosted-at: current-block }
    )
    
    ;; Update post's cumulative boost amount for ranking algorithms
    (match (get-post post-id)
      post-data
      (map-set posts
        { post-id: post-id }
        (merge post-data { boosted-amount: (+ (get boosted-amount post-data) amount) })
      )
      false
    )
    
    (ok true)
  )
)

;; Endorse content quality through stake-backed validation
(define-public (endorse-post (post-id uint) (stake-amount uint))
  (let
    (
      (endorser-profile-result (map-get? principal-to-profile tx-sender))
      (current-block stacks-block-height)
    )
    ;; Validate endorsement meets minimum stake requirement
    (asserts! (>= stake-amount MIN_ENDORSEMENT_STAKE) ERR_INVALID_AMOUNT)
    
    ;; Verify target post exists for endorsement
    (asserts! (is-some (get-post post-id)) ERR_POST_NOT_FOUND)
    
    ;; Resolve endorser's verified profile identity
    (match endorser-profile-result
      endorser-id
      (begin
        ;; Prevent duplicate endorsements from same user
        (asserts! (is-none (map-get? post-endorsements { post-id: post-id, endorser: endorser-id })) ERR_ALREADY_ENDORSED)
        
        ;; Verify endorser has sufficient balance for stake commitment
        (asserts! (>= (stx-get-balance tx-sender) stake-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Lock endorsement stake in protocol treasury
        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
        
        ;; Record timestamped endorsement with stake amount
        (map-set post-endorsements
          { post-id: post-id, endorser: endorser-id }
          { endorsed-at: current-block, stake-amount: stake-amount }
        )
        
        ;; Increment post's total endorsement counter
        (match (get-post post-id)
          post-data
          (map-set posts
            { post-id: post-id }
            (merge post-data { endorsement-count: (+ (get endorsement-count post-data) u1) })
          )
          false
        )
        
        ;; Boost original author's reputation through community validation
        (match (get-post post-id)
          post-data
          (match (get-profile (get author post-data))
            author-profile
            (map-set profiles
              { profile-id: (get author post-data) }
              (merge author-profile { total-endorsements: (+ (get total-endorsements author-profile) u1) })
            )
            false
          )
          false
        )
        
        (ok true)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Validate peer reputation through economic stake backing
(define-public (endorse-profile (endorsed-id uint) (stake-amount uint) (message (string-utf8 140)))
  (let
    (
      (endorser-profile-result (map-get? principal-to-profile tx-sender))
      (current-block stacks-block-height)
    )
    ;; Validate endorsement meets minimum stake requirement
    (asserts! (>= stake-amount MIN_ENDORSEMENT_STAKE) ERR_INVALID_AMOUNT)
    
    ;; Verify target profile exists for endorsement
    (asserts! (is-some (get-profile endorsed-id)) ERR_PROFILE_NOT_FOUND)
    
    ;; Resolve endorser's verified profile identity
    (match endorser-profile-result
      endorser-id
      (begin
        ;; Prevent self-endorsement to maintain integrity
        (asserts! (not (is-eq endorser-id endorsed-id)) ERR_UNAUTHORIZED)
        
        ;; Check for existing endorsement to prevent duplicates
        (asserts! (is-none (map-get? profile-endorsements { endorser: endorser-id, endorsed: endorsed-id })) ERR_ALREADY_ENDORSED)
        
        ;; Verify endorser has sufficient balance for stake commitment
        (asserts! (>= (stx-get-balance tx-sender) stake-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Lock peer endorsement stake in protocol treasury
        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
        
        ;; Record comprehensive peer endorsement with message
        (map-set profile-endorsements
          { endorser: endorser-id, endorsed: endorsed-id }
          { endorsed-at: current-block, stake-amount: stake-amount, message: message }
        )
        
        ;; Increase endorsed user's reputation through peer validation
        (match (get-profile endorsed-id)
          endorsed-profile
          (map-set profiles
            { profile-id: endorsed-id }
            (merge endorsed-profile { total-endorsements: (+ (get total-endorsements endorsed-profile) u1) })
          )
          false
        )
        
        (ok true)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Update profile information while maintaining identity verification
(define-public (update-profile (bio (string-utf8 280)) (avatar-url (string-ascii 200)))
  (let
    (
      (profile-result (map-get? principal-to-profile tx-sender))
    )
    (match profile-result
      profile-id
      (match (get-profile profile-id)
        profile-data
        (begin
          (map-set profiles
            { profile-id: profile-id }
            (merge profile-data { bio: bio, avatar-url: avatar-url })
          )
          (ok true)
        )
        ERR_PROFILE_NOT_FOUND
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; Enhance reputation through additional economic stake commitment
(define-public (stake-for-reputation (amount uint))
  (let
    (
      (profile-result (map-get? principal-to-profile tx-sender))
      (current-block stacks-block-height)
    )
    ;; Validate minimum additional stake amount
    (asserts! (>= amount MIN_POST_BOOST) ERR_INVALID_AMOUNT)
    
    ;; Check user has sufficient balance for additional staking
    (asserts! (>= (stx-get-balance tx-sender) amount) ERR_INSUFFICIENT_FUNDS)
    
    (match profile-result
      profile-id
      (begin
        ;; Transfer additional reputation stake to protocol treasury
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Update profile's total cumulative stake amount
        (match (get-profile profile-id)
          profile-data
          (map-set profiles
            { profile-id: profile-id }
            (merge profile-data { staked-amount: (+ (get staked-amount profile-data) amount) })
          )
          false
        )
        
        ;; Record additional stake transaction with timestamp
        (map-set profile-stakes
          { profile-id: profile-id, staker: tx-sender }
          { amount: amount, staked-at: current-block }
        )
        
        (ok true)
      )
      ERR_PROFILE_NOT_FOUND
    )
  )
)

;; PROTOCOL ADMINISTRATION AND GOVERNANCE

;; Update protocol fee structure (restricted to contract owner)
(define-public (set-protocol-fee-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (<= new-rate u1000) ERR_INVALID_AMOUNT) ;; Maximum 10% fee cap
    (var-set protocol-fee-rate new-rate)
    (ok true)
  )
)