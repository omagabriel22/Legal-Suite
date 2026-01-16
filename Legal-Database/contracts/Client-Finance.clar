;; Legal Practice Management Platform Smart Contract
;; A blockchain-based system for managing legal service delivery, billing, and payments.
;; Enables transparent tracking of attorney-client relationships, time-based billing,
;; automated invoice generation, retainer management, and secure payment processing
;; with platform fee distribution.

;; Platform administrator principal
(define-constant contract-owner tx-sender)

;; Authorization error codes
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-NOT-PLATFORM-OWNER (err u101))

;; Entity validation error codes
(define-constant ERR-CLIENT-NOT-FOUND (err u200))
(define-constant ERR-CLIENT-ALREADY-EXISTS (err u201))
(define-constant ERR-CLIENT-INACTIVE (err u202))
(define-constant ERR-ATTORNEY-NOT-FOUND (err u203))
(define-constant ERR-ATTORNEY-ALREADY-EXISTS (err u204))
(define-constant ERR-ATTORNEY-INACTIVE (err u205))
(define-constant ERR-CASE-NOT-FOUND (err u206))
(define-constant ERR-CASE-ALREADY-EXISTS (err u207))
(define-constant ERR-CASE-CLOSED (err u208))

;; Financial transaction error codes
(define-constant ERR-INVALID-AMOUNT (err u300))
(define-constant ERR-INVALID-RATE (err u301))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u302))
(define-constant ERR-INVOICE-NOT-FOUND (err u303))
(define-constant ERR-INVOICE-PAID (err u304))
(define-constant ERR-INVOICE-CANCELLED (err u305))
(define-constant ERR-PAYMENT-OVERDUE (err u306))
(define-constant ERR-INVALID-FEE (err u307))
(define-constant ERR-INVALID-RETAINER (err u308))
(define-constant ERR-INSUFFICIENT-BALANCE (err u309))

;; Time tracking error codes
(define-constant ERR-TIME-ENTRY-NOT-FOUND (err u400))
(define-constant ERR-INVALID-DURATION (err u401))
(define-constant ERR-ALREADY-INVOICED (err u402))
(define-constant ERR-INVALID-BILLABLE-FLAG (err u403))

;; Input validation error codes
(define-constant ERR-INVALID-EMAIL (err u500))
(define-constant ERR-INVALID-NAME (err u501))
(define-constant ERR-INVALID-SPECIALIZATION (err u502))
(define-constant ERR-INVALID-TITLE (err u503))
(define-constant ERR-INVALID-DESCRIPTION (err u504))
(define-constant ERR-INVALID-STATUS (err u505))
(define-constant ERR-INVALID-DUE-DATE (err u506))
(define-constant ERR-INVALID-PRINCIPAL (err u507))
(define-constant ERR-MISSING-FIELD (err u508))

;; Business rule constants for billing rates
(define-constant min-hourly-rate u50)
(define-constant max-hourly-rate u10000)
(define-constant min-billable-minutes u1)
(define-constant max-daily-minutes u1440)
(define-constant default-platform-fee u5)
(define-constant max-platform-fee u20)

;; Mathematical constants for calculations
(define-constant minutes-per-hour u60)
(define-constant percentage-base u100)
(define-constant precision-multiplier u100)
(define-constant billing-divisor u6000)

;; Sequential ID generators for all entity types
(define-data-var next-client-id uint u1)
(define-data-var next-attorney-id uint u1)
(define-data-var next-time-id uint u1)
(define-data-var next-invoice-id uint u1)
(define-data-var next-case-id uint u1)
(define-data-var next-payment-id uint u1)
(define-data-var platform-fee-percentage uint default-platform-fee)

;; Client registry with account balances
(define-map clients 
    uint 
    {
        name: (string-ascii 100),
        wallet: principal,
        active: bool,
        registered-at: uint,
        balance: uint
    }
)

