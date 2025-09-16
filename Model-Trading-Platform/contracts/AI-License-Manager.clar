;; AI Model Marketplace - Decentralized Platform for AI Model Licensing Contract
;; A comprehensive blockchain-based marketplace enabling creators to monetize AI models
;; through secure licensing, automated payments, and transparent revenue sharing

;; Contract administration and error handling constants
(define-constant marketplace-administrator tx-sender)
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-RESOURCE-NOT-FOUND (err u101))
(define-constant ERR-DUPLICATE-RESOURCE (err u102))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u103))
(define-constant ERR-LICENSE-EXPIRED (err u104))
(define-constant ERR-ACCESS-DENIED (err u105))
(define-constant ERR-INVALID-PARAMETERS (err u106))
(define-constant ERR-SERVICE-UNAVAILABLE (err u107))
(define-constant ERR-PAYMENT-TRANSFER-FAILED (err u108))

;; Platform configuration and business logic constants
(define-constant standard-platform-commission u250) ;; 2.5% commission rate
(define-constant minimum-license-duration-blocks u144) ;; 1 day in blocks
(define-constant maximum-license-duration-blocks u52560) ;; 1 year in blocks
(define-constant maximum-platform-commission u1000) ;; 10% maximum commission
(define-constant minimum-model-license-price u1000) ;; minimum pricing threshold
(define-constant commission-calculation-basis u10000) ;; basis points for calculations
(define-constant maximum-model-file-size u1000000000) ;; 1GB storage limit
(define-constant maximum-accuracy-percentage u10000) ;; 100% in basis points

;; Core marketplace data structures for AI model management
(define-map registered-ai-models
  { ai-model-identifier: uint }
  {
    model-creator-address: principal,
    model-display-title: (string-ascii 64),
    model-description-text: (string-ascii 256),
    license-price-amount: uint,
    license-duration-blocks: uint,
    model-availability-status: bool,
    model-registration-block: uint,
    total-license-sales-count: uint
  }
)

;; Active licensing records and user permissions
(define-map active-model-licenses
  { ai-model-identifier: uint, license-holder-address: principal }
  {
    license-expiration-block: uint,
    license-purchase-block: uint,
    license-payment-amount: uint,
    license-active-status: bool
  }
)

;; Technical specifications and metadata for AI models
(define-map model-technical-specifications
  { ai-model-identifier: uint }
  {
    model-version-string: (string-ascii 16),
    model-file-hash-digest: (string-ascii 64),
    model-file-size-bytes: uint,
    model-accuracy-percentage: uint
  }
)

;; Financial tracking and revenue analytics
(define-map model-financial-metrics
  { ai-model-identifier: uint }
  {
    cumulative-revenue-amount: uint,
    active-license-count: uint,
    platform-commission-collected: uint
  }
)

;; Global marketplace state and configuration
(define-data-var next-available-model-id uint u1)
(define-data-var current-commission-rate uint standard-platform-commission)
(define-data-var marketplace-operational-status bool true)
(define-data-var total-marketplace-transaction-volume uint u0)
(define-data-var total-registered-models-count uint u0)

;; Public read functions for querying marketplace data
(define-read-only (get-ai-model-details (ai-model-identifier uint))
  (map-get? registered-ai-models { ai-model-identifier: ai-model-identifier })
)

(define-read-only (get-user-license-details (ai-model-identifier uint) (license-holder-address principal))
  (map-get? active-model-licenses { ai-model-identifier: ai-model-identifier, license-holder-address: license-holder-address })
)

(define-read-only (get-model-technical-details (ai-model-identifier uint))
  (map-get? model-technical-specifications { ai-model-identifier: ai-model-identifier })
)

(define-read-only (get-model-revenue-metrics (ai-model-identifier uint))
  (map-get? model-financial-metrics { ai-model-identifier: ai-model-identifier })
)

