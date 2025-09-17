;; ================================================================================================
;; CAMBRIC SYNTHETIC ASSET PROTOCOL
;; ================================================================================================
;; A comprehensive synthetic asset protocol for Stacks blockchain featuring:
;; - Multi-collateral synthetic asset creation (sUSD, sBTC, sSTX, etc.)
;; - Dynamic collateralization ratios based on asset volatility
;; - Automated liquidation mechanisms with incentive structures
;; - Oracle integration for real-time price feeds
;; - Governance token (CAMB) for protocol decisions
;; - Yield farming and staking mechanisms
;; ================================================================================================

;; ================================================================================================
;; CONSTANTS AND ERROR CODES
;; ================================================================================================

;; Error codes for comprehensive error handling
(define-constant ERR_UNAUTHORIZED (err u1000))
(define-constant ERR_INVALID_AMOUNT (err u1001))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u1002))
(define-constant ERR_POSITION_NOT_FOUND (err u1003))
(define-constant ERR_LIQUIDATION_NOT_ALLOWED (err u1004))
(define-constant ERR_ORACLE_FAILURE (err u1005))
(define-constant ERR_ASSET_NOT_SUPPORTED (err u1006))
(define-constant ERR_BELOW_MIN_RATIO (err u1007))
(define-constant ERR_ALREADY_LIQUIDATED (err u1008))
(define-constant ERR_INVALID_ORACLE (err u1009))
(define-constant ERR_GOVERNANCE_ONLY (err u1010))
(define-constant ERR_PAUSED (err u1011))
(define-constant ERR_INVALID_PARAMETER (err u1012))

;; Protocol constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant MIN_COLLATERAL_RATIO u150) ;; 150% minimum
(define-constant LIQUIDATION_RATIO u120)    ;; 120% liquidation threshold
(define-constant LIQUIDATION_PENALTY u10)   ;; 10% liquidation penalty
(define-constant STABILITY_FEE u2)          ;; 2% annual stability fee
(define-constant MAX_ASSETS u50)            ;; Maximum supported synthetic assets
(define-constant PRECISION u1000000)        ;; 6 decimal precision

;; ================================================================================================
;; DATA STRUCTURES AND STORAGE
;; ================================================================================================

;; Synthetic asset registry
(define-map synthetic-assets
  { asset-id: uint }
  {
    name: (string-ascii 32),
    symbol: (string-ascii 16),
    oracle-contract: principal,
    min-collateral-ratio: uint,
    liquidation-ratio: uint,
    stability-fee: uint,
    is-active: bool,
    total-supply: uint,
    total-collateral: uint
  }
)

;; User collateral positions
(define-map user-positions
  { user: principal, asset-id: uint }
  {
    collateral-amount: uint,
    synthetic-amount: uint,
    last-update: uint,
    accumulated-fees: uint,
    is-liquidated: bool
  }
)

;; Oracle registry for price feeds
(define-map oracles
  { oracle-id: uint }
  {
    contract-addr: principal,
    is-active: bool,
    asset-pair: (string-ascii 16),
    last-update: uint,
    deviation-threshold: uint
  }
)

;; Liquidation queue for efficient processing
(define-map liquidation-queue
  { position-id: uint }
  {
    user: principal,
    asset-id: uint,
    collateral: uint,
    synthetic: uint,
    liquidator: (optional principal),
    timestamp: uint
  }
)

;; Governance proposals
(define-map governance-proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-ascii 64),
    description: (string-ascii 256),
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    executed: bool,
    proposal-type: uint
  }
)

;; Yield farming pools
(define-map yield-pools
  { pool-id: uint }
  {
    asset-id: uint,
    total-staked: uint,
    reward-rate: uint,
    last-update: uint,
    reward-per-token: uint
  }
)

;; User staking positions
(define-map user-stakes
  { user: principal, pool-id: uint }
  {
    amount: uint,
    reward-debt: uint,
    last-claim: uint
  }
)

