;; title: AstroMine
;; version: 1.0.0
;; summary: Space resources and asteroid mining industry speculative derivatives
;; description: A smart contract platform for trading speculative derivatives based on
;; future asteroid mining operations and space resource extraction.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-expired (err u106))
(define-constant err-not-expired (err u107))
(define-constant err-invalid-price (err u108))

;; Asteroid resource types
(define-constant resource-platinum u1)
(define-constant resource-gold u2)
(define-constant resource-rare-earth u3)
(define-constant resource-water-ice u4)
(define-constant resource-iron u5)

;; data vars
;;
(define-data-var contract-paused bool false)
(define-data-var next-derivative-id uint u1)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% (in basis points: 250/10000)

;; data maps
;;

;; Derivative contracts for asteroid mining futures
(define-map derivatives
  { derivative-id: uint }
  {
    creator: principal,
    resource-type: uint,
    quantity: uint,
    strike-price: uint,
    expiry-block: uint,
    settled: bool,
    settlement-price: uint
  }
)

;; User positions in derivatives
(define-map positions
  { user: principal, derivative-id: uint }
  {
    long-position: uint,  ;; units held in long position
    short-position: uint  ;; units held in short position
  }
)

;; User balances (STX locked in contracts)
(define-map user-balances
  { user: principal }
  { balance: uint }
)

;; Oracle prices for resources (price per unit in micro-STX)
(define-map resource-prices
  { resource-type: uint }
  { price: uint, last-updated: uint }
)

;; Authorized oracles
(define-map oracles
  { oracle: principal }
  { authorized: bool }
)

;; public functions
;;

;; Initialize contract owner as first oracle
(map-set oracles { oracle: contract-owner } { authorized: true })

;; Admin function to add/remove oracles
(define-public (set-oracle (oracle principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set oracles { oracle: oracle } { authorized: authorized }))
  )
)

;; Admin function to pause/unpause contract
(define-public (set-contract-paused (paused bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set contract-paused paused))
  )
)

;; Admin function to set platform fee
(define-public (set-platform-fee (fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set platform-fee-percentage fee-percentage))
  )
)

;; Oracle function to update resource prices
(define-public (update-resource-price (resource-type uint) (price uint))
  (let
    (
      (oracle-data (default-to { authorized: false }
        (map-get? oracles { oracle: tx-sender })))
    )
    (asserts! (get authorized oracle-data) err-unauthorized)
    (asserts! (> price u0) err-invalid-price)
    (ok (map-set resource-prices
      { resource-type: resource-type }
      { price: price, last-updated: stacks-block-height }
    ))
  )
)

;; Create a new derivative contract
(define-public (create-derivative
  (resource-type uint)
  (quantity uint)
  (strike-price uint)
  (expiry-block uint))
  (let
    (
      (derivative-id (var-get next-derivative-id))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (> quantity u0) err-invalid-amount)
    (asserts! (> strike-price u0) err-invalid-price)
    (asserts! (> expiry-block stacks-block-height) err-invalid-amount)

    (map-set derivatives
      { derivative-id: derivative-id }
      {
        creator: tx-sender,
        resource-type: resource-type,
        quantity: quantity,
        strike-price: strike-price,
        expiry-block: expiry-block,
        settled: false,
        settlement-price: u0
      }
    )

    (var-set next-derivative-id (+ derivative-id u1))
    (ok derivative-id)
  )
)

