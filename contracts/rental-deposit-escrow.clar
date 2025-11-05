;; Rental Deposit Escrow Contract
;; Manages security deposits, property inspections, damage claims, and dispute resolution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-lease-active (err u105))
(define-constant err-lease-expired (err u106))
(define-constant err-insufficient-funds (err u107))
(define-constant err-claim-pending (err u108))
(define-constant err-already-claimed (err u109))
(define-constant err-dispute-active (err u110))

;; Data Variables
(define-data-var deposit-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var dispute-counter uint u0)
(define-data-var interest-rate uint u5) ;; 5% annual interest

;; Deposit Status
(define-constant status-active u1)
(define-constant status-completed u2)
(define-constant status-disputed u3)
(define-constant status-refunded u4)

;; Data Maps
(define-map deposits
  { deposit-id: uint }
  {
    tenant: principal,
    landlord: principal,
    amount: uint,
    property-address: (string-ascii 256),
    lease-start: uint,
    lease-end: uint,
    status: uint,
    move-in-hash: (optional (buff 32)),
    move-out-hash: (optional (buff 32)),
    interest-accrued: uint
  }
)

(define-map damage-claims
  { claim-id: uint }
  {
    deposit-id: uint,
    landlord: principal,
    amount: uint,
    description: (string-ascii 500),
    evidence-hash: (buff 32),
    timestamp: uint,
    approved: bool,
    disputed: bool
  }
)

(define-map disputes
  { dispute-id: uint }
  {
    claim-id: uint,
    tenant: principal,
    counter-evidence: (buff 32),
    mediator: (optional principal),
    resolved: bool,
    resolution: (optional (string-ascii 500)),
    tenant-favor: (optional bool)
  }
)

(define-map tenant-deposits
  { tenant: principal }
  { deposit-ids: (list 100 uint) }
)

(define-map landlord-properties
  { landlord: principal }
  { deposit-ids: (list 100 uint) }
)

;; Read-only functions
(define-read-only (get-deposit (deposit-id uint))
  (map-get? deposits { deposit-id: deposit-id })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? damage-claims { claim-id: claim-id })
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-tenant-deposits (tenant principal))
  (default-to 
    { deposit-ids: (list) }
    (map-get? tenant-deposits { tenant: tenant })
  )
)

(define-read-only (get-landlord-properties (landlord principal))
  (default-to 
    { deposit-ids: (list) }
    (map-get? landlord-properties { landlord: landlord })
  )
)

(define-read-only (calculate-interest (amount uint) (duration uint))
  (let (
    (annual-interest (/ (* amount (var-get interest-rate)) u100))
    (daily-interest (/ annual-interest u365))
  )
    (* daily-interest duration)
  )
)

;; Public functions
(define-public (create-deposit 
  (landlord principal)
  (amount uint)
  (property-address (string-ascii 256))
  (lease-duration uint)
)
  (let (
    (deposit-id (+ (var-get deposit-counter) u1))
    (lease-end (+ stacks-block-height lease-duration))
  )
    (asserts! (> amount u0) err-invalid-amount)
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set deposits
      { deposit-id: deposit-id }
      {
        tenant: tx-sender,
        landlord: landlord,
        amount: amount,
        property-address: property-address,
        lease-start: stacks-block-height,
        lease-end: lease-end,
        status: status-active,
        move-in-hash: none,
        move-out-hash: none,
        interest-accrued: u0
      }
    )
    
    (var-set deposit-counter deposit-id)
    (ok deposit-id)
  )
)

(define-public (record-move-in-inspection (deposit-id uint) (inspection-hash (buff 32)))
  (let (
    (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get tenant deposit)) (is-eq tx-sender (get landlord deposit))) err-unauthorized)
    (map-set deposits
      { deposit-id: deposit-id }
      (merge deposit { move-in-hash: (some inspection-hash) })
    )
    (ok true)
  )
)

(define-public (record-move-out-inspection (deposit-id uint) (inspection-hash (buff 32)))
  (let (
    (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) err-not-found))
  )
    (asserts! (or (is-eq tx-sender (get tenant deposit)) (is-eq tx-sender (get landlord deposit))) err-unauthorized)
    (asserts! (>= stacks-block-height (get lease-end deposit)) err-lease-active)
    (map-set deposits
      { deposit-id: deposit-id }
      (merge deposit { move-out-hash: (some inspection-hash) })
    )
    (ok true)
  )
)