;; Protocol state variables
(define-data-var protocol-paused bool false)
(define-data-var asset-counter uint u0)
(define-data-var oracle-counter uint u0)
(define-data-var proposal-counter uint u0)
(define-data-var liquidation-counter uint u0)
(define-data-var pool-counter uint u0)
(define-data-var total-camb-supply uint u0)
(define-data-var governance-threshold uint u1000000)

;; ================================================================================================
;; ORACLE AND PRICING MODULE
;; ================================================================================================

;; Mock price function for demonstration (would be replaced with real oracle calls)
(define-read-only (get-asset-price (asset-id uint))
  (if (is-eq asset-id u1)
    u100000000  ;; sUSD = $1.00
    (if (is-eq asset-id u2)
      u4500000000 ;; sBTC = $45,000
      (if (is-eq asset-id u3)
        u300000000  ;; sSTX = $3.00
        u100000000  ;; Default $1.00
      )
    )
  )
)

;; Get STX price (collateral asset)
(define-read-only (get-stx-price)
  u200000000 ;; $2.00 - would be from oracle
)

;; Validate oracle data integrity
(define-read-only (validate-oracle-data (asset-id uint) (price uint) (timestamp uint))
  (let (
    (current-block stacks-block-height)
    (max-block-age u144) ;; ~24 hours assuming 10min blocks
  )
    (and
      (> price u0)
      (< (- current-block timestamp) max-block-age)
    )
  )
)

