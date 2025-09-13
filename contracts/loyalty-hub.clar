;; GeoRewards - Global Loyalty Program Platform
;; Unified loyalty system where points earned at any participating business
;; can be redeemed worldwide across the entire network
;; Built on Stacks blockchain for transparent, interoperable rewards

;; Define constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u500))
(define-constant err-not-found (err u501))
(define-constant err-already-exists (err u502))
(define-constant err-not-authorized (err u503))
(define-constant err-invalid-business (err u504))
(define-constant err-invalid-amount (err u505))
(define-constant err-insufficient-balance (err u506))
(define-constant err-insufficient-points (err u507))
(define-constant err-invalid-string-length (err u508))
(define-constant err-business-inactive (err u509))
(define-constant err-invalid-coordinates (err u510))
(define-constant err-invalid-rate (err u511))
(define-constant err-invalid-tier (err u512))
(define-constant err-reward-unavailable (err u513))
(define-constant err-invalid-category (err u514))
(define-constant err-transaction-failed (err u515))
(define-constant err-invalid-timestamp (err u516))
(define-constant err-reward-expired (err u517))
(define-constant err-daily-limit-exceeded (err u518))

;; Define fungible token for loyalty points
(define-fungible-token geo-points)

;; Define data maps
(define-map businesses
  { business-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    description: (string-ascii 300),
    category: (string-ascii 50),
    location: (string-ascii 100),
    latitude: int,
    longitude: int,
    country-code: (string-ascii 3),
    earn-rate: uint,
    redeem-rate: uint,
    tier-level: uint,
    total-points-issued: uint,
    total-points-redeemed: uint,
    customer-count: uint,
    active: bool,
    verified: bool,
    registration-time: uint
  }
)

(define-map customer-accounts
  { customer: principal }
  {
    username: (string-ascii 50),
    total-points-earned: uint,
    total-points-spent: uint,
    current-balance: uint,
    tier-level: uint,
    businesses-visited: uint,
    countries-visited: uint,
    last-activity: uint,
    account-created: uint,
    active: bool
  }
)

(define-map business-rewards
  { reward-id: uint }
  {
    business-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    points-required: uint,
    reward-type: (string-ascii 30),
    max-redemptions: uint,
    current-redemptions: uint,
    expiry-time: uint,
    min-tier-required: uint,
    active: bool,
    created-time: uint
  }
)

(define-map point-transactions
  { transaction-id: uint }
  {
    customer: principal,
    business-id: uint,
    transaction-type: (string-ascii 20),
    points-amount: uint,
    purchase-amount: (optional uint),
    reward-id: (optional uint),
    transaction-time: uint,
    status: (string-ascii 20),
    notes: (string-ascii 200)
  }
)

(define-map reward-redemptions
  { redemption-id: uint }
  {
    reward-id: uint,
    customer: principal,
    business-id: uint,
    points-spent: uint,
    redemption-code: uint,
    redemption-time: uint,
    expiry-time: uint,
    status: (string-ascii 20),
    used-time: (optional uint)
  }
)

(define-map business-partnerships
  { partnership-id: uint }
  {
    business-a: uint,
    business-b: uint,
    partnership-type: (string-ascii 30),
    bonus-rate: uint,
    active: bool,
    created-time: uint
  }
)

(define-map daily-limits
  { customer: principal, date: uint }
  {
    points-earned: uint,
    points-spent: uint,
    transactions-count: uint
  }
)

(define-map tier-benefits
  { tier-level: uint }
  {
    tier-name: (string-ascii 30),
    min-points-required: uint,
    earn-bonus-rate: uint,
    redeem-bonus-rate: uint,
    daily-earn-limit: uint,
    special-benefits: (string-ascii 200)
  }
)

;; Define data variables
(define-data-var business-counter uint u0)
(define-data-var reward-counter uint u0)
(define-data-var transaction-counter uint u0)
(define-data-var redemption-counter uint u0)
(define-data-var partnership-counter uint u0)
(define-data-var platform-fee-rate uint u50) ;; 0.5% in basis points
(define-data-var max-daily-earn-limit uint u10000) ;; Maximum points per day
(define-data-var min-earn-rate uint u1)
(define-data-var max-earn-rate uint u100)
(define-data-var current-timestamp uint u1000000) ;; Simulated timestamp

;; Helper functions for validation
(define-private (is-valid-string-length (str (string-ascii 300)) (min-len uint) (max-len uint))
  (let ((length (len str)))
    (and (>= length min-len) (<= length max-len))
  )
)