(define-public (submit-damage-claim
  (deposit-id uint)
  (claim-amount uint)
  (description (string-ascii 500))
  (evidence-hash (buff 32))
)
  (let (
    (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) err-not-found))
    (claim-id (+ (var-get claim-counter) u1))
  )
    (asserts! (is-eq tx-sender (get landlord deposit)) err-unauthorized)
    (asserts! (>= stacks-block-height (get lease-end deposit)) err-lease-active)
    (asserts! (<= claim-amount (get amount deposit)) err-invalid-amount)
    
    (map-set damage-claims
      { claim-id: claim-id }
      {
        deposit-id: deposit-id,
        landlord: tx-sender,
        amount: claim-amount,
        description: description,
        evidence-hash: evidence-hash,
        timestamp: stacks-block-height,
        approved: false,
        disputed: false
      }
    )
    
    (var-set claim-counter claim-id)
    (ok claim-id)
  )
)

(define-public (dispute-claim (claim-id uint) (counter-evidence (buff 32)))
  (let (
    (claim (unwrap! (map-get? damage-claims { claim-id: claim-id }) err-not-found))
    (deposit (unwrap! (map-get? deposits { deposit-id: (get deposit-id claim) }) err-not-found))
    (dispute-id (+ (var-get dispute-counter) u1))
  )
    (asserts! (is-eq tx-sender (get tenant deposit)) err-unauthorized)
    (asserts! (not (get disputed claim)) err-already-claimed)
    
    (map-set damage-claims
      { claim-id: claim-id }
      (merge claim { disputed: true })
    )
    
    (map-set disputes
      { dispute-id: dispute-id }
      {
        claim-id: claim-id,
        tenant: tx-sender,
        counter-evidence: counter-evidence,
        mediator: none,
        resolved: false,
        resolution: none,
        tenant-favor: none
      }
    )
    
    (map-set deposits
      { deposit-id: (get deposit-id claim) }
      (merge deposit { status: status-disputed })
    )
    
    (var-set dispute-counter dispute-id)
    (ok dispute-id)
  )
)

(define-public (resolve-dispute 
  (dispute-id uint) 
  (tenant-favor bool) 
  (resolution (string-ascii 500))
)
  (let (
    (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) err-not-found))
    (claim (unwrap! (map-get? damage-claims { claim-id: (get claim-id dispute) }) err-not-found))
    (deposit (unwrap! (map-get? deposits { deposit-id: (get deposit-id claim) }) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get resolved dispute)) err-already-claimed)
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute { 
        resolved: true, 
        resolution: (some resolution),
        tenant-favor: (some tenant-favor),
        mediator: (some tx-sender)
      })
    )
    
    (map-set damage-claims
      { claim-id: (get claim-id dispute) }
      (merge claim { approved: (not tenant-favor) })
    )
    
    (ok true)
  )
)

(define-public (process-refund (deposit-id uint))
  (let (
    (deposit (unwrap! (map-get? deposits { deposit-id: deposit-id }) err-not-found))
    (duration (- stacks-block-height (get lease-start deposit)))
    (interest (calculate-interest (get amount deposit) duration))
    (total-amount (+ (get amount deposit) interest))
  )
    (asserts! (is-eq tx-sender (get tenant deposit)) err-unauthorized)
    (asserts! (>= stacks-block-height (get lease-end deposit)) err-lease-active)
    (asserts! (is-eq (get status deposit) status-active) err-already-claimed)
    
    (try! (as-contract (stx-transfer? total-amount tx-sender (get tenant deposit))))
    
    (map-set deposits
      { deposit-id: deposit-id }
      (merge deposit { 
        status: status-refunded,
        interest-accrued: interest
      })
    )
    
    (ok total-amount)
  )
)

(define-public (approve-and-pay-claim (claim-id uint))
  (let (
    (claim (unwrap! (map-get? damage-claims { claim-id: claim-id }) err-not-found))
    (deposit (unwrap! (map-get? deposits { deposit-id: (get deposit-id claim) }) err-not-found))
    (remaining (- (get amount deposit) (get amount claim)))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get disputed claim)) err-dispute-active)
    (asserts! (not (get approved claim)) err-already-claimed)
    
    (try! (as-contract (stx-transfer? (get amount claim) tx-sender (get landlord deposit))))
    
    (if (> remaining u0)
      (try! (as-contract (stx-transfer? remaining tx-sender (get tenant deposit))))
      true
    )
    
    (map-set damage-claims
      { claim-id: claim-id }
      (merge claim { approved: true })
    )
    
    (map-set deposits
      { deposit-id: (get deposit-id claim) }
      (merge deposit { status: status-completed })
    )
    
    (ok true)
  )
)

(define-public (set-interest-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set interest-rate new-rate)
    (ok true)
  )
)

;; title: rental-deposit-escrow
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

