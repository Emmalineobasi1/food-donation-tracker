;; Food Donation Tracking System
;; A blockchain solution for tracking food waste reduction and ensuring transparent distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-expired (err u105))
(define-constant err-invalid-params (err u106))
(define-constant err-center-inactive (err u107))
(define-constant err-invalid-transition (err u108))

;; Status constants
(define-constant status-pending u1)
(define-constant status-accepted u2)
(define-constant status-in-transit u3)
(define-constant status-delivered u4)
(define-constant status-cancelled u5)

;; Reward multipliers per kg of food saved
(define-constant reward-per-kg u10)

;; Data Variables
(define-data-var donation-nonce uint u0)
(define-data-var total-weight-saved uint u0)
(define-data-var total-donations-count uint u0)
(define-data-var total-meals-provided uint u0)
(define-data-var active-centers-count uint u0)

;; Data Maps

;; Donation records with comprehensive tracking
(define-map donations
  { donation-id: uint }
  {
    donor: principal,
    food-category: (string-ascii 50),
    weight-kg: uint,
    calories: uint,
    protein-grams: uint,
    expiration-block: uint,
    donation-block: uint,
    status: uint,
    distribution-center: (optional principal),
    recipient-info: (optional (string-ascii 100)),
    delivery-block: (optional uint),
    notes: (string-ascii 200)
  }
)

;; Distribution center authorization and statistics
(define-map distribution-centers
  { center: principal }
  {
    active: bool,
    registered-block: uint,
    total-received: uint,
    total-delivered: uint,
    name: (string-ascii 100),
    location: (string-ascii 100)
  }
)

;; Donor tracking and rewards
(define-map donors
  { donor: principal }
  {
    total-donations: uint,
    total-weight-donated: uint,
    reward-points: uint,
    first-donation-block: uint,
    last-donation-block: uint
  }
)

;; Track donation assignments to centers
(define-map center-assignments
  { center: principal, donation-id: uint }
  { assigned-block: uint, accepted: bool }
)

;; Monthly statistics per center
(define-map center-monthly-stats
  { center: principal, month: uint, year: uint }
  { donations-processed: uint, weight-processed: uint }
)

;; Read-only functions

(define-read-only (get-donation (donation-id uint))
  (map-get? donations { donation-id: donation-id })
)

(define-read-only (get-distribution-center (center principal))
  (map-get? distribution-centers { center: center })
)

(define-read-only (get-donor-info (donor principal))
  (map-get? donors { donor: donor })
)

(define-read-only (get-total-weight-saved)
  (ok (var-get total-weight-saved))
)

(define-read-only (get-total-donations)
  (ok (var-get total-donations-count))
)

(define-read-only (get-total-meals-provided)
  (ok (var-get total-meals-provided))
)

(define-read-only (get-active-centers-count)
  (ok (var-get active-centers-count))
)

(define-read-only (is-center-authorized (center principal))
  (match (map-get? distribution-centers { center: center })
    center-data (ok (get active center-data))
    (ok false)
  )
)

(define-read-only (get-center-assignment (center principal) (donation-id uint))
  (map-get? center-assignments { center: center, donation-id: donation-id })
)

(define-read-only (calculate-donor-rewards (weight-kg uint))
  (ok (* weight-kg reward-per-kg))
)

(define-read-only (get-donation-status-name (status-code uint))
  (if (is-eq status-code status-pending)
    (ok "pending")
    (if (is-eq status-code status-accepted)
      (ok "accepted")
      (if (is-eq status-code status-in-transit)
        (ok "in-transit")
        (if (is-eq status-code status-delivered)
          (ok "delivered")
          (if (is-eq status-code status-cancelled)
            (ok "cancelled")
            err-invalid-status
          )
        )
      )
    )
  )
)

(define-read-only (estimate-meals-from-calories (calories uint))
  (ok (/ calories u600))
)

;; Public functions

