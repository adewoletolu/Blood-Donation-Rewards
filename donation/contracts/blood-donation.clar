;; Blood Donation Rewards Smart Contract
;; A decentralized system for tracking blood donations and rewarding donors

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-blood-type (err u106))
(define-constant err-too-soon (err u107))

;; Blood type constants
(define-constant blood-type-a-pos u1)
(define-constant blood-type-a-neg u2)
(define-constant blood-type-b-pos u3)
(define-constant blood-type-b-neg u4)
(define-constant blood-type-ab-pos u5)
(define-constant blood-type-ab-neg u6)
(define-constant blood-type-o-pos u7)
(define-constant blood-type-o-neg u8)

;; Reward amounts (in microSTX)
(define-constant base-reward u1000000)
(define-constant rare-blood-bonus u500000)
(define-constant min-donation-interval u5184000) ;; ~60 days in blocks

;; Data Variables
(define-data-var total-donations uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map donors
    principal
    {
        blood-type: uint,
        total-donations: uint,
        last-donation-block: uint,
        total-rewards-earned: uint,
        verified: bool
    }
)

(define-map donations
    uint
    {
        donor: principal,
        blood-type: uint,
        donation-date: uint,
        reward-amount: uint,
        location: (string-ascii 100)
    }
)

(define-map blood-bank-inventory
    uint
    uint
)

(define-map authorized-centers
    principal
    bool
)

;; Read-only functions
(define-read-only (get-donor-info (donor principal))
    (ok (map-get? donors donor))
)

(define-read-only (get-donation-details (donation-id uint))
    (ok (map-get? donations donation-id))
)

(define-read-only (get-blood-inventory (blood-type uint))
    (ok (default-to u0 (map-get? blood-bank-inventory blood-type)))
)

(define-read-only (get-total-donations)
    (ok (var-get total-donations))
)

(define-read-only (get-total-rewards)
    (ok (var-get total-rewards-distributed))
)

(define-read-only (is-authorized-center (center principal))
    (ok (default-to false (map-get? authorized-centers center)))
)

(define-read-only (is-contract-paused)
    (ok (var-get contract-paused))
)

(define-read-only (calculate-reward (blood-type uint))
    (let ((is-rare (or (is-eq blood-type blood-type-ab-neg) (is-eq blood-type blood-type-o-neg))))
        (ok (if is-rare (+ base-reward rare-blood-bonus) base-reward))
    )
)

(define-read-only (can-donate (donor principal))
    (match (map-get? donors donor)
        donor-data
            (ok (>= (- block-height (get last-donation-block donor-data)) min-donation-interval))
        (ok true)
    )
)

;; Private functions
(define-private (is-valid-blood-type (blood-type uint))
    (and (>= blood-type u1) (<= blood-type u8))
)

(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

;; Public functions
(define-public (register-donor (blood-type uint))
    (begin
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (is-valid-blood-type blood-type) err-invalid-blood-type)
        (asserts! (is-none (map-get? donors tx-sender)) err-already-exists)
        (ok (map-set donors tx-sender {
            blood-type: blood-type,
            total-donations: u0,
            last-donation-block: u0,
            total-rewards-earned: u0,
            verified: false
        }))
    )
)

(define-public (record-donation (donor principal) (location (string-ascii 100)))
    (let (
        (donation-id (+ (var-get total-donations) u1))
        (donor-data (unwrap! (map-get? donors donor) err-not-found))
        (blood-type (get blood-type donor-data))
        (reward (unwrap-panic (calculate-reward blood-type)))
        (current-inventory (default-to u0 (map-get? blood-bank-inventory blood-type)))
    )
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (default-to false (map-get? authorized-centers tx-sender)) err-unauthorized)
        (asserts! (get verified donor-data) err-unauthorized)
        (asserts! (>= (- block-height (get last-donation-block donor-data)) min-donation-interval) err-too-soon)
        
        (map-set donations donation-id {
            donor: donor,
            blood-type: blood-type,
            donation-date: block-height,
            reward-amount: reward,
            location: location
        })
        
        (map-set donors donor (merge donor-data {
            total-donations: (+ (get total-donations donor-data) u1),
            last-donation-block: block-height,
            total-rewards-earned: (+ (get total-rewards-earned donor-data) reward)
        }))
        
        (map-set blood-bank-inventory blood-type (+ current-inventory u1))
        (var-set total-donations donation-id)
        (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
        
        (ok donation-id)
    )
)

(define-public (claim-rewards)
    (let (
        (donor-data (unwrap! (map-get? donors tx-sender) err-not-found))
        (reward-amount (get total-rewards-earned donor-data))
    )
        (asserts! (not (var-get contract-paused)) err-unauthorized)
        (asserts! (> reward-amount u0) err-insufficient-balance)
        
        (try! (as-contract (stx-transfer? reward-amount tx-sender tx-sender)))
        
        (map-set donors tx-sender (merge donor-data {total-rewards-earned: u0}))
        (ok reward-amount)
    )
)

(define-public (verify-donor (donor principal))
    (let ((donor-data (unwrap! (map-get? donors donor) err-not-found)))
        (asserts! (is-owner) err-owner-only)
        (ok (map-set donors donor (merge donor-data {verified: true})))
    )
)

(define-public (authorize-center (center principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (ok (map-set authorized-centers center true))
    )
)

(define-public (revoke-center (center principal))
    (begin
        (asserts! (is-owner) err-owner-only)
        (ok (map-set authorized-centers center false))
    )
)

(define-public (use-blood-unit (blood-type uint))
    (let ((current-inventory (default-to u0 (map-get? blood-bank-inventory blood-type))))
        (asserts! (default-to false (map-get? authorized-centers tx-sender)) err-unauthorized)
        (asserts! (> current-inventory u0) err-insufficient-balance)
        (ok (map-set blood-bank-inventory blood-type (- current-inventory u1)))
    )
)

(define-public (toggle-pause)
    (begin
        (asserts! (is-owner) err-owner-only)
        (ok (var-set contract-paused (not (var-get contract-paused))))
    )
)

(define-public (update-donor-blood-type (new-blood-type uint))
    (let ((donor-data (unwrap! (map-get? donors tx-sender) err-not-found)))
        (asserts! (is-valid-blood-type new-blood-type) err-invalid-blood-type)
        (ok (map-set donors tx-sender (merge donor-data {blood-type: new-blood-type})))
    )
)

(define-public (fund-contract (amount uint))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok true)
    )
)