;; Register new oracle
(define-public (register-oracle (contract-addr principal) (asset-pair (string-ascii 16)) (deviation-threshold uint))
  (let ((oracle-id (+ (var-get oracle-counter) u1)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    
    (map-set oracles
      { oracle-id: oracle-id }
      {
        contract-addr: contract-addr,
        is-active: true,
        asset-pair: asset-pair,
        last-update: stacks-block-height,
        deviation-threshold: deviation-threshold
      }
    )
    
    (var-set oracle-counter oracle-id)
    (ok oracle-id)
  )
)

;; ================================================================================================
;; COLLATERAL AND POSITION MANAGEMENT
;; ================================================================================================

;; Create a new synthetic asset position
(define-public (mint-synthetic (asset-id uint) (collateral-amount uint) (synthetic-amount uint))
  (let (
    (asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_SUPPORTED))
    (asset-price (get-asset-price asset-id))
    (stx-price (get-stx-price))
    (collateral-value (* collateral-amount stx-price))
    (synthetic-value (* synthetic-amount asset-price))
    (collateral-ratio (/ (* collateral-value PRECISION) synthetic-value))
    (min-ratio (get min-collateral-ratio asset-info))
  )
    ;; Security checks
    (asserts! (not (var-get protocol-paused)) ERR_PAUSED)
    (asserts! (> collateral-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (> synthetic-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (>= collateral-ratio min-ratio) ERR_INSUFFICIENT_COLLATERAL)
    (asserts! (get is-active asset-info) ERR_ASSET_NOT_SUPPORTED)
    
    ;; Transfer collateral from user
    (try! (stx-transfer? collateral-amount tx-sender (as-contract tx-sender)))
    
    ;; Create or update position
    (let ((existing-position (map-get? user-positions { user: tx-sender, asset-id: asset-id })))
      (if (is-some existing-position)
        ;; Update existing position
        (let ((position (unwrap-panic existing-position)))
          (map-set user-positions
            { user: tx-sender, asset-id: asset-id }
            {
              collateral-amount: (+ (get collateral-amount position) collateral-amount),
              synthetic-amount: (+ (get synthetic-amount position) synthetic-amount),
              last-update: stacks-block-height,
              accumulated-fees: (get accumulated-fees position),
              is-liquidated: false
            }
          )
        )
        ;; Create new position
        (map-set user-positions
          { user: tx-sender, asset-id: asset-id }
          {
            collateral-amount: collateral-amount,
            synthetic-amount: synthetic-amount,
            last-update: stacks-block-height,
            accumulated-fees: u0,
            is-liquidated: false
          }
        )
      )
    )
    
    ;; Update asset totals
    (map-set synthetic-assets
      { asset-id: asset-id }
      (merge asset-info {
        total-supply: (+ (get total-supply asset-info) synthetic-amount),
        total-collateral: (+ (get total-collateral asset-info) collateral-amount)
      })
    )
    
    ;; Emit event
    (print { 
      event: "synthetic-minted",
      user: tx-sender,
      asset-id: asset-id,
      collateral: collateral-amount,
      synthetic: synthetic-amount,
      ratio: collateral-ratio
    })
    
    (ok synthetic-amount)
  )
)

;; Add collateral to existing position
(define-public (add-collateral (asset-id uint) (amount uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: tx-sender, asset-id: asset-id }) ERR_POSITION_NOT_FOUND))
  )
    (asserts! (not (var-get protocol-paused)) ERR_PAUSED)
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (get is-liquidated position)) ERR_ALREADY_LIQUIDATED)
    
    ;; Transfer additional collateral
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update position
    (map-set user-positions
      { user: tx-sender, asset-id: asset-id }
      (merge position {
        collateral-amount: (+ (get collateral-amount position) amount),
        last-update: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Burn synthetic tokens and withdraw collateral
(define-public (burn-synthetic (asset-id uint) (synthetic-amount uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: tx-sender, asset-id: asset-id }) ERR_POSITION_NOT_FOUND))
    (asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_SUPPORTED))
    (collateral-to-return (/ (* (get collateral-amount position) synthetic-amount) (get synthetic-amount position)))
  )
    (asserts! (not (var-get protocol-paused)) ERR_PAUSED)
    (asserts! (<= synthetic-amount (get synthetic-amount position)) ERR_INVALID_AMOUNT)
    (asserts! (not (get is-liquidated position)) ERR_ALREADY_LIQUIDATED)
    
    ;; Update position
    (map-set user-positions
      { user: tx-sender, asset-id: asset-id }
      (merge position {
        collateral-amount: (- (get collateral-amount position) collateral-to-return),
        synthetic-amount: (- (get synthetic-amount position) synthetic-amount),
        last-update: stacks-block-height
      })
    )
    
    ;; Update asset totals
    (map-set synthetic-assets
      { asset-id: asset-id }
      (merge asset-info {
        total-supply: (- (get total-supply asset-info) synthetic-amount),
        total-collateral: (- (get total-collateral asset-info) collateral-to-return)
      })
    )
    
    ;; Return collateral to user
    (try! (as-contract (stx-transfer? collateral-to-return tx-sender tx-sender)))
    
    (ok collateral-to-return)
  )
)

;; ================================================================================================
;; LIQUIDATION MECHANISM
;; ================================================================================================

;; Check if a position is eligible for liquidation
(define-read-only (is-liquidatable (user principal) (asset-id uint))
  (let ((position-opt (map-get? user-positions { user: user, asset-id: asset-id })))
    (if (is-some position-opt)
      (let (
        (position (unwrap-panic position-opt))
        (asset-info-opt (map-get? synthetic-assets { asset-id: asset-id }))
      )
        (if (and (is-some asset-info-opt) (not (get is-liquidated position)))
          (let (
            (asset-info (unwrap-panic asset-info-opt))
            (asset-price (get-asset-price asset-id))
            (stx-price (get-stx-price))
            (collateral-value (* (get collateral-amount position) stx-price))
            (synthetic-value (* (get synthetic-amount position) asset-price))
            (current-ratio (/ (* collateral-value PRECISION) synthetic-value))
            (liquidation-threshold (get liquidation-ratio asset-info))
          )
            (< current-ratio liquidation-threshold)
          )
          false
        )
      )
      false
    )
  )
)