;; Register a new food donation
(define-public (register-donation
    (food-category (string-ascii 50))
    (weight-kg uint)
    (calories uint)
    (protein-grams uint)
    (expiration-block uint)
    (notes (string-ascii 200))
  )
  (let
    (
      (donation-id (+ (var-get donation-nonce) u1))
      (reward-points (* weight-kg reward-per-kg))
    )
    (asserts! (> weight-kg u0) err-invalid-params)
    (asserts! (> expiration-block stacks-block-height) err-expired)
    
    ;; Create donation record
    (map-set donations
      { donation-id: donation-id }
      {
        donor: tx-sender,
        food-category: food-category,
        weight-kg: weight-kg,
        calories: calories,
        protein-grams: protein-grams,
        expiration-block: expiration-block,
        donation-block: stacks-block-height,
        status: status-pending,
        distribution-center: none,
        recipient-info: none,
        delivery-block: none,
        notes: notes
      }
    )
    
    ;; Update or create donor record
    (match (map-get? donors { donor: tx-sender })
      donor-data
        (map-set donors
          { donor: tx-sender }
          {
            total-donations: (+ (get total-donations donor-data) u1),
            total-weight-donated: (+ (get total-weight-donated donor-data) weight-kg),
            reward-points: (+ (get reward-points donor-data) reward-points),
            first-donation-block: (get first-donation-block donor-data),
            last-donation-block: stacks-block-height
          }
        )
      (map-set donors
        { donor: tx-sender }
        {
          total-donations: u1,
          total-weight-donated: weight-kg,
          reward-points: reward-points,
          first-donation-block: stacks-block-height,
          last-donation-block: stacks-block-height
        }
      )
    )
    
    ;; Update global statistics
    (var-set donation-nonce donation-id)
    (var-set total-donations-count (+ (var-get total-donations-count) u1))
    
    (ok donation-id)
  )
)

;; Authorize a distribution center
(define-public (authorize-center
    (center principal)
    (name (string-ascii 100))
    (location (string-ascii 100))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? distribution-centers { center: center })) err-already-exists)
    
    (map-set distribution-centers
      { center: center }
      {
        active: true,
        registered-block: stacks-block-height,
        total-received: u0,
        total-delivered: u0,
        name: name,
        location: location
      }
    )
    
    (var-set active-centers-count (+ (var-get active-centers-count) u1))
    (ok true)
  )
)

;; Deactivate a distribution center
(define-public (deactivate-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? distribution-centers { center: center }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active center-data) err-center-inactive)
    
    (map-set distribution-centers
      { center: center }
      (merge center-data { active: false })
    )
    
    (var-set active-centers-count (- (var-get active-centers-count) u1))
    (ok true)
  )
)