(define-private (is-valid-coordinates (lat int) (lng int))
  (and 
    (and (>= lat -90000000) (<= lat 90000000))  ;; Latitude in micro-degrees
    (and (>= lng -180000000) (<= lng 180000000)) ;; Longitude in micro-degrees
  )
)

(define-private (is-valid-country-code (country-code (string-ascii 3)))
  (is-eq (len country-code) u3)
)

(define-private (is-valid-rate (rate uint))
  (and (>= rate (var-get min-earn-rate)) (<= rate (var-get max-earn-rate)))
)

(define-private (get-current-time)
  (var-get current-timestamp)
)

(define-private (increment-time)
  (var-set current-timestamp (+ (get-current-time) u1))
)

(define-private (get-date-key (timestamp uint))
  (/ timestamp u86400) ;; Convert to days
)

(define-private (calculate-tier-level (total-points uint))
  (if (<= total-points u1000)
    u1
    (if (<= total-points u5000)
      u2
      (if (<= total-points u15000)
        u3
        (if (<= total-points u50000)
          u4
          u5
        )
      )
    )
  )
)

(define-private (calculate-points-earned (purchase-amount uint) (earn-rate uint) (tier-bonus uint))
  (let
    (
      (base-points (/ (* purchase-amount earn-rate) u100))
      (bonus-points (/ (* base-points tier-bonus) u100))
    )
    (+ base-points bonus-points)
  )
)

;; Generate a simple redemption code using the redemption ID
(define-private (generate-redemption-code (redemption-id uint))
  (+ u1000000 redemption-id) ;; Simple code generation: 1000000 + redemption-id
)

;; Read-only functions
(define-read-only (get-business (business-id uint))
  (map-get? businesses { business-id: business-id })
)

(define-read-only (get-customer-account (customer principal))
  (map-get? customer-accounts { customer: customer })
)

(define-read-only (get-reward (reward-id uint))
  (map-get? business-rewards { reward-id: reward-id })
)

(define-read-only (get-transaction (transaction-id uint))
  (map-get? point-transactions { transaction-id: transaction-id })
)

(define-read-only (get-redemption (redemption-id uint))
  (map-get? reward-redemptions { redemption-id: redemption-id })
)

(define-read-only (get-daily-limit (customer principal) (date uint))
  (map-get? daily-limits { customer: customer, date: date })
)

(define-read-only (get-tier-benefit (tier-level uint))
  (map-get? tier-benefits { tier-level: tier-level })
)

(define-read-only (get-points-balance (customer principal))
  (ft-get-balance geo-points customer)
)

(define-read-only (get-business-count)
  (var-get business-counter)
)

(define-read-only (get-reward-count)
  (var-get reward-counter)
)

(define-read-only (get-transaction-count)
  (var-get transaction-counter)
)

(define-read-only (get-platform-fee-rate)
  (var-get platform-fee-rate)
)

(define-read-only (is-business-owner (business-id uint) (user principal))
  (match (get-business business-id)
    business-data (is-eq user (get owner business-data))
    false
  )
)

(define-read-only (can-redeem-reward (customer principal) (reward-id uint))
  (match (get-reward reward-id)
    reward-data
    (match (get-customer-account customer)
      customer-data
      (let
        (
          (customer-balance (get-points-balance customer))
          (required-points (get points-required reward-data))
          (customer-tier (get tier-level customer-data))
          (min-tier (get min-tier-required reward-data))
          (current-time (get-current-time))
        )
        (and
          (get active reward-data)
          (>= customer-balance required-points)
          (>= customer-tier min-tier)
          (< (get current-redemptions reward-data) (get max-redemptions reward-data))
          (> (get expiry-time reward-data) current-time)
        )
      )
      false
    )
    false
  )
)

;; Public functions

;; Register a new business
(define-public (register-business
    (name (string-ascii 100))
    (description (string-ascii 300))
    (category (string-ascii 50))
    (location (string-ascii 100))
    (latitude int)
    (longitude int)
    (country-code (string-ascii 3))
    (earn-rate uint)
    (redeem-rate uint))
  (let
    (
      (new-business-id (+ (var-get business-counter) u1))
      (current-time (get-current-time))
    )
    ;; Validate inputs
    (asserts! (is-valid-string-length name u1 u100) err-invalid-string-length)
    (asserts! (is-valid-string-length description u10 u300) err-invalid-string-length)
    (asserts! (is-valid-string-length category u1 u50) err-invalid-string-length)
    (asserts! (is-valid-string-length location u1 u100) err-invalid-string-length)
    (asserts! (is-valid-country-code country-code) err-invalid-string-length)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    (asserts! (is-valid-rate earn-rate) err-invalid-rate)
    (asserts! (is-valid-rate redeem-rate) err-invalid-rate)

    ;; Create business
    (map-set businesses
      { business-id: new-business-id }
      {
        owner: tx-sender,
        name: name,
        description: description,
        category: category,
        location: location,
        latitude: latitude,
        longitude: longitude,
        country-code: country-code,
        earn-rate: earn-rate,
        redeem-rate: redeem-rate,
        tier-level: u1,
        total-points-issued: u0,
        total-points-redeemed: u0,
        customer-count: u0,
        active: true,
        verified: false,
        registration-time: current-time
      }
    )

    ;; Update counter and time
    (var-set business-counter new-business-id)
    (increment-time)

    (ok new-business-id)
  )
)

