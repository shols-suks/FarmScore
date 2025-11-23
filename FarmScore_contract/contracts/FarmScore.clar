;; title: FarmScore
;; version: 1.0.0
;; summary: A protocol that scores yield farming addresses based on strategy performance and sustainability
;; description: Creates synthetic yield derivatives based on farm performance scores

;; traits
;;

;; token definitions
;; Synthetic yield derivative token representing farming performance
(define-fungible-token farm-yield-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-cooldown-active (err u106))
(define-constant err-not-authorized (err u107))

;; Score thresholds
(define-constant max-score u1000)
(define-constant min-score u0)
(define-constant score-decay-rate u10) ;; Score decays by 1% per period
(define-constant sustainability-bonus u50) ;; Bonus for sustainable strategies
(define-constant performance-multiplier u100) ;; Base multiplier for token minting

;; Time constants (in blocks)
(define-constant update-cooldown u144) ;; ~24 hours at 10 min blocks
(define-constant score-period u1008) ;; ~1 week for score calculations

;; data vars
(define-data-var total-registered-farms uint u0)
(define-data-var total-scores-updated uint u0)
(define-data-var protocol-paused bool false)
(define-data-var min-stake-required uint u1000000) ;; 1 STX minimum stake

;; data maps
;; Main farm data storage
(define-map farms
    principal
    {
        score: uint,
        total-yield: uint,
        strategies-count: uint,
        last-update-block: uint,
        registered-block: uint,
        sustainability-rating: uint,
        is-active: bool,
        staked-amount: uint
    }
)

;; Historical performance tracking
(define-map farm-history
    { farm: principal, period: uint }
    {
        period-score: uint,
        period-yield: uint,
        tokens-minted: uint
    }
)

;; Strategy registry for each farm
(define-map farm-strategies
    { farm: principal, strategy-id: uint }
    {
        name: (string-ascii 64),
        performance: uint,
        risk-level: uint,
        created-block: uint,
        is-sustainable: bool
    }
)

;; Authorized score updaters (oracles)
(define-map authorized-updaters principal bool)

;; public functions

;; Register a new farm address
(define-public (register-farm (initial-stake uint))
    (let
        (
            (caller tx-sender)
            (current-block stacks-block-height)
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (is-none (map-get? farms caller)) err-already-registered)
        (asserts! (>= initial-stake (var-get min-stake-required)) err-invalid-amount)

        ;; Transfer stake to contract
        (try! (stx-transfer? initial-stake caller (as-contract tx-sender)))

        ;; Register the farm
        (map-set farms caller
            {
                score: u500, ;; Start with neutral score
                total-yield: u0,
                strategies-count: u0,
                last-update-block: current-block,
                registered-block: current-block,
                sustainability-rating: u50,
                is-active: true,
                staked-amount: initial-stake
            }
        )

        (var-set total-registered-farms (+ (var-get total-registered-farms) u1))
        (ok true)
    )
)

;; Add a new strategy to a farm
(define-public (add-strategy (name (string-ascii 64)) (risk-level uint) (is-sustainable bool))
    (let
        (
            (caller tx-sender)
            (farm-data (unwrap! (map-get? farms caller) err-not-found))
            (new-strategy-id (+ (get strategies-count farm-data) u1))
        )
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (get is-active farm-data) err-not-authorized)
        (asserts! (<= risk-level u100) err-invalid-amount)

        ;; Add strategy
        (map-set farm-strategies
            { farm: caller, strategy-id: new-strategy-id }
            {
                name: name,
                performance: u50, ;; Start with neutral performance
                risk-level: risk-level,
                created-block: stacks-block-height,
                is-sustainable: is-sustainable
            }
        )

        ;; Update farm data
        (map-set farms caller
            (merge farm-data { strategies-count: new-strategy-id })
        )

        (ok new-strategy-id)
    )
)

;; Update farm score (only by authorized updaters or owner)
(define-public (update-farm-score (farm principal) (new-performance uint) (yield-amount uint))
    (let
        (
            (caller tx-sender)
            (farm-data (unwrap! (map-get? farms farm) err-not-found))
            (current-block stacks-block-height)
            (blocks-since-update (- current-block (get last-update-block farm-data)))
        )
        ;; Check authorization
        (asserts! (or (is-eq caller contract-owner)
                     (default-to false (map-get? authorized-updaters caller)))
                  err-not-authorized)
        (asserts! (not (var-get protocol-paused)) err-not-authorized)
        (asserts! (get is-active farm-data) err-not-authorized)
        (asserts! (>= blocks-since-update update-cooldown) err-cooldown-active)
        (asserts! (<= new-performance u100) err-invalid-score)

        (let
            (
                ;; Calculate new score with decay and performance
                (decayed-score (calculate-decayed-score (get score farm-data) blocks-since-update))
                (performance-adjustment (* new-performance u10))
                (sustainability-adjustment (if (>= (get sustainability-rating farm-data) u70)
                                              sustainability-bonus
                                              u0))
                (raw-new-score (+ decayed-score (+ performance-adjustment sustainability-adjustment)))
                (capped-score (if (> raw-new-score max-score) max-score raw-new-score))
                (new-total-yield (+ (get total-yield farm-data) yield-amount))

                ;; Calculate tokens to mint based on score and yield
                (tokens-to-mint (/ (* yield-amount capped-score) performance-multiplier))
            )

            ;; Update farm data
            (map-set farms farm
                (merge farm-data {
                    score: capped-score,
                    total-yield: new-total-yield,
                    last-update-block: current-block
                })
            )

            ;; Record history
            (map-set farm-history
                { farm: farm, period: (/ current-block score-period) }
                {
                    period-score: capped-score,
                    period-yield: yield-amount,
                    tokens-minted: tokens-to-mint
                }
            )

            ;; Mint synthetic yield tokens to the farm
            (if (> tokens-to-mint u0)
                (try! (ft-mint? farm-yield-token tokens-to-mint farm))
                true
            )

            (var-set total-scores-updated (+ (var-get total-scores-updated) u1))
            (ok capped-score)
        )
    )
)

