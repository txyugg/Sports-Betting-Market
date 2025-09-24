(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-event-not-found (err u101))
(define-constant err-event-inactive (err u102))
(define-constant err-event-ended (err u103))
(define-constant err-invalid-outcome (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-already-claimed (err u106))
(define-constant err-no-winning-bets (err u107))
(define-constant err-event-not-resolved (err u108))
(define-constant err-oracle-unauthorized (err u109))

(define-data-var next-event-id uint u1)
(define-data-var oracle-address principal tx-sender)

(define-map events
  { event-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    creator: principal,
    outcomes: (list 10 (string-ascii 50)),
    start-block: uint,
    end-block: uint,
    status: (string-ascii 20),
    winning-outcome: (optional uint),
    total-pool: uint,
    house-fee: uint
  }
)

(define-map bets
  { event-id: uint, better: principal }
  {
    outcome: uint,
    amount: uint,
    claimed: bool
  }
)

(define-map event-outcome-pools
  { event-id: uint, outcome: uint }
  { total-amount: uint, bettors-count: uint }
)

(define-map user-event-participation
  { user: principal, event-id: uint }
  { participated: bool }
)

(define-public (set-oracle (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (var-set oracle-address new-oracle)
    (ok true)
  )
)

(define-public (create-event 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (outcomes (list 10 (string-ascii 50)))
  (duration-blocks uint)
  (house-fee uint)
)
  (let
    (
      (event-id (var-get next-event-id))
      (start-block block-height)
      (end-block (+ block-height duration-blocks))
    )
    (asserts! (> duration-blocks u0) err-invalid-outcome)
    (asserts! (<= house-fee u1000) err-invalid-outcome)
    (asserts! (> (len outcomes) u1) err-invalid-outcome)
    
    (map-set events
      { event-id: event-id }
      {
        title: title,
        description: description,
        creator: tx-sender,
        outcomes: outcomes,
        start-block: start-block,
        end-block: end-block,
        status: "active",
        winning-outcome: none,
        total-pool: u0,
        house-fee: house-fee
      }
    )
    
    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

(define-public (place-bet (event-id uint) (outcome uint) (amount uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
      (current-bet (map-get? bets { event-id: event-id, better: tx-sender }))
      (outcome-pool (default-to { total-amount: u0, bettors-count: u0 }
        (map-get? event-outcome-pools { event-id: event-id, outcome: outcome })))
    )
    (asserts! (is-eq (get status event-data) "active") err-event-inactive)
    (asserts! (< block-height (get end-block event-data)) err-event-ended)
    (asserts! (< outcome (len (get outcomes event-data))) err-invalid-outcome)
    (asserts! (> amount u0) err-insufficient-funds)
    (asserts! (is-none current-bet) err-invalid-outcome)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set bets
      { event-id: event-id, better: tx-sender }
      {
        outcome: outcome,
        amount: amount,
        claimed: false
      }
    )
    
    (map-set event-outcome-pools
      { event-id: event-id, outcome: outcome }
      {
        total-amount: (+ (get total-amount outcome-pool) amount),
        bettors-count: (+ (get bettors-count outcome-pool) u1)
      }
    )
    
    (map-set user-event-participation
      { user: tx-sender, event-id: event-id }
      { participated: true }
    )
    
    (map-set events
      { event-id: event-id }
      (merge event-data { total-pool: (+ (get total-pool event-data) amount) })
    )
    
    (ok true)
  )
)

(define-public (resolve-event (event-id uint) (winning-outcome uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
    )
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-oracle-unauthorized)
    (asserts! (is-eq (get status event-data) "active") err-event-inactive)
    (asserts! (>= block-height (get end-block event-data)) err-event-ended)
    (asserts! (< winning-outcome (len (get outcomes event-data))) err-invalid-outcome)
    
    (map-set events
      { event-id: event-id }
      (merge event-data 
        {
          status: "resolved",
          winning-outcome: (some winning-outcome)
        }
      )
    )
    
    (ok true)
  )
)

(define-public (claim-winnings (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
      (user-bet (unwrap! (map-get? bets { event-id: event-id, better: tx-sender }) err-no-winning-bets))
      (winning-outcome (unwrap! (get winning-outcome event-data) err-event-not-resolved))
      (winning-pool (unwrap! (map-get? event-outcome-pools 
        { event-id: event-id, outcome: winning-outcome }) err-no-winning-bets))
    )
    (asserts! (is-eq (get status event-data) "resolved") err-event-not-resolved)
    (asserts! (is-eq (get outcome user-bet) winning-outcome) err-no-winning-bets)
    (asserts! (is-eq (get claimed user-bet) false) err-already-claimed)
    
    (let
      (
        (total-pool (get total-pool event-data))
        (house-fee-amount (/ (* total-pool (get house-fee event-data)) u10000))
        (prize-pool (- total-pool house-fee-amount))
        (user-share (/ (* prize-pool (get amount user-bet)) (get total-amount winning-pool)))
      )
      (asserts! (> user-share u0) err-no-winning-bets)
      
      (try! (as-contract (stx-transfer? user-share tx-sender tx-sender)))
      
      (map-set bets
        { event-id: event-id, better: tx-sender }
        (merge user-bet { claimed: true })
      )
      
      (ok user-share)
    )
  )
)

(define-public (cancel-event (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
    )
    (asserts! (is-eq tx-sender (get creator event-data)) err-unauthorized)
    (asserts! (is-eq (get status event-data) "active") err-event-inactive)
    (asserts! (< block-height (get end-block event-data)) err-event-ended)
    
    (map-set events
      { event-id: event-id }
      (merge event-data { status: "cancelled" })
    )
    
    (ok true)
  )
)

(define-public (refund-bet (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
      (user-bet (unwrap! (map-get? bets { event-id: event-id, better: tx-sender }) err-no-winning-bets))
    )
    (asserts! (is-eq (get status event-data) "cancelled") err-event-inactive)
    (asserts! (is-eq (get claimed user-bet) false) err-already-claimed)
    
    (try! (as-contract (stx-transfer? (get amount user-bet) tx-sender tx-sender)))
    
    (map-set bets
      { event-id: event-id, better: tx-sender }
      (merge user-bet { claimed: true })
    )
    
    (ok (get amount user-bet))
  )
)

(define-public (withdraw-house-fees (event-id uint))
  (let
    (
      (event-data (unwrap! (map-get? events { event-id: event-id }) err-event-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-unauthorized)
    (asserts! (is-eq (get status event-data) "resolved") err-event-not-resolved)
    
    (let
      (
        (total-pool (get total-pool event-data))
        (house-fee-amount (/ (* total-pool (get house-fee event-data)) u10000))
      )
      (asserts! (> house-fee-amount u0) err-insufficient-funds)
      
      (try! (as-contract (stx-transfer? house-fee-amount tx-sender contract-owner)))
      
      (ok house-fee-amount)
    )
  )
)

(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id })
)

(define-read-only (get-user-bet (event-id uint) (user principal))
  (map-get? bets { event-id: event-id, better: user })
)

(define-read-only (get-outcome-pool (event-id uint) (outcome uint))
  (map-get? event-outcome-pools { event-id: event-id, outcome: outcome })
)

(define-read-only (get-next-event-id)
  (var-get next-event-id)
)

(define-read-only (get-oracle)
  (var-get oracle-address)
)

(define-read-only (calculate-potential-winnings (event-id uint) (outcome uint) (bet-amount uint))
  (match (map-get? events { event-id: event-id })
    event-data
      (let
        (
          (outcome-pool (default-to { total-amount: u0, bettors-count: u0 }
            (map-get? event-outcome-pools { event-id: event-id, outcome: outcome })))
          (total-pool (get total-pool event-data))
          (house-fee-amount (/ (* total-pool (get house-fee event-data)) u10000))
          (prize-pool (- total-pool house-fee-amount))
          (current-outcome-total (get total-amount outcome-pool))
          (projected-outcome-total (+ current-outcome-total bet-amount))
          (projected-total-pool (+ total-pool bet-amount))
          (projected-prize-pool (- projected-total-pool 
            (/ (* projected-total-pool (get house-fee event-data)) u10000)))
        )
        (if (> projected-outcome-total u0)
          (ok (/ (* projected-prize-pool bet-amount) projected-outcome-total))
          (ok u0)
        )
      )
    (err err-event-not-found)
  )
)