;; Create customer account
(define-public (create-customer-account (username (string-ascii 50)))
  (let
    (
      (current-time (get-current-time))
    )
    ;; Check if account already exists
    (asserts! (is-none (get-customer-account tx-sender)) err-already-exists)

    ;; Validate inputs
    (asserts! (is-valid-string-length username u1 u50) err-invalid-string-length)

    ;; Create customer account
    (map-set customer-accounts
      { customer: tx-sender }
      {
        username: username,
        total-points-earned: u0,
        total-points-spent: u0,
        current-balance: u0,
        tier-level: u1,
        businesses-visited: u0,
        countries-visited: u0,
        last-activity: current-time,
        account-created: current-time,
        active: true
      }
    )

    (increment-time)
    (ok true)
  )
)

;; Earn points from purchase
(define-public (earn-points (business-id uint) (purchase-amount uint))
  (let
    (
      (new-transaction-id (+ (var-get transaction-counter) u1))
      (business (unwrap! (get-business business-id) err-not-found))
      (customer-account (unwrap! (get-customer-account tx-sender) err-not-found))
      (earn-rate (get earn-rate business))
      (customer-tier (get tier-level customer-account))
      (tier-bonus (match (get-tier-benefit customer-tier)
        tier-data (get earn-bonus-rate tier-data)
        u0
      ))
      (points-earned (calculate-points-earned purchase-amount earn-rate tier-bonus))
      (current-time (get-current-time))
      (date-key (get-date-key current-time))
    )
    ;; Validate business is active
    (asserts! (get active business) err-business-inactive)
    (asserts! (> purchase-amount u0) err-invalid-amount)

    ;; Check daily limits
    (let
      (
        (daily-limit (get-daily-limit tx-sender date-key))
        (current-daily-earned (match daily-limit
          limit-data (get points-earned limit-data)
          u0
        ))
        (daily-limit-max (match (get-tier-benefit customer-tier)
          tier-data (get daily-earn-limit tier-data)
          (var-get max-daily-earn-limit)
        ))
      )
      (asserts! (<= (+ current-daily-earned points-earned) daily-limit-max) err-daily-limit-exceeded)

      ;; Update daily limits
      (map-set daily-limits
        { customer: tx-sender, date: date-key }
        {
          points-earned: (+ current-daily-earned points-earned),
          points-spent: (match daily-limit
            limit-data (get points-spent limit-data)
            u0
          ),
          transactions-count: (+ (match daily-limit
            limit-data (get transactions-count limit-data)
            u0
          ) u1)
        }
      )
    )

    ;; Mint points to customer
    (try! (ft-mint? geo-points points-earned tx-sender))

    ;; Create transaction record
    (map-set point-transactions
      { transaction-id: new-transaction-id }
      {
        customer: tx-sender,
        business-id: business-id,
        transaction-type: "EARN",
        points-amount: points-earned,
        purchase-amount: (some purchase-amount),
        reward-id: none,
        transaction-time: current-time,
        status: "COMPLETED",
        notes: "Points earned from purchase"
      }
    )

    ;; Update customer account
    (map-set customer-accounts
      { customer: tx-sender }
      (merge customer-account {
        total-points-earned: (+ (get total-points-earned customer-account) points-earned),
        current-balance: (+ (get current-balance customer-account) points-earned),
        last-activity: current-time,
        tier-level: (calculate-tier-level (+ (get total-points-earned customer-account) points-earned))
      })
    )

    ;; Update business stats
    (map-set businesses
      { business-id: business-id }
      (merge business {
        total-points-issued: (+ (get total-points-issued business) points-earned)
      })
    )

    ;; Update counters and time
    (var-set transaction-counter new-transaction-id)
    (increment-time)

    (ok { transaction-id: new-transaction-id, points-earned: points-earned })
  )
)