;; Attorney registry with billing rates and earnings
(define-map attorneys 
    uint 
    {
        name: (string-ascii 100),
        wallet: principal,
        hourly-rate: uint,
        specialization: (string-ascii 50),
        active: bool,
        registered-at: uint,
        total-earned: uint
    }
)

;; Case records linking clients with attorneys
(define-map cases
    uint
    {
        client-id: uint,
        attorney-id: uint,
        title: (string-ascii 200),
        description: (string-ascii 500),
        status: (string-ascii 20),
        created-at: uint,
        updated-at: uint,
        total-billed: uint
    }
)

;; Time tracking for billable work
(define-map time-entries 
    uint 
    {
        case-id: uint,
        attorney-id: uint,
        client-id: uint,
        description: (string-ascii 500),
        minutes: uint,
        rate: uint,
        amount: uint,
        logged-at: uint,
        billable: bool,
        invoiced: bool
    }
)

;; Invoice records for billing clients
(define-map invoices 
    uint 
    {
        client-id: uint,
        attorney-id: uint,
        case-id: uint,
        total: uint,
        paid: uint,
        status: (string-ascii 20),
        due-at: uint,
        created-at: uint,
        paid-at: (optional uint)
    }
)

;; Payment transaction history with fee breakdown
(define-map payments
    uint
    {
        invoice-id: uint,
        client-id: uint,
        attorney-id: uint,
        gross-amount: uint,
        platform-fee: uint,
        net-amount: uint,
        processed-at: uint
    }
)

;; Retainer agreements between clients and attorneys
(define-map retainers
    { client-id: uint, attorney-id: uint }
    {
        initial-deposit: uint,
        current-balance: uint,
        active: bool,
        created-at: uint
    }
)

;; Retrieve client information by ID
(define-read-only (get-client (client-id uint))
    (map-get? clients client-id)
)

;; Retrieve attorney information by ID
(define-read-only (get-attorney (attorney-id uint))
    (map-get? attorneys attorney-id)
)

;; Retrieve case information by ID
(define-read-only (get-case (case-id uint))
    (map-get? cases case-id)
)

;; Retrieve time entry by ID
(define-read-only (get-time-entry (entry-id uint))
    (map-get? time-entries entry-id)
)

;; Retrieve invoice by ID
(define-read-only (get-invoice (invoice-id uint))
    (map-get? invoices invoice-id)
)

;; Get current platform fee percentage
(define-read-only (get-platform-fee)
    (var-get platform-fee-percentage)
)

;; Calculate billable amount from minutes and hourly rate
(define-read-only (calculate-bill-amount (minutes uint) (rate uint))
    (let ((minutes-precise (* minutes precision-multiplier)))
        (/ (* minutes-precise rate) billing-divisor)
    )
)

;; Retrieve retainer agreement details
(define-read-only (get-retainer (client-id uint) (attorney-id uint))
    (map-get? retainers { 
        client-id: client-id, 
        attorney-id: attorney-id 
    })
)

;; Check if client account is active
(define-read-only (is-client-active (client-id uint))
    (match (get-client client-id)
        client-data (get active client-data)
        false
    )
)

;; Check if attorney account is active
(define-read-only (is-attorney-active (attorney-id uint))
    (match (get-attorney attorney-id)
        attorney-data (get active attorney-data)
        false
    )
)

;; Retrieve payment transaction by ID
(define-read-only (get-payment (payment-id uint))
    (map-get? payments payment-id)
)

;; Get comprehensive platform statistics
(define-read-only (get-platform-stats)
    {
        total-clients: (- (var-get next-client-id) u1),
        total-attorneys: (- (var-get next-attorney-id) u1),
        total-cases: (- (var-get next-case-id) u1),
        total-invoices: (- (var-get next-invoice-id) u1),
        total-time-entries: (- (var-get next-time-id) u1),
        total-payments: (- (var-get next-payment-id) u1),
        platform-fee: (var-get platform-fee-percentage)
    }
)

;; Check if invoice is past its due date
(define-read-only (is-overdue (invoice-id uint))
    (match (get-invoice invoice-id)
        invoice-data (and 
                        (is-eq (get status invoice-data) "pending")
                        (< (get due-at invoice-data) block-height))
        false
    )
)

