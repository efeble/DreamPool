;; DreamPool - Community Dream Funding Platform
;; A smart contract for pooling resources to fund community dreams

;; Constants
(define-constant pool-master tx-sender)
(define-constant err-master-only (err u100))
(define-constant err-dream-missing (err u101))
(define-constant err-dream-duplicate (err u102))
(define-constant err-funding-closed (err u103))
(define-constant err-funding-active (err u104))
(define-constant err-milestone-not-reached (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-permission-denied (err u107))
(define-constant err-already-collected (err u108))
(define-constant err-no-backing (err u109))

;; Data Variables
(define-data-var dream-sequence uint u0)
(define-data-var pool-commission uint u250) ;; 2.5% commission (250/10000)

;; Data Maps
(define-map dreams
  uint
  {
    dreamer: principal,
    dream-title: (string-ascii 100),
    vision: (string-ascii 500),
    milestone: uint,
    pooled: uint,
    expiry: uint,
    accepting: bool,
    collected: bool
  }
)

(define-map backers
  {dream-id: uint, supporter: principal}
  uint
)

(define-map dream-supporters
  {dream-id: uint, supporter: principal}
  bool
)

;; Read-only functions
(define-read-only (get-dream (dream-id uint))
  (map-get? dreams dream-id)
)

(define-read-only (get-backing (dream-id uint) (supporter principal))
  (default-to u0 (map-get? backers {dream-id: dream-id, supporter: supporter}))
)

(define-read-only (get-dream-sequence)
  (var-get dream-sequence)
)

(define-read-only (get-pool-commission)
  (var-get pool-commission)
)

(define-read-only (is-dream-achieved (dream-id uint))
  (match (map-get? dreams dream-id)
    dream (>= (get pooled dream) (get milestone dream))
    false
  )
)

(define-read-only (is-dream-expired (dream-id uint))
  (match (map-get? dreams dream-id)
    dream (>= stacks-block-height (get expiry dream))
    false
  )
)

;; Public functions
(define-public (share-dream (dream-title (string-ascii 100)) (vision (string-ascii 500)) (milestone uint) (time-limit uint))
  (let
    (
      (dream-id (var-get dream-sequence))
      (expiry (+ stacks-block-height time-limit))
    )
    (asserts! (> milestone u0) err-invalid-input)
    (asserts! (> time-limit u0) err-invalid-input)
    
    (map-set dreams dream-id
      {
        dreamer: tx-sender,
        dream-title: dream-title,
        vision: vision,
        milestone: milestone,
        pooled: u0,
        expiry: expiry,
        accepting: true,
        collected: false
      }
    )
    
    (var-set dream-sequence (+ dream-id u1))
    (ok dream-id)
  )
)

(define-public (back-dream (dream-id uint) (amount uint))
  (let
    (
      (dream (unwrap! (map-get? dreams dream-id) err-dream-missing))
      (current-backing (get-backing dream-id tx-sender))
    )
    (asserts! (get accepting dream) err-funding-closed)
    (asserts! (< stacks-block-height (get expiry dream)) err-funding-closed)
    (asserts! (> amount u0) err-invalid-input)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set backers
      {dream-id: dream-id, supporter: tx-sender}
      (+ current-backing amount)
    )
    
    (map-set dream-supporters
      {dream-id: dream-id, supporter: tx-sender}
      true
    )
    
    (map-set dreams dream-id
      (merge dream {pooled: (+ (get pooled dream) amount)})
    )
    
    (ok true)
  )
)

(define-public (collect-pool (dream-id uint))
  (let
    (
      (dream (unwrap! (map-get? dreams dream-id) err-dream-missing))
      (total-pooled (get pooled dream))
      (commission-cut (/ (* total-pooled (var-get pool-commission)) u10000))
      (dreamer-share (- total-pooled commission-cut))
    )
    (asserts! (is-eq tx-sender (get dreamer dream)) err-permission-denied)
    (asserts! (>= stacks-block-height (get expiry dream)) err-funding-active)
    (asserts! (>= total-pooled (get milestone dream)) err-milestone-not-reached)
    (asserts! (not (get collected dream)) err-already-collected)
    
    (try! (as-contract (stx-transfer? dreamer-share tx-sender (get dreamer dream))))
    (try! (as-contract (stx-transfer? commission-cut tx-sender pool-master)))
    
    (map-set dreams dream-id
      (merge dream {collected: true, accepting: false})
    )
    
    (ok dreamer-share)
  )
)

(define-public (reclaim-backing (dream-id uint))
  (let
    (
      (dream (unwrap! (map-get? dreams dream-id) err-dream-missing))
      (backing-amount (get-backing dream-id tx-sender))
    )
    (asserts! (>= stacks-block-height (get expiry dream)) err-funding-active)
    (asserts! (< (get pooled dream) (get milestone dream)) err-milestone-not-reached)
    (asserts! (> backing-amount u0) err-no-backing)
    
    (try! (as-contract (stx-transfer? backing-amount tx-sender tx-sender)))
    
    (map-set backers
      {dream-id: dream-id, supporter: tx-sender}
      u0
    )
    
    (ok backing-amount)
  )
)

(define-public (abandon-dream (dream-id uint))
  (let
    (
      (dream (unwrap! (map-get? dreams dream-id) err-dream-missing))
    )
    (asserts! (is-eq tx-sender (get dreamer dream)) err-permission-denied)
    (asserts! (get accepting dream) err-funding-closed)
    
    (map-set dreams dream-id
      (merge dream {accepting: false})
    )
    
    (ok true)
  )
)

(define-public (modify-pool-commission (new-commission uint))
  (begin
    (asserts! (is-eq tx-sender pool-master) err-master-only)
    (asserts! (<= new-commission u1000) err-invalid-input) ;; Max 10% commission
    (var-set pool-commission new-commission)
    (ok true)
  )
)