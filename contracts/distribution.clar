;; Meridian Grant Distribution Platform Smart Contract

;; Define SIP-010 Fungible Token Trait
(define-trait fungible-token-trait
    (
        (transfer (uint principal principal (optional (buff 34))) (response bool uint))
        (get-name () (response (string-ascii 32) uint))
        (get-symbol () (response (string-ascii 32) uint))
        (get-decimals () (response uint uint))
        (get-balance (principal) (response uint uint))
        (get-total-supply () (response uint uint))
        (get-token-uri () (response (optional (string-utf8 256)) uint))
    )
)

;; Constants
(define-constant platform-administrator tx-sender)
(define-constant err-administrator-only (err u100))
(define-constant err-resource-not-found (err u101))
(define-constant err-access-denied (err u102))
(define-constant err-invalid-operation-state (err u103))
(define-constant err-insufficient-treasury-funds (err u104))
(define-constant err-invalid-funding-amount (err u105))
(define-constant err-invalid-token-contract (err u106))
(define-constant err-invalid-deliverable (err u107))
(define-constant err-insufficient-community-votes (err u108))
(define-constant err-no-community-participation (err u109))

;; Data Maps
(define-map funding-treasuries
    { treasury-id: uint }
    {
        administrator: principal,
        total-allocation: uint,
        available-allocation: uint,
        token-contract: principal,
        operational-status: bool
    }
)

(define-map funding-applications
    { application-id: uint }
    {
        applicant: principal,
        treasury-id: uint,
        requested-funding: uint,
        application-status: (string-ascii 20),  ;; pending, approved, rejected, completed
        deliverables: (list 5 {
            description: (string-ascii 100),
            funding-amount: uint,
            completion-status: bool
        })
    }
)

(define-map community-votes
    { application-id: uint, voter: principal }
    { support-vote: bool }
)

;; Vote tracking
(define-map voting-results
    { application-id: uint }
    {
        support-count: uint,
        total-participation: uint
    }
)

;; Data Variables
(define-data-var current-treasury-id uint u0)
(define-data-var current-application-id uint u0)
(define-data-var minimum-funding-threshold uint u1000000) ;; Set minimum funding threshold
(define-data-var maximum-funding-threshold uint u1000000000) ;; Set maximum funding threshold
(define-data-var minimum-community-votes uint u3) ;; Minimum community votes required for decision
(define-data-var approval-consensus-rate uint u50) ;; Percentage needed for approval (50%)

;; Private Functions
(define-private (validate-treasury-id (treasury-id uint))
    (<= treasury-id (var-get current-treasury-id))
)

(define-private (validate-application-id (application-id uint))
    (<= application-id (var-get current-application-id))
)

(define-private (validate-funding-amount (amount uint))
    (and 
        (>= amount (var-get minimum-funding-threshold))
        (<= amount (var-get maximum-funding-threshold))
    )
)

(define-private (validate-deliverables (deliverables (list 5 {
    description: (string-ascii 100),
    funding-amount: uint,
    completion-status: bool
})))
    (let
        (
            (total-deliverable-amount (fold + (map get-deliverable-amount deliverables) u0))
        )
        (> (len deliverables) u0)
    )
)

(define-private (get-deliverable-amount (deliverable {
    description: (string-ascii 100),
    funding-amount: uint,
    completion-status: bool
}))
    (get funding-amount deliverable)
)

;; Public Functions

;; Create Funding Treasury
(define-public (create-funding-treasury (total-allocation uint) (token-contract <fungible-token-trait>))
    (let
        (
            (treasury-id (+ (var-get current-treasury-id) u1))
            (token-principal (contract-of token-contract))
        )
        ;; Check permissions
        (asserts! (is-eq tx-sender platform-administrator) err-administrator-only)
        ;; Validate amount
        (asserts! (validate-funding-amount total-allocation) err-invalid-funding-amount)
        ;; Check token balance
        (asserts! 
            (is-ok (contract-call? token-contract get-balance tx-sender)) 
            err-invalid-token-contract
        )
        
        (map-set funding-treasuries
            { treasury-id: treasury-id }
            {
                administrator: tx-sender,
                total-allocation: total-allocation,
                available-allocation: total-allocation,
                token-contract: token-principal,
                operational-status: true
            }
        )
        (var-set current-treasury-id treasury-id)
        (ok treasury-id)
    )
)