;; Update sustainability rating
(define-public (update-sustainability-rating (farm principal) (new-rating uint))
    (let
        (
            (caller tx-sender)
            (farm-data (unwrap! (map-get? farms farm) err-not-found))
        )
        (asserts! (or (is-eq caller contract-owner)
                     (default-to false (map-get? authorized-updaters caller)))
                  err-not-authorized)
        (asserts! (<= new-rating u100) err-invalid-score)

        (map-set farms farm
            (merge farm-data { sustainability-rating: new-rating })
        )
        (ok true)
    )
)

;; Transfer synthetic yield tokens
(define-public (transfer-yield-tokens (amount uint) (recipient principal))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (> amount u0) err-invalid-amount)
        (ft-transfer? farm-yield-token amount caller recipient)
    )
)

;; Stake additional STX
(define-public (add-stake (amount uint))
    (let
        (
            (caller tx-sender)
            (farm-data (unwrap! (map-get? farms caller) err-not-found))
        )
        (asserts! (> amount u0) err-invalid-amount)

        (try! (stx-transfer? amount caller (as-contract tx-sender)))

        (map-set farms caller
            (merge farm-data {
                staked-amount: (+ (get staked-amount farm-data) amount)
            })
        )
        (ok true)
    )
)

;; Withdraw stake (deactivates farm)
(define-public (withdraw-stake)
    (let
        (
            (caller tx-sender)
            (farm-data (unwrap! (map-get? farms caller) err-not-found))
            (stake-amount (get staked-amount farm-data))
        )
        (asserts! (> stake-amount u0) err-invalid-amount)

        ;; Transfer stake back
        (try! (as-contract (stx-transfer? stake-amount tx-sender caller)))

        ;; Deactivate farm
        (map-set farms caller
            (merge farm-data {
                staked-amount: u0,
                is-active: false
            })
        )
        (ok stake-amount)
    )
)

;; Admin functions

;; Add authorized updater
(define-public (add-authorized-updater (updater principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set authorized-updaters updater true)
        (ok true)
    )
)

;; Remove authorized updater
(define-public (remove-authorized-updater (updater principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-delete authorized-updaters updater)
        (ok true)
    )
)

;; Pause/unpause protocol
(define-public (set-protocol-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set protocol-paused paused)
        (ok true)
    )
)

;; Update minimum stake requirement
(define-public (set-min-stake (new-min uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set min-stake-required new-min)
        (ok true)
    )
)

;; read only functions

;; Get farm data
(define-read-only (get-farm-data (farm principal))
    (map-get? farms farm)
)

;; Get farm score
(define-read-only (get-farm-score (farm principal))
    (match (map-get? farms farm)
        farm-data (ok (get score farm-data))
        err-not-found
    )
)

;; Get farm strategy
(define-read-only (get-farm-strategy (farm principal) (strategy-id uint))
    (map-get? farm-strategies { farm: farm, strategy-id: strategy-id })
)

;; Get farm history for a period
(define-read-only (get-farm-history (farm principal) (period uint))
    (map-get? farm-history { farm: farm, period: period })
)

;; Get token balance
(define-read-only (get-yield-token-balance (account principal))
    (ft-get-balance farm-yield-token account)
)

;; Get total token supply
(define-read-only (get-total-yield-tokens)
    (ft-get-supply farm-yield-token)
)

;; Get protocol stats
(define-read-only (get-protocol-stats)
    {
        total-farms: (var-get total-registered-farms),
        total-updates: (var-get total-scores-updated),
        is-paused: (var-get protocol-paused),
        min-stake: (var-get min-stake-required)
    }
)

;; Check if updater is authorized
(define-read-only (is-authorized-updater (updater principal))
    (default-to false (map-get? authorized-updaters updater))
)

;; Calculate projected score with decay
(define-read-only (get-projected-score (farm principal))
    (match (map-get? farms farm)
        farm-data
        (let
            (
                (blocks-since-update (- stacks-block-height (get last-update-block farm-data)))
            )
            (ok (calculate-decayed-score (get score farm-data) blocks-since-update))
        )
        err-not-found
    )
)

;; Get current period
(define-read-only (get-current-period)
    (/ stacks-block-height score-period)
)

;; private functions

;; Calculate score decay over time
(define-private (calculate-decayed-score (current-score uint) (blocks-elapsed uint))
    (let
        (
            (decay-periods (/ blocks-elapsed score-period))
            (decay-amount (/ (* current-score (* decay-periods score-decay-rate)) u1000))
        )
        (if (> decay-amount current-score)
            min-score
            (- current-score decay-amount)
        )
    )
)
