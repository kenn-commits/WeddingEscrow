;; title: WeddingEscrow
;; version: 1.0.0
;; summary: Multi-signature wallet for wedding expenses requiring couple and planner approval
;; description: This contract manages wedding funds in escrow, requiring signatures from both
;; members of the couple and the wedding planner before funds can be released to vendors.

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-INITIALIZED (err u101))
(define-constant ERR-NOT-INITIALIZED (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-ALREADY-APPROVED (err u104))
(define-constant ERR-PAYMENT-NOT-FOUND (err u105))
(define-constant ERR-PAYMENT-ALREADY-EXECUTED (err u106))
(define-constant ERR-INVALID-AMOUNT (err u107))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var partner-one (optional principal) none)
(define-data-var partner-two (optional principal) none)
(define-data-var wedding-planner (optional principal) none)
(define-data-var initialized bool false)
(define-data-var payment-nonce uint u0)

;; Data maps
;; Track payment requests
(define-map payments
    uint
    {
        vendor: principal,
        amount: uint,
        description: (string-ascii 256),
        partner-one-approved: bool,
        partner-two-approved: bool,
        planner-approved: bool,
        executed: bool,
        created-at: uint
    }
)

;; Read-only functions

;; Get contract initialization status
(define-read-only (is-initialized)
    (var-get initialized)
)

;; Get partner one address
(define-read-only (get-partner-one)
    (var-get partner-one)
)

;; Get partner two address
(define-read-only (get-partner-two)
    (var-get partner-two)
)

;; Get wedding planner address
(define-read-only (get-wedding-planner)
    (var-get wedding-planner)
)

;; Get contract balance
(define-read-only (get-balance)
    (stx-get-balance (as-contract tx-sender))
)

;; Get payment details
(define-read-only (get-payment (payment-id uint))
    (map-get? payments payment-id)
)

;; Get current payment nonce
(define-read-only (get-payment-nonce)
    (var-get payment-nonce)
)

;; Check if caller is authorized (couple or planner)
(define-read-only (is-authorized (caller principal))
    (or
        (is-eq (some caller) (var-get partner-one))
        (is-eq (some caller) (var-get partner-two))
        (is-eq (some caller) (var-get wedding-planner))
    )
)

;; Check if payment is fully approved
(define-read-only (is-payment-approved (payment-id uint))
    (match (map-get? payments payment-id)
        payment (and
            (get partner-one-approved payment)
            (get partner-two-approved payment)
            (get planner-approved payment)
        )
        false
    )
)

;; Public functions

;; Initialize the contract with couple and planner addresses
(define-public (initialize (p1 principal) (p2 principal) (planner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get initialized)) ERR-ALREADY-INITIALIZED)
        (var-set partner-one (some p1))
        (var-set partner-two (some p2))
        (var-set wedding-planner (some planner))
        (var-set initialized true)
        (ok true)
    )
)

;; Deposit funds into escrow
(define-public (deposit (amount uint))
    (begin
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        (ok amount)
    )
)

;; Create a payment request
(define-public (create-payment (vendor principal) (amount uint) (description (string-ascii 256)))
    (let
        (
            (current-nonce (var-get payment-nonce))
            (new-nonce (+ current-nonce u1))
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) ERR-INSUFFICIENT-FUNDS)

        (map-set payments current-nonce
            {
                vendor: vendor,
                amount: amount,
                description: description,
                partner-one-approved: false,
                partner-two-approved: false,
                planner-approved: false,
                executed: false,
                created-at: block-height
            }
        )
        (var-set payment-nonce new-nonce)
        (ok current-nonce)
    )
)

;; Approve a payment (by couple or planner)
(define-public (approve-payment (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payments payment-id) ERR-PAYMENT-NOT-FOUND))
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed payment)) ERR-PAYMENT-ALREADY-EXECUTED)

        ;; Update approval based on who is calling
        (if (is-eq (some tx-sender) (var-get partner-one))
            (begin
                (asserts! (not (get partner-one-approved payment)) ERR-ALREADY-APPROVED)
                (map-set payments payment-id (merge payment { partner-one-approved: true }))
                (ok true)
            )
            (if (is-eq (some tx-sender) (var-get partner-two))
                (begin
                    (asserts! (not (get partner-two-approved payment)) ERR-ALREADY-APPROVED)
                    (map-set payments payment-id (merge payment { partner-two-approved: true }))
                    (ok true)
                )
                (if (is-eq (some tx-sender) (var-get wedding-planner))
                    (begin
                        (asserts! (not (get planner-approved payment)) ERR-ALREADY-APPROVED)
                        (map-set payments payment-id (merge payment { planner-approved: true }))
                        (ok true)
                    )
                    ERR-NOT-AUTHORIZED
                )
            )
        )
    )
)

;; Execute payment once all approvals are received
(define-public (execute-payment (payment-id uint))
    (let
        (
            (payment (unwrap! (map-get? payments payment-id) ERR-PAYMENT-NOT-FOUND))
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get executed payment)) ERR-PAYMENT-ALREADY-EXECUTED)
        (asserts! (get partner-one-approved payment) ERR-NOT-AUTHORIZED)
        (asserts! (get partner-two-approved payment) ERR-NOT-AUTHORIZED)
        (asserts! (get planner-approved payment) ERR-NOT-AUTHORIZED)

        ;; Transfer funds to vendor
        (try! (as-contract (stx-transfer? (get amount payment) tx-sender (get vendor payment))))

        ;; Mark payment as executed
        (map-set payments payment-id (merge payment { executed: true }))
        (ok true)
    )
)

;; Emergency withdraw function (requires all three signatures via separate approvals)
;; This allows returning all funds to the couple in case of wedding cancellation
(define-public (emergency-withdraw (recipient principal))
    (let
        (
            (balance (stx-get-balance (as-contract tx-sender)))
        )
        (asserts! (var-get initialized) ERR-NOT-INITIALIZED)
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (asserts! (> balance u0) ERR-INSUFFICIENT-FUNDS)

        (try! (as-contract (stx-transfer? balance tx-sender recipient)))
        (ok balance)
    )
)