;; Get available retainer balance
(define-read-only (get-retainer-balance (client-id uint) (attorney-id uint))
    (match (get-retainer client-id attorney-id)
        retainer-data (get current-balance retainer-data)
        u0
    )
)

;; Get total earnings for attorney
(define-read-only (get-attorney-earnings (attorney-id uint))
    (match (get-attorney attorney-id)
        attorney-data (get total-earned attorney-data)
        u0
    )
)

;; Get billing details for time entry
(define-read-only (get-time-billing-info (time-id uint))
    (match (get-time-entry time-id)
        time-data {
            is-billable: (get billable time-data),
            is-invoiced: (get invoiced time-data),
            amount: (get amount time-data)
        }
        {
            is-billable: false,
            is-invoiced: false,
            amount: u0
        }
    )
)

;; Validate hourly rate within acceptable range
(define-private (valid-rate (rate uint))
    (and (>= rate min-hourly-rate) 
         (<= rate max-hourly-rate))
)

;; Validate time duration within acceptable range
(define-private (valid-duration (minutes uint))
    (and (>= minutes min-billable-minutes) 
         (<= minutes max-daily-minutes))
)

;; Validate name format and length
(define-private (valid-name (name (string-ascii 100)))
    (and (> (len name) u1) 
         (< (len name) u100))
)

;; Validate specialization field length
(define-private (valid-specialization (spec (string-ascii 50)))
    (and (> (len spec) u1) 
         (< (len spec) u50))
)

;; Validate case title length
(define-private (valid-title (title (string-ascii 200)))
    (and (> (len title) u1) 
         (< (len title) u200))
)

;; Validate description length
(define-private (valid-description (desc (string-ascii 500)))
    (and (> (len desc) u1) 
         (< (len desc) u500))
)