;; Create a business reward
(define-public (create-reward
    (business-id uint)
    (title (string-ascii 100))
    (description (string-ascii 300))
    (points-required uint)
    (reward-type (string-ascii 30))
    (max-redemptions uint)
    (expiry-duration uint)
    (min-tier-required uint))
  (let
    (
      (new-reward-id (+ (var-get reward-counter) u1))
      (business (unwrap! (get-business business-id) err-not-found))
      (current-time (get-current-time))
      (expiry-time (+ current-time expiry-duration))
    )
    ;; Check if sender owns the business
    (asserts! (is-eq tx-sender (get owner business)) err-not-authorized)

    ;; Validate inputs
    (asserts! (get active business) err-business-inactive)
    (asserts! (is-valid-string-length title u1 u100) err-invalid-string-length)
    (asserts! (is-valid-string-length description u10 u300) err-invalid-string-length)
    (asserts! (is-valid-string-length reward-type u1 u30) err-invalid-string-length)
    (asserts! (> points-required u0) err-invalid-amount)
    (asserts! (> max-redemptions u0) err-invalid-amount)
    (asserts! (> expiry-duration u0) err-invalid-timestamp)
    (asserts! (and (>= min-tier-required u1) (<= min-tier-required u5)) err-invalid-tier)

    ;; Create reward
    (map-set business-rewards
      { reward-id: new-reward-id }
      {
        business-id: business-id,
        title: title,
        description: description,
        points-required: points-required,
        reward-type: reward-type,
        max-redemptions: max-redemptions,
        current-redemptions: u0,
        expiry-time: expiry-time,
        min-tier-required: min-tier-required,
        active: true,
        created-time: current-time
      }
    )

    ;; Update counter and time
    (var-set reward-counter new-reward-id)
    (increment-time)

    (ok new-reward-id)
  )
)

;; Redeem a reward
(define-public (redeem-reward (reward-id uint))
  (let
    (
      (new-redemption-id (+ (var-get redemption-counter) u1))
      (reward (unwrap! (get-reward reward-id) err-not-found))
      (business-id (get business-id reward))
      (points-required (get points-required reward))
      (customer-account (unwrap! (get-customer-account tx-sender) err-not-found))
      (current-time (get-current-time))
      (redemption-code (generate-redemption-code new-redemption-id))
      (expiry-time (+ current-time u86400)) ;; 24 hours to use
    )
    ;; Check if reward can be redeemed
    (asserts! (can-redeem-reward tx-sender reward-id) err-reward-unavailable)

    ;; Burn points from customer
    (try! (ft-burn? geo-points points-required tx-sender))

    ;; Create redemption record
    (map-set reward-redemptions
      { redemption-id: new-redemption-id }
      {
        reward-id: reward-id,
        customer: tx-sender,
        business-id: business-id,
        points-spent: points-required,
        redemption-code: redemption-code,
        redemption-time: current-time,
        expiry-time: expiry-time,
        status: "ACTIVE",
        used-time: none
      }
    )

    ;; Update reward redemption count
    (map-set business-rewards
      { reward-id: reward-id }
      (merge reward {
        current-redemptions: (+ (get current-redemptions reward) u1)
      })
    )

    ;; Update customer account
    (map-set customer-accounts
      { customer: tx-sender }
      (merge customer-account {
        total-points-spent: (+ (get total-points-spent customer-account) points-required),
        current-balance: (- (get current-balance customer-account) points-required),
        last-activity: current-time
      })
    )

    ;; Update business stats
    (match (get-business business-id)
      business-data
      (map-set businesses
        { business-id: business-id }
        (merge business-data {
          total-points-redeemed: (+ (get total-points-redeemed business-data) points-required)
        })
      )
      false ;; This should not happen due to previous validations
    )

    ;; Update counters and time
    (var-set redemption-counter new-redemption-id)
    (increment-time)

    (ok { redemption-id: new-redemption-id, redemption-code: redemption-code })
  )
)