;; Reactivate a distribution center
(define-public (reactivate-center (center principal))
  (let
    (
      (center-data (unwrap! (map-get? distribution-centers { center: center }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get active center-data)) err-invalid-status)
    
    (map-set distribution-centers
      { center: center }
      (merge center-data { active: true })
    )
    
    (var-set active-centers-count (+ (var-get active-centers-count) u1))
    (ok true)
  )
)

;; Assign donation to distribution center
(define-public (assign-to-center (donation-id uint) (center principal))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (center-data (unwrap! (map-get? distribution-centers { center: center }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get active center-data) err-center-inactive)
    (asserts! (is-eq (get status donation) status-pending) err-invalid-status)
    (asserts! (> (get expiration-block donation) stacks-block-height) err-expired)
    
    (map-set donations
      { donation-id: donation-id }
      (merge donation { distribution-center: (some center) })
    )
    
    (map-set center-assignments
      { center: center, donation-id: donation-id }
      { assigned-block: stacks-block-height, accepted: false }
    )
    
    (ok true)
  )
)

;; Distribution center accepts assigned donation
(define-public (accept-donation (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (center-data (unwrap! (map-get? distribution-centers { center: tx-sender }) err-unauthorized))
      (assignment (unwrap! (map-get? center-assignments { center: tx-sender, donation-id: donation-id }) err-not-found))
    )
    (asserts! (get active center-data) err-center-inactive)
    (asserts! (is-eq (get status donation) status-pending) err-invalid-transition)
    (asserts! (is-eq (some tx-sender) (get distribution-center donation)) err-unauthorized)
    (asserts! (> (get expiration-block donation) stacks-block-height) err-expired)
    
    ;; Update donation status
    (map-set donations
      { donation-id: donation-id }
      (merge donation { status: status-accepted })
    )
    
    ;; Update assignment
    (map-set center-assignments
      { center: tx-sender, donation-id: donation-id }
      (merge assignment { accepted: true })
    )
    
    ;; Update center statistics
    (map-set distribution-centers
      { center: tx-sender }
      (merge center-data { total-received: (+ (get total-received center-data) u1) })
    )
    
    (ok true)
  )
)

;; Mark donation as in transit
(define-public (mark-in-transit (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (center-data (unwrap! (map-get? distribution-centers { center: tx-sender }) err-unauthorized))
    )
    (asserts! (get active center-data) err-center-inactive)
    (asserts! (is-eq (get status donation) status-accepted) err-invalid-transition)
    (asserts! (is-eq (some tx-sender) (get distribution-center donation)) err-unauthorized)
    
    (map-set donations
      { donation-id: donation-id }
      (merge donation { status: status-in-transit })
    )
    
    (ok true)
  )
)

;; Complete donation delivery
(define-public (complete-delivery
    (donation-id uint)
    (recipient-info (string-ascii 100))
  )
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
      (center-data (unwrap! (map-get? distribution-centers { center: tx-sender }) err-unauthorized))
      (meals-provided (/ (get calories donation) u600))
    )
    (asserts! (get active center-data) err-center-inactive)
    (asserts! (or 
      (is-eq (get status donation) status-accepted)
      (is-eq (get status donation) status-in-transit)
    ) err-invalid-transition)
    (asserts! (is-eq (some tx-sender) (get distribution-center donation)) err-unauthorized)
    
    ;; Update donation record
    (map-set donations
      { donation-id: donation-id }
      (merge donation {
        status: status-delivered,
        recipient-info: (some recipient-info),
        delivery-block: (some stacks-block-height)
      })
    )
    
    ;; Update center statistics
    (map-set distribution-centers
      { center: tx-sender }
      (merge center-data { total-delivered: (+ (get total-delivered center-data) u1) })
    )
    
    ;; Update global statistics
    (var-set total-weight-saved (+ (var-get total-weight-saved) (get weight-kg donation)))
    (var-set total-meals-provided (+ (var-get total-meals-provided) meals-provided))
    
    (ok true)
  )
)

;; Cancel a donation (only by donor or owner)
(define-public (cancel-donation (donation-id uint))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
    )
    (asserts! (or 
      (is-eq tx-sender (get donor donation))
      (is-eq tx-sender contract-owner)
    ) err-unauthorized)
    (asserts! (not (is-eq (get status donation) status-delivered)) err-invalid-transition)
    
    (map-set donations
      { donation-id: donation-id }
      (merge donation { status: status-cancelled })
    )
    
    (ok true)
  )
)

;; Update donation notes (donor only)
(define-public (update-notes (donation-id uint) (new-notes (string-ascii 200)))
  (let
    (
      (donation (unwrap! (map-get? donations { donation-id: donation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get donor donation)) err-unauthorized)
    
    (map-set donations
      { donation-id: donation-id }
      (merge donation { notes: new-notes })
    )
    
    (ok true)
  )
)

;; Batch query for multiple donations
(define-read-only (get-donations-batch (donation-ids (list 10 uint)))
  (ok (map get-donation donation-ids))
)

;; Get donor leaderboard position by weight
(define-read-only (get-donor-rank (donor principal))
  (match (map-get? donors { donor: donor })
    donor-data (ok (get total-weight-donated donor-data))
    err-not-found
  )
)

;; title: donation-tracker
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