;; Validate principal address is not zero address
(define-private (valid-principal (address principal))
    (not (is-eq address 'SP000000000000000000002Q6VF78))
)

;; Check if caller is contract owner
(define-private (is-owner)
    (is-eq tx-sender contract-owner)
)

;; Validate case status value
(define-private (valid-case-status (status (string-ascii 20)))
    (or (is-eq status "active") 
        (or (is-eq status "closed") 
            (is-eq status "pending")))
)

;; Validate invoice status value
(define-private (valid-invoice-status (status (string-ascii 20)))
    (or (is-eq status "pending") 
        (or (is-eq status "paid") 
            (or (is-eq status "overdue") 
                (is-eq status "cancelled"))))
)

;; Validate case ID exists
(define-private (valid-case-id (case-id uint))
    (and (>= case-id u1) 
         (< case-id (var-get next-case-id)))
)

;; Validate client ID exists
(define-private (valid-client-id (client-id uint))
    (and (>= client-id u1) 
         (< client-id (var-get next-client-id)))
)

;; Validate attorney ID exists
(define-private (valid-attorney-id (attorney-id uint))
    (and (>= attorney-id u1) 
         (< attorney-id (var-get next-attorney-id)))
)

;; Register new client in the system
(define-public (register-client 
    (client-name (string-ascii 100)) 
    (client-wallet principal))
    (let ((new-id (var-get next-client-id)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-name client-name) ERR-INVALID-NAME)
        (asserts! (valid-principal client-wallet) ERR-INVALID-PRINCIPAL)
        (asserts! (is-none (map-get? clients new-id)) ERR-CLIENT-ALREADY-EXISTS)
        
        (map-set clients new-id {
            name: client-name,
            wallet: client-wallet,
            active: true,
            registered-at: block-height,
            balance: u0
        })
        
        (var-set next-client-id (+ new-id u1))
        (ok new-id)
    )
)

;; Register new attorney with billing rate and specialization
(define-public (register-attorney 
    (attorney-name (string-ascii 100)) 
    (attorney-wallet principal) 
    (billing-rate uint) 
    (attorney-specialization (string-ascii 50)))
    (let ((new-id (var-get next-attorney-id)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-name attorney-name) ERR-INVALID-NAME)
        (asserts! (valid-principal attorney-wallet) ERR-INVALID-PRINCIPAL)
        (asserts! (valid-specialization attorney-specialization) ERR-INVALID-SPECIALIZATION)
        (asserts! (valid-rate billing-rate) ERR-INVALID-RATE)
        (asserts! (is-none (map-get? attorneys new-id)) ERR-ATTORNEY-ALREADY-EXISTS)
        
        (map-set attorneys new-id {
            name: attorney-name,
            wallet: attorney-wallet,
            hourly-rate: billing-rate,
            specialization: attorney-specialization,
            active: true,
            registered-at: block-height,
            total-earned: u0
        })
        
        (var-set next-attorney-id (+ new-id u1))
        (ok new-id)
    )
)

;; Create new legal case
(define-public (create-case 
    (client-id uint) 
    (attorney-id uint) 
    (case-title (string-ascii 200)) 
    (case-desc (string-ascii 500)))
    (let ((new-id (var-get next-case-id)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (get-client client-id)) ERR-CLIENT-NOT-FOUND)
        (asserts! (is-some (get-attorney attorney-id)) ERR-ATTORNEY-NOT-FOUND)
        (asserts! (is-client-active client-id) ERR-CLIENT-INACTIVE)
        (asserts! (is-attorney-active attorney-id) ERR-ATTORNEY-INACTIVE)
        (asserts! (valid-title case-title) ERR-INVALID-TITLE)
        (asserts! (valid-description case-desc) ERR-INVALID-DESCRIPTION)
        
        (map-set cases new-id {
            client-id: client-id,
            attorney-id: attorney-id,
            title: case-title,
            description: case-desc,
            status: "active",
            created-at: block-height,
            updated-at: block-height,
            total-billed: u0
        })
        
        (var-set next-case-id (+ new-id u1))
        (ok new-id)
    )
)

;; Log billable time for a case
(define-public (log-time 
    (case-id uint) 
    (attorney-id uint) 
    (work-desc (string-ascii 500)) 
    (work-minutes uint) 
    (is-billable bool))
    (let ((new-id (var-get next-time-id))
          (case-info (unwrap! (get-case case-id) ERR-CASE-NOT-FOUND))
          (attorney-info (unwrap! (get-attorney attorney-id) ERR-ATTORNEY-NOT-FOUND))
          (client-id (get client-id case-info))
          (rate (get hourly-rate attorney-info))
          (bill-amount (calculate-bill-amount work-minutes rate)))
        
        (asserts! (or (is-owner) 
                      (is-eq tx-sender (get wallet attorney-info))) 
                  ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-duration work-minutes) ERR-INVALID-DURATION)
        (asserts! (valid-description work-desc) ERR-INVALID-DESCRIPTION)
        (asserts! (is-eq (get attorney-id case-info) attorney-id) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq (get status case-info) "closed")) ERR-CASE-CLOSED)
        
        (map-set time-entries new-id {
            case-id: case-id,
            attorney-id: attorney-id,
            client-id: client-id,
            description: work-desc,
            minutes: work-minutes,
            rate: rate,
            amount: bill-amount,
            logged-at: block-height,
            billable: is-billable,
            invoiced: false
        })
        
        (var-set next-time-id (+ new-id u1))
        (ok new-id)
    )
)

;; Create invoice for client
(define-public (create-invoice 
    (client-id uint) 
    (attorney-id uint) 
    (case-id uint) 
    (total-amount uint)
    (due-in-blocks uint))
    (let ((new-id (var-get next-invoice-id))
          (due-date (+ block-height due-in-blocks)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (get-client client-id)) ERR-CLIENT-NOT-FOUND)
        (asserts! (is-some (get-attorney attorney-id)) ERR-ATTORNEY-NOT-FOUND)
        (asserts! (is-some (get-case case-id)) ERR-CASE-NOT-FOUND)
        (asserts! (> due-in-blocks u0) ERR-INVALID-DUE-DATE)
        (asserts! (> total-amount u0) ERR-INVALID-AMOUNT)
        
        (map-set invoices new-id {
            client-id: client-id,
            attorney-id: attorney-id,
            case-id: case-id,
            total: total-amount,
            paid: u0,
            status: "pending",
            due-at: due-date,
            created-at: block-height,
            paid-at: none
        })
        
        (var-set next-invoice-id (+ new-id u1))
        (ok new-id)
    )
)