;; Deposit STX into user balance
(define-public (deposit (amount uint))
  (let
    (
      (current-balance (default-to { balance: u0 }
        (map-get? user-balances { user: tx-sender })))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

    (ok (map-set user-balances
      { user: tx-sender }
      { balance: (+ (get balance current-balance) amount) }
    ))
  )
)

;; Withdraw STX from user balance
(define-public (withdraw (amount uint))
  (let
    (
      (current-balance (default-to { balance: u0 }
        (map-get? user-balances { user: tx-sender })))
      (recipient tx-sender)
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (>= (get balance current-balance) amount) err-insufficient-balance)

    (try! (as-contract (stx-transfer? amount tx-sender recipient)))

    (ok (map-set user-balances
      { user: recipient }
      { balance: (- (get balance current-balance) amount) }
    ))
  )
)

;; Take a long position in a derivative
(define-public (take-long-position (derivative-id uint) (units uint))
  (let
    (
      (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
      (current-position (default-to { long-position: u0, short-position: u0 }
        (map-get? positions { user: tx-sender, derivative-id: derivative-id })))
      (cost (* units (get strike-price derivative)))
      (user-balance (default-to { balance: u0 }
        (map-get? user-balances { user: tx-sender })))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (not (get settled derivative)) err-already-exists)
    (asserts! (< stacks-block-height (get expiry-block derivative)) err-expired)
    (asserts! (> units u0) err-invalid-amount)
    (asserts! (>= (get balance user-balance) cost) err-insufficient-balance)

    ;; Deduct cost from user balance
    (map-set user-balances
      { user: tx-sender }
      { balance: (- (get balance user-balance) cost) })

    ;; Update position
    (ok (map-set positions
      { user: tx-sender, derivative-id: derivative-id }
      {
        long-position: (+ (get long-position current-position) units),
        short-position: (get short-position current-position)
      }
    ))
  )
)

;; Take a short position in a derivative
(define-public (take-short-position (derivative-id uint) (units uint))
  (let
    (
      (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
      (current-position (default-to { long-position: u0, short-position: u0 }
        (map-get? positions { user: tx-sender, derivative-id: derivative-id })))
      (collateral (* units (get strike-price derivative)))
      (user-balance (default-to { balance: u0 }
        (map-get? user-balances { user: tx-sender })))
    )
    (asserts! (not (var-get contract-paused)) err-unauthorized)
    (asserts! (not (get settled derivative)) err-already-exists)
    (asserts! (< stacks-block-height (get expiry-block derivative)) err-expired)
    (asserts! (> units u0) err-invalid-amount)
    (asserts! (>= (get balance user-balance) collateral) err-insufficient-balance)

    ;; Lock collateral
    (map-set user-balances
      { user: tx-sender }
      { balance: (- (get balance user-balance) collateral) })

    ;; Update position
    (ok (map-set positions
      { user: tx-sender, derivative-id: derivative-id }
      {
        long-position: (get long-position current-position),
        short-position: (+ (get short-position current-position) units)
      }
    ))
  )
)

;; Settle a derivative contract (can be called by anyone after expiry)
(define-public (settle-derivative (derivative-id uint))
  (let
    (
      (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
      (resource-price (unwrap! (map-get? resource-prices
        { resource-type: (get resource-type derivative) }) err-not-found))
    )
    (asserts! (not (get settled derivative)) err-already-exists)
    (asserts! (>= stacks-block-height (get expiry-block derivative)) err-not-expired)

    (ok (map-set derivatives
      { derivative-id: derivative-id }
      (merge derivative {
        settled: true,
        settlement-price: (get price resource-price)
      })
    ))
  )
)

;; Claim settlement for a position
(define-public (claim-settlement (derivative-id uint))
  (let
    (
      (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
      (position (unwrap! (map-get? positions
        { user: tx-sender, derivative-id: derivative-id }) err-not-found))
      (user-balance (default-to { balance: u0 }
        (map-get? user-balances { user: tx-sender })))
      (settlement-price (get settlement-price derivative))
      (strike-price (get strike-price derivative))
      (long-units (get long-position position))
      (short-units (get short-position position))
    )
    (asserts! (get settled derivative) err-not-expired)

    (let
      (
        (long-payout (if (> settlement-price strike-price)
          (* long-units (- settlement-price strike-price))
          u0))
        (short-payout (if (> strike-price settlement-price)
          (* short-units (- strike-price settlement-price))
          u0))
        (collateral-return (* short-units strike-price))
        (total-payout (+ (+ long-payout short-payout) collateral-return))
      )
      ;; Update user balance with payout
      (map-set user-balances
        { user: tx-sender }
        { balance: (+ (get balance user-balance) total-payout) })

      ;; Clear position
      (map-delete positions { user: tx-sender, derivative-id: derivative-id })

      (ok total-payout)
    )
  )
)

;; read only functions
;;

;; Get derivative details
(define-read-only (get-derivative (derivative-id uint))
  (map-get? derivatives { derivative-id: derivative-id })
)

;; Get user position
(define-read-only (get-position (user principal) (derivative-id uint))
  (map-get? positions { user: user, derivative-id: derivative-id })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
  (default-to { balance: u0 } (map-get? user-balances { user: user }))
)

;; Get resource price
(define-read-only (get-resource-price (resource-type uint))
  (map-get? resource-prices { resource-type: resource-type })
)

;; Get contract status
(define-read-only (get-contract-status)
  {
    paused: (var-get contract-paused),
    next-derivative-id: (var-get next-derivative-id),
    platform-fee: (var-get platform-fee-percentage)
  }
)

;; Check if address is authorized oracle
(define-read-only (is-oracle (oracle principal))
  (default-to { authorized: false } (map-get? oracles { oracle: oracle }))
)

;; Calculate potential payout for a position
(define-read-only (calculate-payout
  (derivative-id uint)
  (user principal)
  (hypothetical-settlement-price uint))
  (let
    (
      (derivative (unwrap! (map-get? derivatives { derivative-id: derivative-id }) err-not-found))
      (position (unwrap! (map-get? positions
        { user: user, derivative-id: derivative-id }) err-not-found))
      (strike-price (get strike-price derivative))
      (long-units (get long-position position))
      (short-units (get short-position position))
    )
    (let
      (
        (long-payout (if (> hypothetical-settlement-price strike-price)
          (* long-units (- hypothetical-settlement-price strike-price))
          u0))
        (short-payout (if (> strike-price hypothetical-settlement-price)
          (* short-units (- strike-price hypothetical-settlement-price))
          u0))
        (collateral-return (* short-units strike-price))
      )
      (ok (+ (+ long-payout short-payout) collateral-return))
    )
  )
)

;; private functions
;;