(define-read-only (verify-license-validity (ai-model-identifier uint) (license-holder-address principal))
  (match (get-user-license-details ai-model-identifier license-holder-address)
    license-information (and (>= (get license-expiration-block license-information) block-height) (get license-active-status license-information))
    false
  )
)

(define-read-only (calculate-platform-commission (transaction-amount uint))
  (/ (* transaction-amount (var-get current-commission-rate)) commission-calculation-basis)
)

(define-read-only (get-marketplace-statistics)
  {
    total-registered-models-count: (var-get total-registered-models-count),
    total-marketplace-transaction-volume: (var-get total-marketplace-transaction-volume),
    current-commission-rate: (var-get current-commission-rate),
    marketplace-operational-status: (var-get marketplace-operational-status)
  }
)

;; Internal validation and authorization functions
(define-private (verify-administrator-privileges)
  (is-eq tx-sender marketplace-administrator)
)

(define-private (verify-model-creator-authorization (ai-model-identifier uint))
  (match (get-ai-model-details ai-model-identifier)
    model-information (is-eq tx-sender (get model-creator-address model-information))
    false
  )
)

(define-private (validate-license-duration-parameter (license-duration-blocks uint))
  (and (>= license-duration-blocks minimum-license-duration-blocks) (<= license-duration-blocks maximum-license-duration-blocks))
)

(define-private (validate-description-string-input (description-input (string-ascii 256)))
  (and 
    (> (len description-input) u0) 
    (< (len description-input) u257)
    (is-eq (len description-input) (len (unwrap-panic (as-max-len? description-input u256))))
  )
)

(define-private (validate-title-string-input (title-input (string-ascii 64)))
  (and 
    (> (len title-input) u0) 
    (< (len title-input) u65)
    (is-eq (len title-input) (len (unwrap-panic (as-max-len? title-input u64))))
  )
)

(define-private (validate-file-hash-format (file-hash-input (string-ascii 64)))
  (and 
    (is-eq (len file-hash-input) u64)
    (> (len file-hash-input) u0)
  )
)

(define-private (validate-version-string-format (version-input (string-ascii 16)))
  (and 
    (> (len version-input) u0) 
    (< (len version-input) u17)
    (is-eq (len version-input) (len (unwrap-panic (as-max-len? version-input u16))))
  )
)

(define-private (validate-file-size-constraints (file-size-bytes uint))
  (and (> file-size-bytes u0) (<= file-size-bytes maximum-model-file-size))
)

(define-private (validate-accuracy-percentage (accuracy-percentage uint))
  (<= accuracy-percentage maximum-accuracy-percentage)
)

(define-private (validate-model-identifier (ai-model-identifier uint))
  (and 
    (> ai-model-identifier u0) 
    (< ai-model-identifier (var-get next-available-model-id))
  )
)

(define-private (update-model-revenue-tracking (ai-model-identifier uint) (transaction-amount uint))
  (let (
    (existing-revenue-data (default-to 
      { cumulative-revenue-amount: u0, active-license-count: u0, platform-commission-collected: u0 }
      (get-model-revenue-metrics ai-model-identifier)))
    (calculated-commission-amount (calculate-platform-commission transaction-amount))
  )
    (map-set model-financial-metrics
      { ai-model-identifier: ai-model-identifier }
      {
        cumulative-revenue-amount: (+ (get cumulative-revenue-amount existing-revenue-data) transaction-amount),
        active-license-count: (+ (get active-license-count existing-revenue-data) u1),
        platform-commission-collected: (+ (get platform-commission-collected existing-revenue-data) calculated-commission-amount)
      }
    )
    (var-set total-marketplace-transaction-volume (+ (var-get total-marketplace-transaction-volume) transaction-amount))
  )
)

