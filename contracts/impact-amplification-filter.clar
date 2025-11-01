;; Impact Amplification Filter Contract
;; Rephrases updates with 30% more gravitas

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-phrase-not-found (err u101))
(define-constant err-phrase-exists (err u102))
(define-constant err-invalid-gravitas (err u103))
(define-constant err-invalid-phrase-id (err u104))

;; Data Variables
(define-data-var phrase-counter uint u0)
(define-data-var total-amplifications uint u0)
(define-data-var default-gravitas-multiplier uint u30)

;; Data Maps
(define-map phrase-mappings
  uint
  {
    original: (string-ascii 256),
    amplified: (string-ascii 256),
    gravitas-boost: uint,
    usage-count: uint,
    created-at: uint,
    active: bool
  }
)

(define-map user-amplification-history
  { user: principal, phrase-id: uint }
  {
    timestamp: uint,
    times-used: uint
  }
)

(define-map phrase-index
  (string-ascii 256)
  uint
)

(define-map amplification-stats
  principal
  {
    total-amplifications: uint,
    last-amplification: uint,
    favorite-phrase: uint
  }
)

;; Private Functions
(define-private (is-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (increment-phrase-counter)
  (let ((current (var-get phrase-counter)))
    (var-set phrase-counter (+ current u1))
    current
  )
)

(define-private (update-usage-stats (phrase-id uint) (user principal))
  (let (
    (phrase-data (unwrap! (map-get? phrase-mappings phrase-id) err-phrase-not-found))
    (current-count (get usage-count phrase-data))
    (user-history (default-to 
      { timestamp: u0, times-used: u0 }
      (map-get? user-amplification-history { user: user, phrase-id: phrase-id })
    ))
    (user-stats (default-to
      { total-amplifications: u0, last-amplification: u0, favorite-phrase: u0 }
      (map-get? amplification-stats user)
    ))
  )
    ;; Update phrase usage count
    (map-set phrase-mappings phrase-id
      (merge phrase-data { usage-count: (+ current-count u1) })
    )
    ;; Update user history
    (map-set user-amplification-history
      { user: user, phrase-id: phrase-id }
      { timestamp: stacks-block-height, times-used: (+ (get times-used user-history) u1) }
    )
    ;; Update user stats
    (map-set amplification-stats user
      {
        total-amplifications: (+ (get total-amplifications user-stats) u1),
        last-amplification: stacks-block-height,
        favorite-phrase: phrase-id
      }
    )
    (var-set total-amplifications (+ (var-get total-amplifications) u1))
    (ok true)
  )
)

;; Read-Only Functions
(define-read-only (get-phrase-details (phrase-id uint))
  (map-get? phrase-mappings phrase-id)
)

(define-read-only (get-amplified-phrase (phrase-id uint))
  (match (map-get? phrase-mappings phrase-id)
    phrase-data (ok (get amplified phrase-data))
    err-phrase-not-found
  )
)

(define-read-only (get-phrase-by-original (original (string-ascii 256)))
  (match (map-get? phrase-index original)
    phrase-id (get-phrase-details phrase-id)
    none
  )
)

(define-read-only (get-usage-stats (phrase-id uint))
  (match (map-get? phrase-mappings phrase-id)
    phrase-data (ok (get usage-count phrase-data))
    err-phrase-not-found
  )
)

(define-read-only (get-user-history (user principal) (phrase-id uint))
  (map-get? user-amplification-history { user: user, phrase-id: phrase-id })
)

(define-read-only (get-user-stats (user principal))
  (map-get? amplification-stats user)
)

(define-read-only (get-total-amplifications)
  (ok (var-get total-amplifications))
)

(define-read-only (get-phrase-count)
  (ok (var-get phrase-counter))
)

(define-read-only (get-gravitas-multiplier)
  (ok (var-get default-gravitas-multiplier))
)

(define-read-only (is-phrase-active (phrase-id uint))
  (match (map-get? phrase-mappings phrase-id)
    phrase-data (ok (get active phrase-data))
    err-phrase-not-found
  )
)

;; Public Functions
(define-public (add-phrase-mapping 
  (original (string-ascii 256))
  (amplified (string-ascii 256))
  (gravitas-boost uint)
)
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (<= gravitas-boost u100) err-invalid-gravitas)
    (asserts! (is-none (map-get? phrase-index original)) err-phrase-exists)
    
    (let ((new-id (increment-phrase-counter)))
      (map-set phrase-mappings new-id
        {
          original: original,
          amplified: amplified,
          gravitas-boost: gravitas-boost,
          usage-count: u0,
          created-at: stacks-block-height,
          active: true
        }
      )
      (map-set phrase-index original new-id)
      (ok new-id)
    )
  )
)

(define-public (amplify-update (phrase-id uint))
  (let (
    (phrase-data (unwrap! (map-get? phrase-mappings phrase-id) err-phrase-not-found))
  )
    (asserts! (get active phrase-data) err-phrase-not-found)
    (unwrap! (update-usage-stats phrase-id tx-sender) err-phrase-not-found)
    (ok (get amplified phrase-data))
  )
)

(define-public (deactivate-phrase (phrase-id uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (let (
      (phrase-data (unwrap! (map-get? phrase-mappings phrase-id) err-phrase-not-found))
    )
      (map-set phrase-mappings phrase-id
        (merge phrase-data { active: false })
      )
      (ok true)
    )
  )
)

(define-public (activate-phrase (phrase-id uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (let (
      (phrase-data (unwrap! (map-get? phrase-mappings phrase-id) err-phrase-not-found))
    )
      (map-set phrase-mappings phrase-id
        (merge phrase-data { active: true })
      )
      (ok true)
    )
  )
)

(define-public (update-gravitas-multiplier (new-multiplier uint))
  (begin
    (asserts! (is-owner) err-owner-only)
    (asserts! (<= new-multiplier u100) err-invalid-gravitas)
    (var-set default-gravitas-multiplier new-multiplier)
    (ok true)
  )
)

;; Initialize with some default phrases
(map-set phrase-mappings u0
  {
    original: "fixed a bug",
    amplified: "orchestrated a systems renaissance",
    gravitas-boost: u30,
    usage-count: u0,
    created-at: u0,
    active: true
  }
)
(map-set phrase-index "fixed a bug" u0)
(var-set phrase-counter u1)

;; title: impact-amplification-filter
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

