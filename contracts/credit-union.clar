;; Community Credit Union Smart Contract
;; A decentralized credit union for savings, loans, and dividend distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-already-member (err u101))
(define-constant err-not-member (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-loan-exists (err u105))
(define-constant err-no-active-loan (err u106))
(define-constant err-insufficient-treasury (err u107))
(define-constant err-loan-not-approved (err u108))
(define-constant err-minimum-balance (err u109))
(define-constant err-invalid-rate (err u110))
(define-constant err-no-dividend-pending (err u111))
(define-constant err-loan-exceeds-limit (err u112))
(define-constant err-repayment-exceeds-balance (err u113))

(define-constant minimum-savings-balance u1000000) ;; 1 STX minimum
(define-constant max-loan-to-savings-ratio u300) ;; 300% of savings

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var total-treasury uint u0)
(define-data-var total-loans-issued uint u0)
(define-data-var total-dividends-paid uint u0)
(define-data-var current-interest-rate uint u500) ;; 5.00% (basis points)
(define-data-var current-dividend-rate uint u200) ;; 2.00% (basis points)
(define-data-var last-dividend-block uint u0)
(define-data-var total-savings-pool uint u0)

;; Data Maps
(define-map members
  principal
  {
    joined-at: uint,
    savings-balance: uint,
    total-deposits: uint,
    total-withdrawals: uint,
    loans-taken: uint,
    dividends-earned: uint,
    is-active: bool
  }
)

(define-map loans
  principal
  {
    loan-id: uint,
    principal-amount: uint,
    outstanding-balance: uint,
    interest-rate: uint,
    total-interest-paid: uint,
    issued-at: uint,
    repayment-count: uint,
    status: (string-ascii 20)
  }
)

(define-map dividend-records
  { member: principal, round: uint }
  {
    amount: uint,
    claimed-at: uint,
    block-height: uint
  }
)

(define-map pending-dividends
  principal
  uint
)

;; Private Functions

(define-private (calculate-interest (principal-amt uint) (rate uint))
  (/ (* principal-amt rate) u10000)
)

(define-private (calculate-total-with-interest (principal-amt uint) (rate uint))
  (+ principal-amt (calculate-interest principal-amt rate))
)

(define-private (is-member (account principal))
  (match (map-get? members account)
    member (get is-active member)
    false
  )
)

(define-private (get-member-savings (account principal))
  (default-to u0
    (get savings-balance (map-get? members account))
  )
)

(define-private (has-active-loan (account principal))
  (match (map-get? loans account)
    loan (is-eq (get status loan) "active")
    false
  )
)

(define-private (update-treasury (amount uint) (operation (string-ascii 10)))
  (begin
    (if (is-eq operation "add")
      (var-set total-treasury (+ (var-get total-treasury) amount))
      (var-set total-treasury (- (var-get total-treasury) amount))
    )
    true
  )
)

(define-private (update-savings-pool (amount uint) (operation (string-ascii 10)))
  (begin
    (if (is-eq operation "add")
      (var-set total-savings-pool (+ (var-get total-savings-pool) amount))
      (var-set total-savings-pool (- (var-get total-savings-pool) amount))
    )
    true
  )
)

;; Read-Only Functions

(define-read-only (get-member-info (account principal))
  (ok (map-get? members account))
)

(define-read-only (get-loan-info (account principal))
  (ok (map-get? loans account))
)

(define-read-only (get-total-treasury)
  (ok (var-get total-treasury))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-current-interest-rate)
  (ok (var-get current-interest-rate))
)

(define-read-only (get-current-dividend-rate)
  (ok (var-get current-dividend-rate))
)

(define-read-only (get-total-savings-pool)
  (ok (var-get total-savings-pool))
)

(define-read-only (calculate-dividend (account principal))
  (let
    (
      (savings (get-member-savings account))
      (rate (var-get current-dividend-rate))
    )
    (ok (calculate-interest savings rate))
  )
)

(define-read-only (get-pending-dividend (account principal))
  (ok (default-to u0 (map-get? pending-dividends account)))
)

(define-read-only (get-max-loan-amount (account principal))
  (let
    (
      (savings (get-member-savings account))
      (max-loan (/ (* savings max-loan-to-savings-ratio) u100))
    )
    (ok max-loan)
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-members: (var-get total-members),
    total-treasury: (var-get total-treasury),
    total-loans-issued: (var-get total-loans-issued),
    total-dividends-paid: (var-get total-dividends-paid),
    total-savings-pool: (var-get total-savings-pool),
    interest-rate: (var-get current-interest-rate),
    dividend-rate: (var-get current-dividend-rate)
  })
)

;; Public Functions

(define-public (join-credit-union)
  (let
    (
      (caller tx-sender)
    )
    (asserts! (not (is-member caller)) err-already-member)
    (map-set members caller {
      joined-at: stacks-block-height,
      savings-balance: u0,
      total-deposits: u0,
      total-withdrawals: u0,
      loans-taken: u0,
      dividends-earned: u0,
      is-active: true
    })
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (deposit-savings (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (current-balance (get savings-balance member-data))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-member caller) err-not-member)
    
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    (map-set members caller
      (merge member-data {
        savings-balance: (+ current-balance amount),
        total-deposits: (+ (get total-deposits member-data) amount)
      })
    )
    
    (update-treasury amount "add")
    (update-savings-pool amount "add")
    
    (ok amount)
  )
)