;; AI model registration and publishing functionality
(define-public (register-new-ai-model
    (model-display-title (string-ascii 64))
    (model-description-text (string-ascii 256))
    (license-price-amount uint)
    (license-duration-blocks uint)
    (model-version-string (string-ascii 16))
    (model-file-hash-digest (string-ascii 64))
    (model-file-size-bytes uint)
    (model-accuracy-percentage uint))
  (let ((new-model-identifier (var-get next-available-model-id)))
    (asserts! (var-get marketplace-operational-status) ERR-SERVICE-UNAVAILABLE)
    (asserts! (>= license-price-amount minimum-model-license-price) ERR-INVALID-PARAMETERS)
    (asserts! (validate-license-duration-parameter license-duration-blocks) ERR-INVALID-PARAMETERS)
    (asserts! (validate-title-string-input model-display-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description-string-input model-description-text) ERR-INVALID-PARAMETERS)
    (asserts! (validate-version-string-format model-version-string) ERR-INVALID-PARAMETERS)
    (asserts! (validate-file-hash-format model-file-hash-digest) ERR-INVALID-PARAMETERS)
    (asserts! (validate-file-size-constraints model-file-size-bytes) ERR-INVALID-PARAMETERS)
    (asserts! (validate-accuracy-percentage model-accuracy-percentage) ERR-INVALID-PARAMETERS)
    
    (map-set registered-ai-models
      { ai-model-identifier: new-model-identifier }
      {
        model-creator-address: tx-sender,
        model-display-title: model-display-title,
        model-description-text: model-description-text,
        license-price-amount: license-price-amount,
        license-duration-blocks: license-duration-blocks,
        model-availability-status: true,
        model-registration-block: block-height,
        total-license-sales-count: u0
      }
    )
    
    (map-set model-technical-specifications
      { ai-model-identifier: new-model-identifier }
      {
        model-version-string: model-version-string,
        model-file-hash-digest: model-file-hash-digest,
        model-file-size-bytes: model-file-size-bytes,
        model-accuracy-percentage: model-accuracy-percentage
      }
    )
    
    (map-set model-financial-metrics
      { ai-model-identifier: new-model-identifier }
      { cumulative-revenue-amount: u0, active-license-count: u0, platform-commission-collected: u0 }
    )
    
    (var-set next-available-model-id (+ new-model-identifier u1))
    (var-set total-registered-models-count (+ (var-get total-registered-models-count) u1))
    
    (ok new-model-identifier)
  )
)

;; License purchase and acquisition functionality
(define-public (purchase-model-license (ai-model-identifier uint))
  (let (
    (model-information (unwrap! (get-ai-model-details ai-model-identifier) ERR-RESOURCE-NOT-FOUND))
    (required-license-payment (get license-price-amount model-information))
    (calculated-commission-fee (calculate-platform-commission required-license-payment))
    (creator-payment-amount (- required-license-payment calculated-commission-fee))
    (license-expiration-block (+ block-height (get license-duration-blocks model-information)))
  )
    (asserts! (var-get marketplace-operational-status) ERR-SERVICE-UNAVAILABLE)
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    (asserts! (get model-availability-status model-information) ERR-SERVICE-UNAVAILABLE)
    (asserts! (not (verify-license-validity ai-model-identifier tx-sender)) ERR-DUPLICATE-RESOURCE)
    (asserts! (not (is-eq tx-sender (get model-creator-address model-information))) ERR-INVALID-PARAMETERS)
    
    (try! (stx-transfer? creator-payment-amount tx-sender (get model-creator-address model-information)))
    (try! (stx-transfer? calculated-commission-fee tx-sender marketplace-administrator))
    
    (map-set active-model-licenses
      { ai-model-identifier: ai-model-identifier, license-holder-address: tx-sender }
      {
        license-expiration-block: license-expiration-block,
        license-purchase-block: block-height,
        license-payment-amount: required-license-payment,
        license-active-status: true
      }
    )
    
    (map-set registered-ai-models
      { ai-model-identifier: ai-model-identifier }
      (merge model-information { total-license-sales-count: (+ (get total-license-sales-count model-information) u1) })
    )
    
    (update-model-revenue-tracking ai-model-identifier required-license-payment)
    
    (ok license-expiration-block)
  )
)

