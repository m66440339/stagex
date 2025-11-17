;; StageX Theatre Ticketing System
;; Dynamic pricing for live shows with blockchain transparency

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-sold-out (err u105))
(define-constant err-insufficient-payment (err u106))
(define-constant err-show-not-active (err u107))
(define-constant err-ticket-not-valid (err u108))
(define-constant err-refund-not-allowed (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-show-completed (err u111))
(define-constant err-invalid-price (err u112))

;; Platform configuration constants
(define-constant commission-rate u5) ;; 5% platform commission
(define-constant max-price-multiplier u3) ;; Maximum 3x base price
(define-constant min-price-divisor u2) ;; Minimum 50% of base price
(define-constant refund-window-blocks u288) ;; Approximately 48 hours before show

;; Data Variables
(define-data-var show-id-nonce uint u0)
(define-data-var ticket-id-nonce uint u0)
(define-data-var platform-revenue uint u0)
(define-data-var total-shows-created uint u0)
(define-data-var total-tickets-sold uint u0)

;; Data Maps

;; Show data structure
(define-map shows
  uint
  {
    organizer: principal,
    title: (string-ascii 100),
    venue: (string-ascii 100),
    show-date-block: uint,
    base-price: uint,
    current-price: uint,
    max-tickets: uint,
    tickets-sold: uint,
    total-revenue: uint,
    active: bool,
    completed: bool,
    created-at-block: uint
  }
)

;; Ticket data structure
(define-map tickets
  uint
  {
    show-id: uint,
    owner: principal,
    purchase-price: uint,
    purchased-at-block: uint,
    valid: bool,
    seat-number: uint,
    transferred: bool
  }
)

;; Track tickets by owner for easy lookup
(define-map user-tickets
  { user: principal, ticket-id: uint }
  bool
)

;; Track show revenue for organizers
(define-map show-revenue-withdrawn
  uint
  uint
)

;; Sales velocity tracking for dynamic pricing
(define-map sales-metrics
  uint
  {
    last-sale-block: uint,
    sales-last-hour: uint,
    price-adjustments: uint
  }
)

;; Organizer show mapping
(define-map organizer-shows
  { organizer: principal, show-id: uint }
  bool
)

;; Private Functions

;; Calculate dynamic price based on demand
(define-private (calculate-dynamic-price (show-id uint))
  (let
    (
      (show-data (unwrap! (map-get? shows show-id) u0))
      (base-price (get base-price show-data))
      (tickets-sold (get tickets-sold show-data))
      (max-tickets (get max-tickets show-data))
      (sold-percentage (/ (* tickets-sold u100) max-tickets))
    )
    (if (<= sold-percentage u25)
      ;; Low demand: reduce price to 75% of base
      (/ (* base-price u75) u100)
      (if (<= sold-percentage u50)
        ;; Moderate demand: keep base price
        base-price
        (if (<= sold-percentage u75)
          ;; High demand: increase to 150% of base
          (/ (* base-price u150) u100)
          ;; Peak demand: increase to 200% of base (capped at max)
          (let
            (
              (calculated-price (/ (* base-price u200) u100))
              (max-price (* base-price max-price-multiplier))
            )
            (if (> calculated-price max-price)
              max-price
              calculated-price
            )
          )
        )
      )
    )
  )
)

;; Update sales metrics for pricing algorithm
(define-private (update-sales-metrics (show-id uint))
  (let
    (
      (current-metrics (default-to 
        { last-sale-block: u0, sales-last-hour: u0, price-adjustments: u0 }
        (map-get? sales-metrics show-id)
      ))
      (current-block-height burn-block-height)
      (blocks-since-last (- current-block-height (get last-sale-block current-metrics)))
    )
    (map-set sales-metrics show-id {
      last-sale-block: current-block-height,
      sales-last-hour: (if (<= blocks-since-last u6) 
        (+ (get sales-last-hour current-metrics) u1)
        u1
      ),
      price-adjustments: (+ (get price-adjustments current-metrics) u1)
    })
    true
  )
)

;; Calculate platform commission
(define-private (calculate-commission (amount uint))
  (/ (* amount commission-rate) u100)
)

;; Validate show parameters
(define-private (validate-show-params (base-price uint) (max-tickets uint) (show-date-block uint))
  (and
    (> base-price u0)
    (> max-tickets u0)
    (> show-date-block burn-block-height)
  )
)

;; Public Functions

;; Create a new show
(define-public (create-show 
    (title (string-ascii 100))
    (venue (string-ascii 100))
    (base-price uint)
    (max-tickets uint)
    (show-date-block uint)
  )
  (let
    (
      (new-show-id (+ (var-get show-id-nonce) u1))
    )
    (asserts! (validate-show-params base-price max-tickets show-date-block) err-invalid-params)
    (asserts! (> (len title) u0) err-invalid-params)
    (asserts! (> (len venue) u0) err-invalid-params)
    
    (map-set shows new-show-id {
      organizer: tx-sender,
      title: title,
      venue: venue,
      show-date-block: show-date-block,
      base-price: base-price,
      current-price: base-price,
      max-tickets: max-tickets,
      tickets-sold: u0,
      total-revenue: u0,
      active: true,
      completed: false,
      created-at-block: burn-block-height
    })
    
    (map-set organizer-shows { organizer: tx-sender, show-id: new-show-id } true)
    (map-set sales-metrics new-show-id {
      last-sale-block: burn-block-height,
      sales-last-hour: u0,
      price-adjustments: u0
    })
    
    (var-set show-id-nonce new-show-id)
    (var-set total-shows-created (+ (var-get total-shows-created) u1))
    (ok new-show-id)
  )
)

;; Purchase a ticket
(define-public (purchase-ticket (show-id uint) (payment uint))
  (let
    (
      (show-data (unwrap! (map-get? shows show-id) err-not-found))
      (current-price (calculate-dynamic-price show-id))
      (new-ticket-id (+ (var-get ticket-id-nonce) u1))
      (commission (calculate-commission current-price))
      (organizer-amount (- current-price commission))
    )
    (asserts! (get active show-data) err-show-not-active)
    (asserts! (not (get completed show-data)) err-show-completed)
    (asserts! (< (get tickets-sold show-data) (get max-tickets show-data)) err-sold-out)
    (asserts! (>= payment current-price) err-insufficient-payment)
    (asserts! (< burn-block-height (get show-date-block show-data)) err-show-not-active)
    
    ;; Transfer payment from buyer
    (try! (stx-transfer? current-price tx-sender (as-contract tx-sender)))
    
    ;; Create ticket
    (map-set tickets new-ticket-id {
      show-id: show-id,
      owner: tx-sender,
      purchase-price: current-price,
      purchased-at-block: burn-block-height,
      valid: true,
      seat-number: (+ (get tickets-sold show-data) u1),
      transferred: false
    })
    
    ;; Track user ownership
    (map-set user-tickets { user: tx-sender, ticket-id: new-ticket-id } true)
    
    ;; Update show data
    (map-set shows show-id (merge show-data {
      tickets-sold: (+ (get tickets-sold show-data) u1),
      total-revenue: (+ (get total-revenue show-data) organizer-amount),
      current-price: current-price
    }))
    
    ;; Update metrics
    (update-sales-metrics show-id)
    
    ;; Update platform revenue
    (var-set platform-revenue (+ (var-get platform-revenue) commission))
    (var-set ticket-id-nonce new-ticket-id)
    (var-set total-tickets-sold (+ (var-get total-tickets-sold) u1))
    
    (ok new-ticket-id)
  )
)

;; Transfer ticket to another user
(define-public (transfer-ticket (ticket-id uint) (recipient principal))
  (let
    (
      (ticket-data (unwrap! (map-get? tickets ticket-id) err-not-found))
      (show-data (unwrap! (map-get? shows (get show-id ticket-data)) err-not-found))
    )
    (asserts! (is-eq (get owner ticket-data) tx-sender) err-unauthorized)
    (asserts! (get valid ticket-data) err-ticket-not-valid)
    (asserts! (< burn-block-height (get show-date-block show-data)) err-show-not-active)
    
    ;; Update ticket ownership
    (map-set tickets ticket-id (merge ticket-data {
      owner: recipient,
      transferred: true
    }))
    
    ;; Update user ticket mappings
    (map-delete user-tickets { user: tx-sender, ticket-id: ticket-id })
    (map-set user-tickets { user: recipient, ticket-id: ticket-id } true)
    
    (ok true)
  )
)

;; Request refund for a ticket
(define-public (request-refund (ticket-id uint))
  (let
    (
      (ticket-data (unwrap! (map-get? tickets ticket-id) err-not-found))
      (show-data (unwrap! (map-get? shows (get show-id ticket-data)) err-not-found))
      (refund-amount (/ (* (get purchase-price ticket-data) u90) u100)) ;; 90% refund
    )
    (asserts! (is-eq (get owner ticket-data) tx-sender) err-unauthorized)
    (asserts! (get valid ticket-data) err-ticket-not-valid)
    (asserts! (>= (- (get show-date-block show-data) burn-block-height) refund-window-blocks) err-refund-not-allowed)
    
    ;; Invalidate ticket
    (map-set tickets ticket-id (merge ticket-data { valid: false }))
    
    ;; Process refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get owner ticket-data))))
    
    ;; Update show stats
    (map-set shows (get show-id ticket-data) (merge show-data {
      tickets-sold: (- (get tickets-sold show-data) u1),
      total-revenue: (- (get total-revenue show-data) refund-amount)
    }))
    
    (ok true)
  )
)

