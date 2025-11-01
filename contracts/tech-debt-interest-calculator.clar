;; tech-debt-interest-calculator
;; Shows compounding regret in pretty charts
;; Tracks technical debt items and calculates their compounding cost over time

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u100)
(define-constant err-not-found u101)
(define-constant err-already-exists u102)
(define-constant err-invalid-amount u103)
(define-constant err-invalid-rate u104)
(define-constant err-already-resolved u105)
(define-constant err-unauthorized u106)

;; Data vars
(define-data-var debt-counter uint u0)
(define-data-var global-interest-rate uint u500) ;; 5% represented as 500 basis points

;; Data maps
(define-map debts
  uint
  {
    owner: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    initial-cost: uint,
    created-at: uint,
    resolved-at: (optional uint),
    custom-rate: (optional uint),
    category: (string-ascii 50)
  }
)

(define-map debt-history
  { debt-id: uint, block: uint }
  {
    accumulated-cost: uint,
    interest-applied: uint
  }
)

(define-map user-debt-list
  principal
  (list 200 uint)
)

;; Read-only functions
(define-read-only (get-debt (debt-id uint))
  (map-get? debts debt-id)
)

(define-read-only (get-global-interest-rate)
  (var-get global-interest-rate)
)

(define-read-only (get-debt-counter)
  (var-get debt-counter)
)

(define-read-only (get-user-debts (user principal))
  (default-to (list) (map-get? user-debt-list user))
)

(define-read-only (calculate-current-cost (debt-id uint))
  (match (map-get? debts debt-id)
    debt-data
    (if (is-some (get resolved-at debt-data))
      (ok (get initial-cost debt-data))
      (let
        (
          (initial-cost (get initial-cost debt-data))
          (created-at (get created-at debt-data))
          (blocks-elapsed (- stacks-block-height created-at))
          (rate (default-to (var-get global-interest-rate) (get custom-rate debt-data)))
          (periods (/ blocks-elapsed u144)) ;; Assuming ~144 blocks per day
        )
        (ok (calculate-compound-interest initial-cost rate periods))
      )
    )
    (err err-not-found)
  )
)

(define-read-only (calculate-compound-interest (principal-amount uint) (rate uint) (periods uint))
  (let ((rate-multiplier (+ u10000 rate)))
    (/ (* principal-amount rate-multiplier) u10000)
  )
)

(define-read-only (get-total-unresolved-debt (user principal))
  (let
    (
      (user-debts (get-user-debts user))
    )
    (ok (fold sum-unresolved-debt user-debts u0))
  )
)

(define-private (sum-unresolved-debt (debt-id uint) (total uint))
  (match (map-get? debts debt-id)
    debt-data
    (if (is-none (get resolved-at debt-data))
      (match (calculate-current-cost debt-id)
        current-cost (+ total current-cost)
        error-val total
      )
      total
    )
    total
  )
)

(define-read-only (get-debt-history (debt-id uint) (block-height-check uint))
  (map-get? debt-history { debt-id: debt-id, block: block-height-check })
)

;; Public functions
(define-public (register-debt (title (string-ascii 100)) 
                              (description (string-ascii 500))
                              (initial-cost uint)
                              (category (string-ascii 50))
                              (custom-rate (optional uint)))
  (let
    (
      (debt-id (+ (var-get debt-counter) u1))
      (user-debts (default-to (list) (map-get? user-debt-list tx-sender)))
    )
    (asserts! (> initial-cost u0) (err err-invalid-amount))
    (asserts! 
      (if (is-some custom-rate)
        (<= (unwrap-panic custom-rate) u10000)
        true
      )
      (err err-invalid-rate)
    )
    (map-set debts debt-id {
      owner: tx-sender,
      title: title,
      description: description,
      initial-cost: initial-cost,
      created-at: stacks-block-height,
      resolved-at: none,
      custom-rate: custom-rate,
      category: category
    })
    (map-set user-debt-list tx-sender (unwrap-panic (as-max-len? (append user-debts debt-id) u200)))
    (var-set debt-counter debt-id)
    (ok debt-id)
  )
)

(define-public (resolve-debt (debt-id uint))
  (match (map-get? debts debt-id)
    debt-data
    (begin
      (asserts! (is-eq (get owner debt-data) tx-sender) (err err-unauthorized))
      (asserts! (is-none (get resolved-at debt-data)) (err err-already-resolved))
      (map-set debts debt-id (merge debt-data { resolved-at: (some stacks-block-height) }))
      (ok true)
    )
    (err err-not-found)
  )
)

(define-public (record-debt-snapshot (debt-id uint))
  (match (map-get? debts debt-id)
    debt-data
    (match (calculate-current-cost debt-id)
      current-cost
      (let
        (
          (interest (- current-cost (get initial-cost debt-data)))
        )
        (map-set debt-history 
          { debt-id: debt-id, block: stacks-block-height }
          { accumulated-cost: current-cost, interest-applied: interest }
        )
        (ok true)
      )
      error-val (err error-val)
    )
    (err err-not-found)
  )
)

(define-public (update-global-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (asserts! (<= new-rate u10000) (err err-invalid-rate))
    (var-set global-interest-rate new-rate)
    (ok true)
  )
)

(define-public (update-debt-details (debt-id uint)
                                    (title (string-ascii 100))
                                    (description (string-ascii 500)))
  (match (map-get? debts debt-id)
    debt-data
    (begin
      (asserts! (is-eq (get owner debt-data) tx-sender) (err err-unauthorized))
      (map-set debts debt-id (merge debt-data { 
        title: title,
        description: description
      }))
      (ok true)
    )
    (err err-not-found)
  )
)