;; Process payment for invoice with platform fee
(define-public (pay-invoice (invoice-id uint) (payment-amount uint))
    (let ((invoice-info (unwrap! (get-invoice invoice-id) ERR-INVOICE-NOT-FOUND))
          (client-info (unwrap! (get-client (get client-id invoice-info)) 
                                        ERR-CLIENT-NOT-FOUND))
          (attorney-info (unwrap! (get-attorney (get attorney-id invoice-info))
                                       ERR-ATTORNEY-NOT-FOUND))
          (total (get total invoice-info))
          (fee (/ (* total (var-get platform-fee-percentage)) 
                                   percentage-base))
          (net-payment (- total fee))
          (new-id (var-get next-payment-id)))
        
        (asserts! (is-eq tx-sender (get wallet client-info)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status invoice-info) "pending") ERR-INVOICE-PAID)
        (asserts! (>= payment-amount total) ERR-INSUFFICIENT-PAYMENT)
        
        (try! (stx-transfer? net-payment tx-sender (get wallet attorney-info)))
        (try! (stx-transfer? fee tx-sender contract-owner))
        
        (map-set payments new-id {
            invoice-id: invoice-id,
            client-id: (get client-id invoice-info),
            attorney-id: (get attorney-id invoice-info),
            gross-amount: total,
            platform-fee: fee,
            net-amount: net-payment,
            processed-at: block-height
        })
        
        (map-set invoices invoice-id (merge invoice-info {
            paid: total,
            status: "paid",
            paid-at: (some block-height)
        }))
        
        (map-set attorneys (get attorney-id invoice-info) 
                 (merge attorney-info { 
                     total-earned: (+ (get total-earned attorney-info) net-payment)
                 }))
        
        (var-set next-payment-id (+ new-id u1))
        (ok true)
    )
)

;; Create retainer agreement with initial deposit
(define-public (create-retainer 
    (client-id uint) 
    (attorney-id uint) 
    (deposit-amount uint))
    (let ((client-info (unwrap! (get-client client-id) ERR-CLIENT-NOT-FOUND))
          (attorney-info (unwrap! (get-attorney attorney-id) ERR-ATTORNEY-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get wallet client-info)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-client-active client-id) ERR-CLIENT-INACTIVE)
        (asserts! (is-attorney-active attorney-id) ERR-ATTORNEY-INACTIVE)
        (asserts! (> deposit-amount u0) ERR-INVALID-RETAINER)
        
        (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))
        
        (map-set retainers 
            { client-id: client-id, attorney-id: attorney-id }
            {
                initial-deposit: deposit-amount,
                current-balance: deposit-amount,
                active: true,
                created-at: block-height
            }
        )
        (ok true)
    )
)

;; Deduct from retainer balance
(define-public (deduct-retainer 
    (client-id uint) 
    (attorney-id uint) 
    (deduction uint))
    (let ((retainer-info (unwrap! (get-retainer client-id attorney-id) 
                                      ERR-CLIENT-NOT-FOUND))
          (balance (get current-balance retainer-info)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= balance deduction) ERR-INSUFFICIENT-BALANCE)
        (asserts! (get active retainer-info) ERR-CLIENT-INACTIVE)
        
        (try! (as-contract (stx-transfer? deduction tx-sender 
                                         (get wallet (unwrap! (get-attorney attorney-id) 
                                                                      ERR-ATTORNEY-NOT-FOUND)))))
        
        (map-set retainers 
            { client-id: client-id, attorney-id: attorney-id }
            (merge retainer-info { 
                current-balance: (- balance deduction)
            }))
        (ok true)
    )
)