(define-public (withdraw-savings (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (current-balance (get savings-balance member-data))
      (new-balance (- current-balance amount))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-member caller) err-not-member)
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (asserts! (>= new-balance minimum-savings-balance) err-minimum-balance)
    (asserts! (not (has-active-loan caller)) err-loan-exists)
    
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    
    (map-set members caller
      (merge member-data {
        savings-balance: new-balance,
        total-withdrawals: (+ (get total-withdrawals member-data) amount)
      })
    )
    
    (update-treasury amount "subtract")
    (update-savings-pool amount "subtract")
    
    (ok amount)
  )
)

(define-public (request-loan (amount uint))
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (savings (get savings-balance member-data))
      (max-loan (/ (* savings max-loan-to-savings-ratio) u100))
      (interest-rate (var-get current-interest-rate))
      (total-amount (calculate-total-with-interest amount interest-rate))
      (treasury (var-get total-treasury))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-member caller) err-not-member)
    (asserts! (not (has-active-loan caller)) err-loan-exists)
    (asserts! (<= amount max-loan) err-loan-exceeds-limit)
    (asserts! (>= treasury amount) err-insufficient-treasury)
    
    (try! (as-contract (stx-transfer? amount tx-sender caller)))
    
    (map-set loans caller {
      loan-id: (+ (var-get total-loans-issued) u1),
      principal-amount: amount,
      outstanding-balance: total-amount,
      interest-rate: interest-rate,
      total-interest-paid: u0,
      issued-at: stacks-block-height,
      repayment-count: u0,
      status: "active"
    })
    
    (map-set members caller
      (merge member-data {
        loans-taken: (+ (get loans-taken member-data) u1)
      })
    )
    
    (update-treasury amount "subtract")
    (var-set total-loans-issued (+ (var-get total-loans-issued) u1))
    
    (ok amount)
  )
)

(define-public (repay-loan (amount uint))
  (let
    (
      (caller tx-sender)
      (loan-data (unwrap! (map-get? loans caller) err-no-active-loan))
      (outstanding (get outstanding-balance loan-data))
      (principal-amt (get principal-amount loan-data))
      (new-outstanding (if (>= amount outstanding) u0 (- outstanding amount)))
      (interest-portion (if (> amount principal-amt) (- amount principal-amt) u0))
      (new-status (if (is-eq new-outstanding u0) "paid" "active"))
    )
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (is-eq (get status loan-data) "active") err-no-active-loan)
    (asserts! (<= amount outstanding) err-repayment-exceeds-balance)
    
    (try! (stx-transfer? amount caller (as-contract tx-sender)))
    
    (map-set loans caller
      (merge loan-data {
        outstanding-balance: new-outstanding,
        total-interest-paid: (+ (get total-interest-paid loan-data) interest-portion),
        repayment-count: (+ (get repayment-count loan-data) u1),
        status: new-status
      })
    )
    
    (update-treasury amount "add")
    
    (ok amount)
  )
)

(define-public (distribute-dividends)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (var-set last-dividend-block stacks-block-height)
    (ok true)
  )
)

(define-public (claim-dividend)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (savings (get savings-balance member-data))
      (dividend-amt (calculate-interest savings (var-get current-dividend-rate)))
      (treasury (var-get total-treasury))
    )
    (asserts! (is-member caller) err-not-member)
    (asserts! (> dividend-amt u0) err-no-dividend-pending)
    (asserts! (>= treasury dividend-amt) err-insufficient-treasury)
    
    (try! (as-contract (stx-transfer? dividend-amt tx-sender caller)))
    
    (map-set members caller
      (merge member-data {
        dividends-earned: (+ (get dividends-earned member-data) dividend-amt)
      })
    )
    
    (update-treasury dividend-amt "subtract")
    (var-set total-dividends-paid (+ (var-get total-dividends-paid) dividend-amt))
    
    (ok dividend-amt)
  )
)

(define-public (set-interest-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (<= new-rate u10000) err-invalid-rate)
    (var-set current-interest-rate new-rate)
    (ok new-rate)
  )
)

(define-public (set-dividend-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-not-authorized)
    (asserts! (<= new-rate u10000) err-invalid-rate)
    (var-set current-dividend-rate new-rate)
    (ok new-rate)
  )
)

(define-public (deactivate-membership)
  (let
    (
      (caller tx-sender)
      (member-data (unwrap! (map-get? members caller) err-not-member))
      (balance (get savings-balance member-data))
    )
    (asserts! (is-member caller) err-not-member)
    (asserts! (is-eq balance u0) err-insufficient-balance)
    (asserts! (not (has-active-loan caller)) err-loan-exists)
    
    (map-set members caller
      (merge member-data {
        is-active: false
      })
    )
    
    (ok true)
  )
)

;; title: credit-union
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