;; License renewal and extension functionality
(define-public (renew-existing-license (ai-model-identifier uint))
  (let (
    (model-information (unwrap! (get-ai-model-details ai-model-identifier) ERR-RESOURCE-NOT-FOUND))
    (current-license-data (unwrap! (get-user-license-details ai-model-identifier tx-sender) ERR-RESOURCE-NOT-FOUND))
    (renewal-payment-amount (get license-price-amount model-information))
    (calculated-commission-fee (calculate-platform-commission renewal-payment-amount))
    (creator-payment-amount (- renewal-payment-amount calculated-commission-fee))
    (new-license-expiration-block (+ block-height (get license-duration-blocks model-information)))
  )
    (asserts! (var-get marketplace-operational-status) ERR-SERVICE-UNAVAILABLE)
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    (asserts! (get model-availability-status model-information) ERR-SERVICE-UNAVAILABLE)
    (asserts! (get license-active-status current-license-data) ERR-LICENSE-EXPIRED)
    
    (try! (stx-transfer? creator-payment-amount tx-sender (get model-creator-address model-information)))
    (try! (stx-transfer? calculated-commission-fee tx-sender marketplace-administrator))
    
    (map-set active-model-licenses
      { ai-model-identifier: ai-model-identifier, license-holder-address: tx-sender }
      (merge current-license-data { license-expiration-block: new-license-expiration-block })
    )
    
    (update-model-revenue-tracking ai-model-identifier renewal-payment-amount)
    
    (ok new-license-expiration-block)
  )
)