;; Update case status
(define-public (update-case-status (case-id uint) (new-status (string-ascii 20)))
    (let ((case-info (unwrap! (get-case case-id) ERR-CASE-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-case-id case-id) ERR-CASE-NOT-FOUND)
        (asserts! (valid-case-status new-status) ERR-INVALID-STATUS)
        
        (map-set cases case-id 
                 (merge case-info { 
                     status: new-status,
                     updated-at: block-height 
                 }))
        (ok true)
    )
)

;; Update attorney hourly rate
(define-public (update-rate (attorney-id uint) (new-rate uint))
    (let ((attorney-info (unwrap! (get-attorney attorney-id) ERR-ATTORNEY-NOT-FOUND)))
        (asserts! (or (is-owner) 
                      (is-eq tx-sender (get wallet attorney-info))) 
                  ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-rate new-rate) ERR-INVALID-RATE)
        
        (map-set attorneys attorney-id 
                 (merge attorney-info { hourly-rate: new-rate }))
        (ok true)
    )
)

;; Mark invoice as overdue
(define-public (mark-overdue (invoice-id uint))
    (let ((invoice-info (unwrap! (get-invoice invoice-id) ERR-INVOICE-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status invoice-info) "pending") ERR-INVALID-STATUS)
        (asserts! (< (get due-at invoice-info) block-height) ERR-INVALID-DUE-DATE)
        
        (map-set invoices invoice-id 
                 (merge invoice-info { status: "overdue" }))
        (ok true)
    )
)

;; Update platform fee percentage
(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-fee max-platform-fee) ERR-INVALID-FEE)
        (asserts! (>= new-fee u0) ERR-INVALID-FEE)
        
        (var-set platform-fee-percentage new-fee)
        (ok true)
    )
)