;; Organizer withdraws revenue
(define-public (withdraw-revenue (show-id uint))
  (let
    (
      (show-data (unwrap! (map-get? shows show-id) err-not-found))
      (already-withdrawn (default-to u0 (map-get? show-revenue-withdrawn show-id)))
      (available-amount (- (get total-revenue show-data) already-withdrawn))
    )
    (asserts! (is-eq (get organizer show-data) tx-sender) err-unauthorized)
    (asserts! (> available-amount u0) err-invalid-params)
    
    ;; Transfer revenue to organizer
    (try! (as-contract (stx-transfer? available-amount tx-sender (get organizer show-data))))
    
    ;; Update withdrawn amount
    (map-set show-revenue-withdrawn show-id (+ already-withdrawn available-amount))
    
    (ok available-amount)
  )
)

;; Update show status
(define-public (update-show-status (show-id uint) (active bool) (completed bool))
  (let
    (
      (show-data (unwrap! (map-get? shows show-id) err-not-found))
    )
    (asserts! (is-eq (get organizer show-data) tx-sender) err-unauthorized)
    
    (map-set shows show-id (merge show-data {
      active: active,
      completed: completed
    }))
    
    (ok true)
  )
)

;; Cancel show (organizer only)
(define-public (cancel-show (show-id uint))
  (let
    (
      (show-data (unwrap! (map-get? shows show-id) err-not-found))
    )
    (asserts! (is-eq (get organizer show-data) tx-sender) err-unauthorized)
    (asserts! (not (get completed show-data)) err-show-completed)
    
    (map-set shows show-id (merge show-data {
      active: false,
      completed: true
    }))
    
    (ok true)
  )
)