;; Model management and modification functions
(define-public (update-model-information
    (ai-model-identifier uint)
    (model-display-title (string-ascii 64))
    (model-description-text (string-ascii 256))
    (license-price-amount uint))
  (let ((existing-model-data (unwrap! (get-ai-model-details ai-model-identifier) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-model-creator-authorization ai-model-identifier) ERR-ACCESS-DENIED)
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    (asserts! (>= license-price-amount minimum-model-license-price) ERR-INVALID-PARAMETERS)
    (asserts! (validate-title-string-input model-display-title) ERR-INVALID-PARAMETERS)
    (asserts! (validate-description-string-input model-description-text) ERR-INVALID-PARAMETERS)
    
    (map-set registered-ai-models
      { ai-model-identifier: ai-model-identifier }
      (merge existing-model-data {
        model-display-title: model-display-title,
        model-description-text: model-description-text,
        license-price-amount: license-price-amount
      })
    )
    
    (ok true)
  )
)

(define-public (toggle-model-availability-status (ai-model-identifier uint))
  (let ((existing-model-data (unwrap! (get-ai-model-details ai-model-identifier) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-model-creator-authorization ai-model-identifier) ERR-ACCESS-DENIED)
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    
    (map-set registered-ai-models
      { ai-model-identifier: ai-model-identifier }
      (merge existing-model-data { model-availability-status: (not (get model-availability-status existing-model-data)) })
    )
    
    (ok (not (get model-availability-status existing-model-data)))
  )
)

;; License transfer and ownership management
(define-public (transfer-license-ownership (ai-model-identifier uint) (new-license-holder principal))
  (let (
    (existing-license-data (unwrap! (get-user-license-details ai-model-identifier tx-sender) ERR-RESOURCE-NOT-FOUND))
    (license-transfer-fee u50000)
  )
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    (asserts! (get license-active-status existing-license-data) ERR-LICENSE-EXPIRED)
    (asserts! (>= (get license-expiration-block existing-license-data) block-height) ERR-LICENSE-EXPIRED)
    (asserts! (not (is-eq tx-sender new-license-holder)) ERR-INVALID-PARAMETERS)
    (asserts! (is-none (get-user-license-details ai-model-identifier new-license-holder)) ERR-DUPLICATE-RESOURCE)
    
    (try! (stx-transfer? license-transfer-fee tx-sender marketplace-administrator))
    
    (map-delete active-model-licenses { ai-model-identifier: ai-model-identifier, license-holder-address: tx-sender })
    (map-set active-model-licenses { ai-model-identifier: ai-model-identifier, license-holder-address: new-license-holder } existing-license-data)
    
    (ok true)
  )
)

;; Batch operations for efficient processing
(define-public (batch-verify-user-licenses (model-identifier-list (list 5 uint)))
  (ok (map check-individual-user-license model-identifier-list))
)

(define-private (check-individual-user-license (ai-model-identifier uint))
  {
    ai-model-identifier: ai-model-identifier,
    user-has-valid-license: (verify-license-validity ai-model-identifier tx-sender)
  }
)

;; Analytics and reporting functionality
(define-read-only (get-comprehensive-model-analytics (ai-model-identifier uint))
  (let (
    (model-information (get-ai-model-details ai-model-identifier))
    (revenue-information (get-model-revenue-metrics ai-model-identifier))
    (technical-information (get-model-technical-details ai-model-identifier))
  )
    (if (and (is-some model-information) (is-some revenue-information))
      (some {
        model-basic-information: (unwrap-panic model-information),
        financial-performance-data: (unwrap-panic revenue-information),
        technical-specification-data: technical-information,
        average-revenue-per-license: (if (> (get total-license-sales-count (unwrap-panic model-information)) u0)
                                (/ (get cumulative-revenue-amount (unwrap-panic revenue-information))
                                   (get total-license-sales-count (unwrap-panic model-information)))
                                u0)
      })
      none
    )
  )
)

;; Administrative governance and platform management
(define-public (update-platform-commission-rate (new-commission-rate uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (<= new-commission-rate maximum-platform-commission) ERR-INVALID-PARAMETERS)
    (var-set current-commission-rate new-commission-rate)
    (ok true)
  )
)

(define-public (toggle-marketplace-operational-status)
  (begin
    (asserts! (verify-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (var-set marketplace-operational-status (not (var-get marketplace-operational-status)))
    (ok (var-get marketplace-operational-status))
  )
)

(define-public (administrative-disable-model (ai-model-identifier uint))
  (let ((existing-model-data (unwrap! (get-ai-model-details ai-model-identifier) ERR-RESOURCE-NOT-FOUND)))
    (asserts! (verify-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (validate-model-identifier ai-model-identifier) ERR-INVALID-PARAMETERS)
    
    (map-set registered-ai-models
      { ai-model-identifier: ai-model-identifier }
      (merge existing-model-data { model-availability-status: false })
    )
    
    (ok true)
  )
)

(define-public (emergency-platform-withdrawal (withdrawal-amount uint))
  (begin
    (asserts! (verify-administrator-privileges) ERR-UNAUTHORIZED-ACCESS)
    (asserts! (> withdrawal-amount u0) ERR-INVALID-PARAMETERS)
    (try! (stx-transfer? withdrawal-amount (as-contract tx-sender) marketplace-administrator))
    (ok true)
  )
)

;; Access control and authorization verification
(define-read-only (validate-user-model-access (ai-model-identifier uint) (requesting-user-address principal))
  (let (
    (model-information (get-ai-model-details ai-model-identifier))
    (user-is-creator (if (is-some model-information) 
                   (is-eq requesting-user-address (get model-creator-address (unwrap-panic model-information))) 
                   false))
  )
    {
      model-exists-in-registry: (is-some model-information),
      model-currently-available: (if (is-some model-information) (get model-availability-status (unwrap-panic model-information)) false),
      user-has-valid-license: (verify-license-validity ai-model-identifier requesting-user-address),
      user-is-model-creator: user-is-creator,
      access-permission-granted: (or user-is-creator (verify-license-validity ai-model-identifier requesting-user-address))
    }
  )
)