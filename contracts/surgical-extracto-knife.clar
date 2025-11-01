;; surgical-extracto-knife
;; Cuts features free from monolith amber
;; Enables systematic feature extraction from monolithic systems

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only u200)
(define-constant err-not-found u201)
(define-constant err-already-exists u202)
(define-constant err-unauthorized u203)
(define-constant err-invalid-status u204)
(define-constant err-has-dependencies u205)
(define-constant err-extraction-in-progress u206)
(define-constant err-invalid-risk-level u207)

;; Feature extraction statuses
(define-constant status-planned u1)
(define-constant status-in-progress u2)
(define-constant status-testing u3)
(define-constant status-completed u4)
(define-constant status-rolled-back u5)

;; Risk levels
(define-constant risk-low u1)
(define-constant risk-medium u2)
(define-constant risk-high u3)
(define-constant risk-critical u4)

;; Data vars
(define-data-var feature-counter uint u0)
(define-data-var milestone-counter uint u0)

;; Data maps
(define-map features
  uint
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 500),
    status: uint,
    risk-level: uint,
    created-at: uint,
    started-at: (optional uint),
    completed-at: (optional uint),
    estimated-effort: uint,
    actual-effort: (optional uint)
  }
)

(define-map feature-dependencies
  { feature-id: uint, dependency-id: uint }
  { is-blocking: bool }
)

(define-map extraction-milestones
  uint
  {
    feature-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    completed: bool,
    completed-at: (optional uint),
    order: uint
  }
)

(define-map feature-milestones
  uint
  (list 50 uint)
)

(define-map user-feature-list
  principal
  (list 100 uint)
)

(define-map rollback-data
  uint
  {
    rolled-back-at: uint,
    reason: (string-ascii 300),
    rolled-back-by: principal
  }
)

;; Read-only functions
(define-read-only (get-feature (feature-id uint))
  (map-get? features feature-id)
)

(define-read-only (get-feature-counter)
  (var-get feature-counter)
)

(define-read-only (get-user-features (user principal))
  (default-to (list) (map-get? user-feature-list user))
)

(define-read-only (get-dependency (feature-id uint) (dependency-id uint))
  (map-get? feature-dependencies { feature-id: feature-id, dependency-id: dependency-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? extraction-milestones milestone-id)
)

(define-read-only (get-feature-milestones (feature-id uint))
  (default-to (list) (map-get? feature-milestones feature-id))
)

(define-read-only (get-rollback-data (feature-id uint))
  (map-get? rollback-data feature-id)
)

(define-read-only (calculate-progress (feature-id uint))
  (let
    (
      (milestones (get-feature-milestones feature-id))
      (total-milestones (len milestones))
    )
    (if (is-eq total-milestones u0)
      (ok u0)
      (ok (/ (* (count-completed-milestones milestones) u100) total-milestones))
    )
  )
)

(define-private (count-completed-milestones (milestones (list 50 uint)))
  (fold check-milestone-completion milestones u0)
)

(define-private (check-milestone-completion (milestone-id uint) (count uint))
  (match (map-get? extraction-milestones milestone-id)
    milestone-data
    (if (get completed milestone-data)
      (+ count u1)
      count
    )
    count
  )
)

;; Public functions
(define-public (register-feature (name (string-ascii 100))
                                 (description (string-ascii 500))
                                 (risk-level uint)
                                 (estimated-effort uint))
  (let
    (
      (feature-id (+ (var-get feature-counter) u1))
      (user-features (default-to (list) (map-get? user-feature-list tx-sender)))
    )
    (asserts! (<= risk-level risk-critical) (err err-invalid-risk-level))
    (asserts! (>= risk-level risk-low) (err err-invalid-risk-level))
    (map-set features feature-id {
      owner: tx-sender,
      name: name,
      description: description,
      status: status-planned,
      risk-level: risk-level,
      created-at: stacks-block-height,
      started-at: none,
      completed-at: none,
      estimated-effort: estimated-effort,
      actual-effort: none
    })
    (map-set user-feature-list tx-sender (unwrap-panic (as-max-len? (append user-features feature-id) u100)))
    (var-set feature-counter feature-id)
    (ok feature-id)
  )
)

(define-public (add-dependency (feature-id uint) (dependency-id uint) (is-blocking bool))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (asserts! (is-some (map-get? features dependency-id)) (err err-not-found))
      (map-set feature-dependencies 
        { feature-id: feature-id, dependency-id: dependency-id }
        { is-blocking: is-blocking }
      )
      (ok true)
    )
    (err err-not-found)
  )
)

(define-public (create-milestone (feature-id uint)
                                 (title (string-ascii 100))
                                 (description (string-ascii 300))
                                 (order uint))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (let
        (
          (milestone-id (+ (var-get milestone-counter) u1))
          (current-milestones (default-to (list) (map-get? feature-milestones feature-id)))
        )
        (map-set extraction-milestones milestone-id {
          feature-id: feature-id,
          title: title,
          description: description,
          completed: false,
          completed-at: none,
          order: order
        })
        (map-set feature-milestones feature-id 
          (unwrap-panic (as-max-len? (append current-milestones milestone-id) u50))
        )
        (var-set milestone-counter milestone-id)
        (ok milestone-id)
      )
    )
    (err err-not-found)
  )
)

(define-public (start-extraction (feature-id uint))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (asserts! (is-eq (get status feature-data) status-planned) (err err-invalid-status))
      (map-set features feature-id (merge feature-data {
        status: status-in-progress,
        started-at: (some stacks-block-height)
      }))
      (ok true)
    )
    (err err-not-found)
  )
)

(define-public (complete-milestone (milestone-id uint))
  (match (map-get? extraction-milestones milestone-id)
    milestone-data
    (match (map-get? features (get feature-id milestone-data))
      feature-data
      (begin
        (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
        (asserts! (not (get completed milestone-data)) (err err-invalid-status))
        (map-set extraction-milestones milestone-id (merge milestone-data {
          completed: true,
          completed-at: (some stacks-block-height)
        }))
        (ok true)
      )
      (err err-not-found)
    )
    (err err-not-found)
  )
)

(define-public (update-status (feature-id uint) (new-status uint))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (asserts! (and (>= new-status status-planned) (<= new-status status-rolled-back)) (err err-invalid-status))
      (map-set features feature-id (merge feature-data { status: new-status }))
      (ok true)
    )
    (err err-not-found)
  )
)

(define-public (complete-extraction (feature-id uint) (actual-effort uint))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (asserts! (is-eq (get status feature-data) status-testing) (err err-invalid-status))
      (map-set features feature-id (merge feature-data {
        status: status-completed,
        completed-at: (some stacks-block-height),
        actual-effort: (some actual-effort)
      }))
      (ok true)
    )
    (err err-not-found)
  )
)

(define-public (rollback-extraction (feature-id uint) (reason (string-ascii 300)))
  (match (map-get? features feature-id)
    feature-data
    (begin
      (asserts! (is-eq (get owner feature-data) tx-sender) (err err-unauthorized))
      (asserts! (or 
        (is-eq (get status feature-data) status-in-progress)
        (is-eq (get status feature-data) status-testing)
      ) (err err-invalid-status))
      (map-set features feature-id (merge feature-data {
        status: status-rolled-back
      }))
      (map-set rollback-data feature-id {
        rolled-back-at: stacks-block-height,
        reason: reason,
        rolled-back-by: tx-sender
      })
      (ok true)
    )
    (err err-not-found)
  )
)

;; title: surgical-extracto-knife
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