;; Read-only Functions

;; Get show details
(define-read-only (get-show (show-id uint))
  (ok (unwrap! (map-get? shows show-id) err-not-found))
)

;; Get ticket details
(define-read-only (get-ticket (ticket-id uint))
  (ok (unwrap! (map-get? tickets ticket-id) err-not-found))
)

;; Get current price for a show
(define-read-only (get-current-price (show-id uint))
  (ok (calculate-dynamic-price show-id))
)

;; Check if ticket is valid
(define-read-only (is-ticket-valid (ticket-id uint))
  (match (map-get? tickets ticket-id)
    ticket-data (ok (get valid ticket-data))
    err-not-found
  )
)

;; Get show revenue
(define-read-only (get-show-revenue (show-id uint))
  (match (map-get? shows show-id)
    show-data (ok (get total-revenue show-data))
    err-not-found
  )
)

;; Get available tickets for a show
(define-read-only (get-available-tickets (show-id uint))
  (match (map-get? shows show-id)
    show-data (ok (- (get max-tickets show-data) (get tickets-sold show-data)))
    err-not-found
  )
)

;; Check if user owns ticket
(define-read-only (user-owns-ticket (user principal) (ticket-id uint))
  (ok (default-to false (map-get? user-tickets { user: user, ticket-id: ticket-id })))
)

;; Get sales metrics
(define-read-only (get-sales-metrics (show-id uint))
  (ok (unwrap! (map-get? sales-metrics show-id) err-not-found))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  (ok {
    total-shows: (var-get total-shows-created),
    total-tickets: (var-get total-tickets-sold),
    platform-revenue: (var-get platform-revenue)
  })
)

;; Get show count for organizer
(define-read-only (is-organizer-show (organizer principal) (show-id uint))
  (ok (default-to false (map-get? organizer-shows { organizer: organizer, show-id: show-id })))
)

;; Get withdrawn revenue for show
(define-read-only (get-withdrawn-revenue (show-id uint))
  (ok (default-to u0 (map-get? show-revenue-withdrawn show-id)))
)

;; title: stagex-ticketing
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