;; Transfer points between customers
(define-public (transfer-points (recipient principal) (amount uint))
  (let
    (
      (new-transaction-id (+ (var-get transaction-counter) u1))
      (sender-account (unwrap! (get-customer-account tx-sender) err-not-found))
      (recipient-account (unwrap! (get-customer-account recipient) err-not-found))
      (current-time (get-current-time))
    )
    ;; Validate accounts are active
    (asserts! (get active sender-account) err-not-authorized)
    (asserts! (get active recipient-account) err-not-authorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (not (is-eq tx-sender recipient)) err-invalid-amount)

    ;; Transfer points
    (try! (ft-transfer? geo-points amount tx-sender recipient))

    ;; Create transaction records for sender
    (map-set point-transactions
      { transaction-id: new-transaction-id }
      {
        customer: tx-sender,
        business-id: u0,
        transaction-type: "TRANSFER_OUT",
        points-amount: amount,
        purchase-amount: none,
        reward-id: none,
        transaction-time: current-time,
        status: "COMPLETED",
        notes: "Points transferred out"
      }
    )

    ;; Create transaction record for recipient
    (let ((recipient-transaction-id (+ new-transaction-id u1)))
      (map-set point-transactions
        { transaction-id: recipient-transaction-id }
        {
          customer: recipient,
          business-id: u0,
          transaction-type: "TRANSFER_IN",
          points-amount: amount,
          purchase-amount: none,
          reward-id: none,
          transaction-time: current-time,
          status: "COMPLETED",
          notes: "Points transferred in"
        }
      )

      ;; Update transaction counter and time
      (var-set transaction-counter recipient-transaction-id)
    )

    (increment-time)

    (ok true)
  )
)

;; Mark redemption as used
(define-public (mark-redemption-used (redemption-id uint))
  (let
    (
      (redemption (unwrap! (get-redemption redemption-id) err-not-found))
      (business-id (get business-id redemption))
      (current-time (get-current-time))
    )
    ;; Check if caller is business owner
    (asserts! (is-business-owner business-id tx-sender) err-not-authorized)

    ;; Check if redemption is still active
    (asserts! (is-eq (get status redemption) "ACTIVE") err-reward-unavailable)
    (asserts! (> (get expiry-time redemption) current-time) err-reward-expired)

    ;; Update redemption status
    (map-set reward-redemptions
      { redemption-id: redemption-id }
      (merge redemption {
        status: "USED",
        used-time: (some current-time)
      })
    )

    (increment-time)
    (ok true)
  )
)

;; Admin functions

;; Verify business (owner only)
(define-public (verify-business (business-id uint))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)

    (map-set businesses
      { business-id: business-id }
      (merge business { verified: true })
    )

    (ok true)
  )
)

;; Set tier benefits (owner only)
(define-public (set-tier-benefit
    (tier-level uint)
    (tier-name (string-ascii 30))
    (min-points-required uint)
    (earn-bonus-rate uint)
    (redeem-bonus-rate uint)
    (daily-earn-limit uint)
    (special-benefits (string-ascii 200)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= tier-level u1) (<= tier-level u5)) err-invalid-tier)
    (asserts! (is-valid-string-length tier-name u1 u30) err-invalid-string-length)
    (asserts! (is-valid-string-length special-benefits u0 u200) err-invalid-string-length)
    (asserts! (<= earn-bonus-rate u100) err-invalid-rate)
    (asserts! (<= redeem-bonus-rate u100) err-invalid-rate)
    (asserts! (> daily-earn-limit u0) err-invalid-amount)
    (asserts! (<= min-points-required u1000000) err-invalid-amount) ;; Max 1M points for tier requirement

    (map-set tier-benefits
      { tier-level: tier-level }
      {
        tier-name: tier-name,
        min-points-required: min-points-required,
        earn-bonus-rate: earn-bonus-rate,
        redeem-bonus-rate: redeem-bonus-rate,
        daily-earn-limit: daily-earn-limit,
        special-benefits: special-benefits
      }
    )

    (ok true)
  )
)

;; Update platform fee (owner only)
(define-public (update-platform-fee (new-fee-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-rate u1000) err-invalid-rate) ;; Max 10%
    (var-set platform-fee-rate new-fee-rate)
    (ok true)
  )
)

;; Deactivate business (owner or business owner)
(define-public (deactivate-business (business-id uint))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender (get owner business))) err-not-authorized)

    (map-set businesses
      { business-id: business-id }
      (merge business { active: false })
    )

    (ok true)
  )
)

;; Update business rates (business owner only)
(define-public (update-business-rates (business-id uint) (new-earn-rate uint) (new-redeem-rate uint))
  (let
    (
      (business (unwrap! (get-business business-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get owner business)) err-not-authorized)
    (asserts! (is-valid-rate new-earn-rate) err-invalid-rate)
    (asserts! (is-valid-rate new-redeem-rate) err-invalid-rate)

    (map-set businesses
      { business-id: business-id }
      (merge business {
        earn-rate: new-earn-rate,
        redeem-rate: new-redeem-rate
      })
    )

    (ok true)
  )
)