;; Withdraw attorney earnings
(define-public (withdraw-earnings (attorney-id uint) (amount uint))
    (let ((attorney-info (unwrap! (get-attorney attorney-id) ERR-ATTORNEY-NOT-FOUND))
          (earnings (get total-earned attorney-info)))
        (asserts! (is-eq tx-sender (get wallet attorney-info)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (>= earnings amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        (try! (as-contract (stx-transfer? amount tx-sender (get wallet attorney-info))))
        
        (map-set attorneys attorney-id 
                 (merge attorney-info { 
                     total-earned: (- earnings amount)
                 }))
        (ok true)
    )
)

;; Deactivate client account
(define-public (deactivate-client (client-id uint))
    (let ((client-info (unwrap! (get-client client-id) ERR-CLIENT-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-client-id client-id) ERR-CLIENT-NOT-FOUND)
        
        (map-set clients client-id 
                 (merge client-info { active: false }))
        (ok true)
    )
)

;; Deactivate attorney account
(define-public (deactivate-attorney (attorney-id uint))
    (let ((attorney-info (unwrap! (get-attorney attorney-id) ERR-ATTORNEY-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-attorney-id attorney-id) ERR-ATTORNEY-NOT-FOUND)
        
        (map-set attorneys attorney-id 
                 (merge attorney-info { active: false }))
        (ok true)
    )
)

;; Mark time entries as invoiced in batch
(define-public (mark-time-invoiced (time-ids (list 50 uint)) (invoice-id uint))
    (let ((invoice-info (unwrap! (get-invoice invoice-id) ERR-INVOICE-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status invoice-info) "pending") ERR-INVOICE-PAID)
        
        (fold process-time-invoice time-ids (ok true))
    )
)

;; Helper to mark single time entry as invoiced
(define-private (process-time-invoice (time-id uint) (prev-result (response bool uint)))
    (match prev-result
        success (match (get-time-entry time-id)
                    time-info (if (get invoiced time-info)
                                        ERR-ALREADY-INVOICED
                                        (begin
                                            (map-set time-entries time-id 
                                                     (merge time-info { invoiced: true }))
                                            (ok true)
                                        ))
                    ERR-TIME-ENTRY-NOT-FOUND
                )
        error-code prev-result
    )
)

;; Add funds to retainer
(define-public (add-retainer-funds 
    (client-id uint) 
    (attorney-id uint) 
    (additional uint))
    (let ((client-info (unwrap! (get-client client-id) ERR-CLIENT-NOT-FOUND))
          (retainer-info (unwrap! (get-retainer client-id attorney-id) 
                                      ERR-CLIENT-NOT-FOUND))
          (balance (get current-balance retainer-info)))
        (asserts! (is-eq tx-sender (get wallet client-info)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> additional u0) ERR-INVALID-AMOUNT)
        (asserts! (get active retainer-info) ERR-CLIENT-INACTIVE)
        
        (try! (stx-transfer? additional tx-sender (as-contract tx-sender)))
        
        (map-set retainers 
            { client-id: client-id, attorney-id: attorney-id }
            (merge retainer-info { 
                current-balance: (+ balance additional)
            }))
        (ok true)
    )
)

;; Increment case billing total
(define-public (add-case-billing (case-id uint) (additional uint))
    (let ((case-info (unwrap! (get-case case-id) ERR-CASE-NOT-FOUND))
          (current-total (get total-billed case-info)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-case-id case-id) ERR-CASE-NOT-FOUND)
        (asserts! (> additional u0) ERR-INVALID-AMOUNT)
        
        (map-set cases case-id 
                 (merge case-info { 
                     total-billed: (+ current-total additional),
                     updated-at: block-height
                 }))
        (ok true)
    )
)

;; Cancel pending invoice
(define-public (cancel-invoice (invoice-id uint))
    (let ((invoice-info (unwrap! (get-invoice invoice-id) ERR-INVOICE-NOT-FOUND)))
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-eq (get status invoice-info) "pending") ERR-INVOICE-PAID)
        
        (map-set invoices invoice-id 
                 (merge invoice-info { status: "cancelled" }))
        (ok true)
    )
)

;; Terminate retainer and refund balance
(define-public (terminate-retainer 
    (client-id uint) 
    (attorney-id uint))
    (let ((retainer-info (unwrap! (get-retainer client-id attorney-id) 
                                      ERR-CLIENT-NOT-FOUND))
          (balance (get current-balance retainer-info))
          (client-info (unwrap! (get-client client-id) ERR-CLIENT-NOT-FOUND)))
        (asserts! (or (is-owner)
                      (is-eq tx-sender (get wallet client-info))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (get active retainer-info) ERR-CLIENT-INACTIVE)
        
        (if (> balance u0)
            (try! (as-contract (stx-transfer? balance tx-sender (get wallet client-info))))
            true
        )
        
        (map-set retainers 
            { client-id: client-id, attorney-id: attorney-id }
            (merge retainer-info { 
                active: false,
                current-balance: u0
            }))
        (ok true)
    )
)

;; Update time entry description
(define-public (update-time-description (time-id uint) (new-desc (string-ascii 500)))
    (let ((time-info (unwrap! (get-time-entry time-id) ERR-TIME-ENTRY-NOT-FOUND))
          (attorney-info (unwrap! (get-attorney (get attorney-id time-info)) ERR-ATTORNEY-NOT-FOUND)))
        (asserts! (or (is-owner)
                      (is-eq tx-sender (get wallet attorney-info))) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (get invoiced time-info)) ERR-ALREADY-INVOICED)
        (asserts! (valid-description new-desc) ERR-INVALID-DESCRIPTION)
        
        (map-set time-entries time-id 
                 (merge time-info { description: new-desc }))
        (ok true)
    )
)

;; Emergency withdrawal of contract funds
(define-public (emergency-withdraw (recipient principal))
    (begin
        (asserts! (is-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (valid-principal recipient) ERR-INVALID-PRINCIPAL)
        (try! (as-contract (stx-transfer? (stx-get-balance tx-sender) tx-sender recipient)))
        (ok true)
    )
)