;; Liquidate an undercollateralized position
(define-public (liquidate-position (user principal) (asset-id uint))
  (let (
    (position (unwrap! (map-get? user-positions { user: user, asset-id: asset-id }) ERR_POSITION_NOT_FOUND))
    (asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_SUPPORTED))
    (liquidation-id (var-get liquidation-counter))
  )
    (asserts! (not (var-get protocol-paused)) ERR_PAUSED)
    (asserts! (is-liquidatable user asset-id) ERR_LIQUIDATION_NOT_ALLOWED)
    (asserts! (not (get is-liquidated position)) ERR_ALREADY_LIQUIDATED)
    
    ;; Calculate liquidation amounts
    (let (
      (synthetic-debt (get synthetic-amount position))
      (collateral-amount (get collateral-amount position))
      (liquidation-penalty-amount (/ (* collateral-amount LIQUIDATION_PENALTY) u100))
      (liquidator-reward (/ liquidation-penalty-amount u2))
      (protocol-fee (- liquidation-penalty-amount liquidator-reward))
      (remaining-collateral (- collateral-amount liquidation-penalty-amount))
    )
      
      ;; Mark position as liquidated
      (map-set user-positions
        { user: user, asset-id: asset-id }
        (merge position { is-liquidated: true })
      )
      
      ;; Add to liquidation queue for processing
      (map-set liquidation-queue
        { position-id: liquidation-id }
        {
          user: user,
          asset-id: asset-id,
          collateral: collateral-amount,
          synthetic: synthetic-debt,
          liquidator: (some tx-sender),
          timestamp: stacks-block-height
        }
      )
      
      ;; Update counters
      (var-set liquidation-counter (+ liquidation-id u1))
      
      ;; Reward liquidator
      (try! (as-contract (stx-transfer? liquidator-reward tx-sender tx-sender)))
      
      ;; Update protocol metrics
      (map-set synthetic-assets
        { asset-id: asset-id }
        (merge asset-info {
          total-supply: (- (get total-supply asset-info) synthetic-debt),
          total-collateral: (- (get total-collateral asset-info) collateral-amount)
        })
      )
      
      (print { 
        event: "position-liquidated",
        user: user,
        liquidator: tx-sender,
        asset-id: asset-id,
        collateral: collateral-amount,
        penalty: liquidation-penalty-amount
      })
      
      (ok liquidation-id)
    )
  )
)

;; ================================================================================================
;; ASSET MANAGEMENT
;; ================================================================================================