;; Submit Funding Application
(define-public (submit-funding-application 
    (treasury-id uint)
    (requested-funding uint)
    (deliverables (list 5 {
        description: (string-ascii 100),
        funding-amount: uint,
        completion-status: bool
    })))
    (let
        (
            (application-id (+ (var-get current-application-id) u1))
            (treasury (unwrap! (map-get? funding-treasuries { treasury-id: treasury-id }) err-resource-not-found))
        )
        ;; Validate treasury id and state
        (asserts! (validate-treasury-id treasury-id) err-resource-not-found)
        (asserts! (get operational-status treasury) err-invalid-operation-state)
        ;; Validate requested amount
        (asserts! (validate-funding-amount requested-funding) err-invalid-funding-amount)
        (asserts! (<= requested-funding (get available-allocation treasury)) err-insufficient-treasury-funds)
        ;; Validate deliverables
        (asserts! (validate-deliverables deliverables) err-invalid-deliverable)
        
        (map-set funding-applications
            { application-id: application-id }
            {
                applicant: tx-sender,
                treasury-id: treasury-id,
                requested-funding: requested-funding,
                application-status: "pending",
                deliverables: deliverables
            }
        )
        (var-set current-application-id application-id)
        (ok application-id)
    )
)

;; Get community vote count for an application
(define-read-only (get-community-vote-counts (application-id uint))
    (ok (default-to 
        { support-count: u0, total-participation: u0 }
        (map-get? voting-results { application-id: application-id })
    ))
)

;; Community Vote on Application
(define-public (cast-community-vote (application-id uint) (support-vote bool))
    (let
        (
            ;; First validate the application-id
            (valid-id (asserts! (validate-application-id application-id) err-resource-not-found))
            (application (unwrap! (map-get? funding-applications { application-id: application-id }) err-resource-not-found))
            (current-results (default-to 
                { support-count: u0, total-participation: u0 }
                (map-get? voting-results { application-id: application-id })))
        )
        ;; Validate application state
        (asserts! (is-eq (get application-status application) "pending") err-invalid-operation-state)
        ;; Check if voter has already voted
        (asserts! (is-none (map-get? community-votes { application-id: application-id, voter: tx-sender })) err-invalid-operation-state)
        
        ;; Record the vote
        (map-set community-votes
            { application-id: application-id, voter: tx-sender }
            { support-vote: support-vote }
        )

        ;; Update vote results
        (map-set voting-results
            { application-id: application-id }
            {
                support-count: (if support-vote 
                    (+ (get support-count current-results) u1)
                    (get support-count current-results)),
                total-participation: (+ (get total-participation current-results) u1)
            }
        )
        (ok true)
    )
)

;; Complete Deliverable
(define-public (complete-deliverable (application-id uint) (deliverable-index uint))
    (let
        (
            ;; First validate the application-id
            (valid-id (asserts! (validate-application-id application-id) err-resource-not-found))
            (application (unwrap! (map-get? funding-applications { application-id: application-id }) err-resource-not-found))
            (treasury (unwrap! (map-get? funding-treasuries { treasury-id: (get treasury-id application) }) err-resource-not-found))
        )
        ;; Validate application state
        (asserts! (is-eq (get application-status application) "approved") err-invalid-operation-state)
        ;; Validate user is the applicant
        (asserts! (is-eq tx-sender (get applicant application)) err-access-denied)
        ;; Validate deliverable index
        (asserts! (< deliverable-index (len (get deliverables application))) err-invalid-deliverable)
        
        (ok true)
    )
)

;; Approve or Reject Application
(define-public (finalize-funding-application (application-id uint))
    (let
        (
            ;; First validate the application-id
            (valid-id (asserts! (validate-application-id application-id) err-resource-not-found))
            (application (unwrap! (map-get? funding-applications { application-id: application-id }) err-resource-not-found))
            (treasury (unwrap! (map-get? funding-treasuries { treasury-id: (get treasury-id application) }) err-resource-not-found))
            (vote-results (default-to 
                { support-count: u0, total-participation: u0 }
                (map-get? voting-results { application-id: application-id })))
        )
        ;; Check permissions
        (asserts! (is-eq tx-sender (get administrator treasury)) err-administrator-only)
        ;; Check application is pending
        (asserts! (is-eq (get application-status application) "pending") err-invalid-operation-state)
        ;; Check minimum votes
        (asserts! (>= (get total-participation vote-results) (var-get minimum-community-votes)) err-insufficient-community-votes)
        ;; Check if there are any votes
        (asserts! (> (get total-participation vote-results) u0) err-no-community-participation)
        
        ;; Calculate if application is approved (more than consensus threshold)
        (if (>= (get support-count vote-results) 
            (/ (* (get total-participation vote-results) (var-get approval-consensus-rate)) u100))
            ;; Approve application
            (begin
                (map-set funding-applications
                    { application-id: application-id }
                    (merge application { application-status: "approved" })
                )
                ;; Update treasury available allocation
                (map-set funding-treasuries
                    { treasury-id: (get treasury-id application) }
                    (merge treasury 
                        { available-allocation: (- (get available-allocation treasury) (get requested-funding application)) }
                    )
                )
                (ok true)
            )
            ;; Reject application
            (begin
                (map-set funding-applications
                    { application-id: application-id }
                    (merge application { application-status: "rejected" })
                )
                (ok true)
            )
        )
    )
)