;; Add a new synthetic asset (governance only)
(define-public (add-synthetic-asset 
    (name (string-ascii 32))
    (symbol (string-ascii 16))
    (oracle-contract principal)
    (min-collateral-ratio uint)
    (liquidation-ratio uint)
    (stability-fee uint))
  (let ((asset-id (+ (var-get asset-counter) u1)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    (asserts! (>= min-collateral-ratio u110) ERR_BELOW_MIN_RATIO)
    (asserts! (>= liquidation-ratio u105) ERR_BELOW_MIN_RATIO)
    (asserts! (<= stability-fee u1000) ERR_INVALID_AMOUNT)
    
    (map-set synthetic-assets
      { asset-id: asset-id }
      {
        name: name,
        symbol: symbol,
        oracle-contract: oracle-contract,
        min-collateral-ratio: min-collateral-ratio,
        liquidation-ratio: liquidation-ratio,
        stability-fee: stability-fee,
        is-active: true,
        total-supply: u0,
        total-collateral: u0
      }
    )
    
    (var-set asset-counter asset-id)
    (print { event: "asset-added", asset-id: asset-id, symbol: symbol })
    (ok asset-id)
  )
)

;; Toggle asset active status
(define-public (toggle-asset-status (asset-id uint))
  (let ((asset-info (unwrap! (map-get? synthetic-assets { asset-id: asset-id }) ERR_ASSET_NOT_SUPPORTED)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    
    (map-set synthetic-assets
      { asset-id: asset-id }
      (merge asset-info { is-active: (not (get is-active asset-info)) })
    )
    (ok true)
  )
)

;; ================================================================================================
;; YIELD FARMING MODULE
;; ================================================================================================

;; Create a new yield farming pool
(define-public (create-yield-pool (asset-id uint) (reward-rate uint))
  (let ((pool-id (+ (var-get pool-counter) u1)))
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    (asserts! (is-some (map-get? synthetic-assets { asset-id: asset-id })) ERR_ASSET_NOT_SUPPORTED)
    
    (map-set yield-pools
      { pool-id: pool-id }
      {
        asset-id: asset-id,
        total-staked: u0,
        reward-rate: reward-rate,
        last-update: stacks-block-height,
        reward-per-token: u0
      }
    )
    
    (var-set pool-counter pool-id)
    (ok pool-id)
  )
)

;; Stake synthetic assets in yield pool
(define-public (stake-in-pool (pool-id uint) (amount uint))
  (let (
    (pool-info (unwrap! (map-get? yield-pools { pool-id: pool-id }) ERR_POSITION_NOT_FOUND))
    (user-stake-opt (map-get? user-stakes { user: tx-sender, pool-id: pool-id }))
  )
    (asserts! (> amount u0) ERR_INVALID_AMOUNT)
    
    ;; Update user stake
    (if (is-some user-stake-opt)
      (let ((user-stake (unwrap-panic user-stake-opt)))
        (map-set user-stakes
          { user: tx-sender, pool-id: pool-id }
          {
            amount: (+ (get amount user-stake) amount),
            reward-debt: (get reward-debt user-stake),
            last-claim: stacks-block-height
          }
        )
      )
      (map-set user-stakes
        { user: tx-sender, pool-id: pool-id }
        {
          amount: amount,
          reward-debt: u0,
          last-claim: stacks-block-height
        }
      )
    )
    
    ;; Update pool totals
    (map-set yield-pools
      { pool-id: pool-id }
      (merge pool-info {
        total-staked: (+ (get total-staked pool-info) amount),
        last-update: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; ================================================================================================
;; GOVERNANCE MODULE
;; ================================================================================================

;; Create a governance proposal
(define-public (create-proposal 
    (title (string-ascii 64))
    (description (string-ascii 256))
    (proposal-type uint)
    (voting-period uint))
  (let ((proposal-id (+ (var-get proposal-counter) u1)))
    ;; Require minimum CAMB tokens to create proposal
    (asserts! (>= (get-camb-balance tx-sender) (var-get governance-threshold)) ERR_UNAUTHORIZED)
    (asserts! (<= voting-period u8640) ERR_INVALID_AMOUNT)
    
    (map-set governance-proposals
      { proposal-id: proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        end-block: (+ stacks-block-height voting-period),
        executed: false,
        proposal-type: proposal-type
      }
    )
    
    (var-set proposal-counter proposal-id)
    (print { event: "proposal-created", proposal-id: proposal-id, proposer: tx-sender })
    (ok proposal-id)
  )
)

;; Vote on a governance proposal
(define-public (vote-on-proposal (proposal-id uint) (vote-for bool) (vote-weight uint))
  (let (
    (proposal (unwrap! (map-get? governance-proposals { proposal-id: proposal-id }) ERR_POSITION_NOT_FOUND))
    (camb-balance (get-camb-balance tx-sender))
  )
    (asserts! (>= camb-balance vote-weight) ERR_INSUFFICIENT_COLLATERAL)
    (asserts! (< stacks-block-height (get end-block proposal)) ERR_UNAUTHORIZED)
    
    (if vote-for
      (map-set governance-proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-for: (+ (get votes-for proposal) vote-weight) }))
      (map-set governance-proposals
        { proposal-id: proposal-id }
        (merge proposal { votes-against: (+ (get votes-against proposal) vote-weight) }))
    )
    
    (ok true)
  )
)

;; ================================================================================================
;; EMERGENCY AND ADMIN FUNCTIONS
;; ================================================================================================

;; Emergency pause protocol
(define-public (emergency-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    (var-set protocol-paused true)
    (print { event: "protocol-paused", admin: tx-sender })
    (ok true)
  )
)

;; Resume protocol operations
(define-public (resume-protocol)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    (var-set protocol-paused false)
    (print { event: "protocol-resumed", admin: tx-sender })
    (ok true)
  )
)

;; Update governance threshold
(define-public (update-governance-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_GOVERNANCE_ONLY)
    (asserts! (> new-threshold u0) ERR_INVALID_AMOUNT)
    (var-set governance-threshold new-threshold)
    (print { event: "governance-threshold-updated", new-threshold: new-threshold })
    (ok true)
  )
)

;; ================================================================================================
;; READ-ONLY QUERY FUNCTIONS
;; ================================================================================================

;; Get user position details
(define-read-only (get-user-position (user principal) (asset-id uint))
  (map-get? user-positions { user: user, asset-id: asset-id })
)

;; Get synthetic asset information
(define-read-only (get-synthetic-asset (asset-id uint))
  (map-get? synthetic-assets { asset-id: asset-id })
)

;; Calculate current collateralization ratio
(define-read-only (get-collateral-ratio (user principal) (asset-id uint))
  (let ((position-opt (map-get? user-positions { user: user, asset-id: asset-id })))
    (if (is-some position-opt)
      (let (
        (position (unwrap-panic position-opt))
        (asset-price (get-asset-price asset-id))
        (stx-price (get-stx-price))
        (collateral-value (* (get collateral-amount position) stx-price))
        (synthetic-value (* (get synthetic-amount position) asset-price))
      )
        (if (> synthetic-value u0)
          (ok (/ (* collateral-value PRECISION) synthetic-value))
          (ok u0)
        )
      )
      ERR_POSITION_NOT_FOUND
    )
  )
)

;; Get protocol health metrics
(define-read-only (get-protocol-health)
  {
    total-assets: (var-get asset-counter),
    total-proposals: (var-get proposal-counter),
    total-liquidations: (var-get liquidation-counter),
    protocol-paused: (var-get protocol-paused),
    camb-supply: (var-get total-camb-supply)
  }
)

;; Get liquidation queue status
(define-read-only (get-liquidation-info (position-id uint))
  (map-get? liquidation-queue { position-id: position-id })
)

;; Get yield pool information
(define-read-only (get-yield-pool (pool-id uint))
  (map-get? yield-pools { pool-id: pool-id })
)

;; Get user stake information
(define-read-only (get-user-stake (user principal) (pool-id uint))
  (map-get? user-stakes { user: user, pool-id: pool-id })
)

;; Placeholder for CAMB token balance (would integrate with actual token contract)
(define-read-only (get-camb-balance (user principal))
  u1000000 ;; Mock balance for demonstration
)

;; ================================================================================================
;; INITIALIZATION AND SETUP
;; ================================================================================================

;; Initialize protocol with default synthetic assets
(define-private (init-protocol)
  (begin
    ;; Add sUSD (Synthetic USD)
    (unwrap-panic (add-synthetic-asset 
      "Synthetic USD" 
      "sUSD" 
      CONTRACT_OWNER 
      u150 
      u120 
      u200))
    
    ;; Add sBTC (Synthetic Bitcoin)  
    (unwrap-panic (add-synthetic-asset 
      "Synthetic Bitcoin" 
      "sBTC" 
      CONTRACT_OWNER 
      u200 
      u150 
      u300))
      
    ;; Add sSTX (Synthetic Stacks)
    (unwrap-panic (add-synthetic-asset 
      "Synthetic Stacks" 
      "sSTX" 
      CONTRACT_OWNER 
      u175 
      u130 
      u250))
  )
)

;; Contract initialization
(init-protocol)