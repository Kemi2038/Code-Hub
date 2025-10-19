;; Software License Distribution Smart Contract
;; This contract manages software licensing and distribution rights with usage tracking

;; Error constants for validation and access control
(define-constant ERR-ACCESS-DENIED (err u100))
(define-constant ERR-PRODUCT-NOT-FOUND (err u101))
(define-constant ERR-DISTRIBUTION-LICENSE-NOT-FOUND (err u102))
(define-constant ERR-LICENSE-TERM-EXPIRED (err u103))
(define-constant ERR-INVALID-PARAMETER (err u104))
(define-constant ERR-PAYMENT-INSUFFICIENT (err u105))
(define-constant ERR-PRODUCT-ALREADY-LISTED (err u106))
(define-constant ERR-LICENSE-ALREADY-ISSUED (err u107))
(define-constant ERR-PUBLISHER-NOT-CERTIFIED (err u108))
(define-constant ERR-INVALID-TIER-CLASSIFICATION (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))
(define-constant ERR-INVALID-REVENUE-SHARE (err u111))
(define-constant ERR-AUDIT-FAILED (err u112))
(define-constant ERR-INVALID-PUBLISHER (err u113))

;; System administrator
(define-constant SYSTEM-ADMIN tx-sender)

;; Software product tier constants
(define-constant PRODUCT-TIER-FREEWARE u1)
(define-constant PRODUCT-TIER-TRIAL u2)
(define-constant PRODUCT-TIER-PRO u3)
(define-constant PRODUCT-TIER-ENTERPRISE u4)

;; License distribution status constants
(define-constant DISTRIBUTION-STATUS-ACTIVE u1)
(define-constant DISTRIBUTION-STATUS-SUSPENDED u2)
(define-constant DISTRIBUTION-STATUS-TERMINATED u3)
(define-constant DISTRIBUTION-STATUS-EXPIRED u4)

;; Publisher certification status constants
(define-constant CERT-STATUS-PENDING u0)
(define-constant CERT-STATUS-CERTIFIED u1)
(define-constant CERT-STATUS-REJECTED u2)

;; Input validation constants
(define-constant MAX-PRODUCT-NAME-LENGTH u100)
(define-constant MAX-PRODUCT-INFO-LENGTH u500)
(define-constant MAX-LICENSE-TERMS-LENGTH u300)
(define-constant MAX-DISTRIBUTION-TERMS-LENGTH u200)
(define-constant MAX-PUBLISHER-NAME-LENGTH u100)
(define-constant MAX-REVENUE-SHARE-RATE u10000)
(define-constant MIN-LICENSE-VALIDITY u1)
(define-constant MAX-LICENSE-VALIDITY u525600)
(define-constant MAX-CERT-VALIDITY-PERIOD u1051200)

;; Zero principal constant
(define-constant ZERO-PRINCIPAL 'SP000000000000000000002Q6VF78)

;; Data structure for software products
(define-map software-products
  { product-id: uint }
  {
    developer: principal,
    product-name: (string-ascii 100),
    product-info: (string-ascii 500),
    code-repository-hash: (buff 32),
    product-tier: uint,
    certification-status: uint,
    release-block: uint,
    base-distribution-fee: uint,
    revenue-share-rate: uint,
    is-active: bool,
    total-distributions: uint
  }
)

;; Data structure for distribution licenses
(define-map distribution-licenses
  { license-id: uint }
  {
    product-id: uint,
    distributor: principal,
    developer: principal,
    issue-block: uint,
    expiry-block: uint,
    license-cost: uint,
    revenue-share-rate: uint,
    distribution-terms: (string-ascii 200),
    status: uint,
    audit-completed: bool,
    last-audit-block: uint
  }
)

;; Mapping for publisher certifications
(define-map publisher-certifications
  { product-id: uint, certifier: principal }
  {
    cert-date: uint,
    certification-status: uint,
    cert-conditions: (string-ascii 300),
    cert-valid-until: uint
  }
)

;; Mapping for revenue transactions and distributions
(define-map revenue-transactions
  { license-id: uint, transaction-id: uint }
  {
    transaction-amount: uint,
    transaction-block: uint,
    transaction-label: (string-ascii 20),
    is-confirmed: bool
  }
)

;; Mapping for authorized quality assurance auditors
(define-map qa-auditors
  { auditor: principal }
  { is-certified: bool, auditor-name: (string-ascii 100) }
)

;; Data variables for state management
(define-data-var next-product-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var next-transaction-id uint u1)
(define-data-var distribution-paused bool false)
(define-data-var min-audit-interval uint u144)

;; Input validation helper functions
(define-private (check-string-validity (text (string-ascii 500)) (limit uint))
  (and (> (len text) u0) (<= (len text) limit))
)

(define-private (check-principal-validity (principal-addr principal))
  (not (is-eq principal-addr ZERO-PRINCIPAL))
)

(define-private (check-publisher-name (name (string-ascii 100)))
  (check-string-validity name MAX-PUBLISHER-NAME-LENGTH)
)

(define-private (check-product-name (name (string-ascii 100)))
  (check-string-validity name MAX-PRODUCT-NAME-LENGTH)
)

(define-private (check-product-info (info (string-ascii 500)))
  (check-string-validity info MAX-PRODUCT-INFO-LENGTH)
)

(define-private (check-cert-conditions (conditions (string-ascii 300)))
  (check-string-validity conditions MAX-LICENSE-TERMS-LENGTH)
)

(define-private (check-distribution-terms (terms (string-ascii 200)))
  (check-string-validity terms MAX-DISTRIBUTION-TERMS-LENGTH)
)

(define-private (check-product-tier (tier uint))
  (and (>= tier PRODUCT-TIER-FREEWARE) (<= tier PRODUCT-TIER-ENTERPRISE))
)

(define-private (check-revenue-share-rate (rate uint))
  (<= rate MAX-REVENUE-SHARE-RATE)
)

(define-private (check-license-validity (validity uint))
  (and (>= validity MIN-LICENSE-VALIDITY) (<= validity MAX-LICENSE-VALIDITY))
)

(define-private (check-cert-period (period uint))
  (and (> period u0) (<= period MAX-CERT-VALIDITY-PERIOD))
)

(define-private (check-product-id (id uint))
  (and (> id u0) (< id (var-get next-product-id)))
)

(define-private (check-license-id (id uint))
  (and (> id u0) (< id (var-get next-license-id)))
)

(define-private (check-distribution-status (status uint))
  (or 
    (is-eq status DISTRIBUTION-STATUS-ACTIVE)
    (is-eq status DISTRIBUTION-STATUS-SUSPENDED)
    (is-eq status DISTRIBUTION-STATUS-TERMINATED)
  )
)

;; Administrative function to pause/resume distribution
(define-public (set-distribution-pause (should-pause bool))
  (begin
    (asserts! (is-eq tx-sender SYSTEM-ADMIN) ERR-ACCESS-DENIED)
    (var-set distribution-paused should-pause)
    (ok true)
  )
)

;; Function to register QA auditors
(define-public (register-qa-auditor (auditor principal) (name (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender SYSTEM-ADMIN) ERR-ACCESS-DENIED)
    (asserts! (check-principal-validity auditor) ERR-INVALID-PUBLISHER)
    (asserts! (check-publisher-name name) ERR-INVALID-PARAMETER)
    (map-set qa-auditors
      { auditor: auditor }
      { is-certified: true, auditor-name: name }
    )
    (ok true)
  )
)

;; Function to register a new software product
(define-public (register-software-product 
  (product-name (string-ascii 100))
  (product-info (string-ascii 500))
  (code-repository-hash (buff 32))
  (product-tier uint)
  (base-distribution-fee uint)
  (revenue-share-rate uint))
  (let
    (
      (product-id (var-get next-product-id))
    )
    (asserts! (not (var-get distribution-paused)) ERR-ACCESS-DENIED)
    (asserts! (check-product-name product-name) ERR-INVALID-PARAMETER)
    (asserts! (check-product-info product-info) ERR-INVALID-PARAMETER)
    (asserts! (> (len code-repository-hash) u0) ERR-INVALID-PARAMETER)
    (asserts! (check-product-tier product-tier) ERR-INVALID-TIER-CLASSIFICATION)
    (asserts! (check-revenue-share-rate revenue-share-rate) ERR-INVALID-REVENUE-SHARE)
    (asserts! (> base-distribution-fee u0) ERR-INVALID-PARAMETER)
    
    (map-set software-products
      { product-id: product-id }
      {
        developer: tx-sender,
        product-name: product-name,
        product-info: product-info,
        code-repository-hash: code-repository-hash,
        product-tier: product-tier,
        certification-status: CERT-STATUS-PENDING,
        release-block: block-height,
        base-distribution-fee: base-distribution-fee,
        revenue-share-rate: revenue-share-rate,
        is-active: true,
        total-distributions: u0
      }
    )
    
    (var-set next-product-id (+ product-id u1))
    (ok product-id)
  )
)

;; Function for auditors to certify software products
(define-public (certify-software-product 
  (product-id uint)
  (cert-conditions (string-ascii 300))
  (validity-period uint))
  (let
    (
      (product (unwrap! (map-get? software-products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      (auditor-data (unwrap! (map-get? qa-auditors { auditor: tx-sender }) ERR-ACCESS-DENIED))
    )
    (asserts! (get is-certified auditor-data) ERR-ACCESS-DENIED)
    (asserts! (check-product-id product-id) ERR-INVALID-PARAMETER)
    (asserts! (check-cert-conditions cert-conditions) ERR-INVALID-PARAMETER)
    (asserts! (check-cert-period validity-period) ERR-INVALID-PARAMETER)
    
    (map-set publisher-certifications
      { product-id: product-id, certifier: tx-sender }
      {
        cert-date: block-height,
        certification-status: CERT-STATUS-CERTIFIED,
        cert-conditions: cert-conditions,
        cert-valid-until: (+ block-height validity-period)
      }
    )
    
    (map-set software-products
      { product-id: product-id }
      (merge product { certification-status: CERT-STATUS-CERTIFIED })
    )
    
    (ok true)
  )
)

;; Function to request a distribution license
(define-public (request-distribution-license 
  (product-id uint)
  (license-validity-blocks uint)
  (distribution-terms (string-ascii 200))
  (license-payment uint))
  (let
    (
      (product (unwrap! (map-get? software-products { product-id: product-id }) ERR-PRODUCT-NOT-FOUND))
      (license-id (var-get next-license-id))
      (required-fee (get base-distribution-fee product))
    )
    (asserts! (not (var-get distribution-paused)) ERR-ACCESS-DENIED)
    (asserts! (check-product-id product-id) ERR-INVALID-PARAMETER)
    (asserts! (check-license-validity license-validity-blocks) ERR-INVALID-PARAMETER)
    (asserts! (check-distribution-terms distribution-terms) ERR-INVALID-PARAMETER)
    (asserts! (> license-payment u0) ERR-INVALID-PARAMETER)
    (asserts! (get is-active product) ERR-PRODUCT-NOT-FOUND)
    (asserts! (is-eq (get certification-status product) CERT-STATUS-CERTIFIED) ERR-PUBLISHER-NOT-CERTIFIED)
    (asserts! (>= license-payment required-fee) ERR-PAYMENT-INSUFFICIENT)
    
    ;; Transfer payment from distributor to developer
    (try! (stx-transfer? license-payment tx-sender (get developer product)))
    
    (map-set distribution-licenses
      { license-id: license-id }
      {
        product-id: product-id,
        distributor: tx-sender,
        developer: (get developer product),
        issue-block: block-height,
        expiry-block: (+ block-height license-validity-blocks),
        license-cost: license-payment,
        revenue-share-rate: (get revenue-share-rate product),
        distribution-terms: distribution-terms,
        status: DISTRIBUTION-STATUS-ACTIVE,
        audit-completed: false,
        last-audit-block: block-height
      }
    )
    
    ;; Record payment
    (map-set revenue-transactions
      { license-id: license-id, transaction-id: (var-get next-transaction-id) }
      {
        transaction-amount: license-payment,
        transaction-block: block-height,
        transaction-label: "LICENSE-FEE",
        is-confirmed: true
      }
    )
    
    ;; Update product statistics
    (map-set software-products
      { product-id: product-id }
      (merge product { total-distributions: (+ (get total-distributions product) u1) })
    )
    
    (var-set next-license-id (+ license-id u1))
    (var-set next-transaction-id (+ (var-get next-transaction-id) u1))
    
    (ok license-id)
  )
)

;; Function to report software usage and pay revenue share
(define-public (report-usage-revenue (license-id uint) (usage-revenue uint))
  (let
    (
      (license (unwrap! (map-get? distribution-licenses { license-id: license-id }) ERR-DISTRIBUTION-LICENSE-NOT-FOUND))
      (revenue-share (/ (* usage-revenue (get revenue-share-rate license)) u10000))
      (transaction-id (var-get next-transaction-id))
    )
    (asserts! (check-license-id license-id) ERR-INVALID-PARAMETER)
    (asserts! (> usage-revenue u0) ERR-INVALID-PARAMETER)
    (asserts! (is-eq tx-sender (get distributor license)) ERR-ACCESS-DENIED)
    (asserts! (is-eq (get status license) DISTRIBUTION-STATUS-ACTIVE) ERR-LICENSE-TERM-EXPIRED)
    (asserts! (< block-height (get expiry-block license)) ERR-LICENSE-TERM-EXPIRED)
    (asserts! (> revenue-share u0) ERR-INVALID-PARAMETER)
    
    ;; Transfer revenue share to developer
    (try! (stx-transfer? revenue-share tx-sender (get developer license)))
    
    ;; Record revenue transaction
    (map-set revenue-transactions
      { license-id: license-id, transaction-id: transaction-id }
      {
        transaction-amount: revenue-share,
        transaction-block: block-height,
        transaction-label: "REVENUE",
        is-confirmed: true
      }
    )
    
    (var-set next-transaction-id (+ transaction-id u1))
    (ok revenue-share)
  )
)

;; Function to conduct software audit
(define-public (conduct-software-audit (license-id uint) (audit-passed bool))
  (let
    (
      (license (unwrap! (map-get? distribution-licenses { license-id: license-id }) ERR-DISTRIBUTION-LICENSE-NOT-FOUND))
      (auditor-data (map-get? qa-auditors { auditor: tx-sender }))
    )
    (asserts! (check-license-id license-id) ERR-INVALID-PARAMETER)
    (asserts! 
      (or 
        (is-eq tx-sender (get developer license))
        (and (is-some auditor-data) (get is-certified (unwrap-panic auditor-data)))
      ) 
      ERR-ACCESS-DENIED
    )
    
    (map-set distribution-licenses
      { license-id: license-id }
      (merge license { 
        audit-completed: audit-passed,
        last-audit-block: block-height
      })
    )
    
    (ok true)
  )
)

;; Function to update distribution license status
(define-public (update-distribution-status (license-id uint) (new-status uint))
  (let
    (
      (license (unwrap! (map-get? distribution-licenses { license-id: license-id }) ERR-DISTRIBUTION-LICENSE-NOT-FOUND))
      (auditor-data (map-get? qa-auditors { auditor: tx-sender }))
    )
    (asserts! (check-license-id license-id) ERR-INVALID-PARAMETER)
    (asserts! (check-distribution-status new-status) ERR-INVALID-PARAMETER)
    (asserts! 
      (or 
        (is-eq tx-sender (get developer license))
        (and (is-some auditor-data) (get is-certified (unwrap-panic auditor-data)))
      ) 
      ERR-ACCESS-DENIED
    )
    
    (map-set distribution-licenses
      { license-id: license-id }
      (merge license { status: new-status })
    )
    
    (ok true)
  )
)

;; Read-only function to get product details
(define-read-only (get-product-details (product-id uint))
  (map-get? software-products { product-id: product-id })
)

;; Read-only function to get license details
(define-read-only (get-license-details (license-id uint))
  (map-get? distribution-licenses { license-id: license-id })
)

;; Read-only function to check if distribution license is active
(define-read-only (is-distribution-active (license-id uint))
  (match (map-get? distribution-licenses { license-id: license-id })
    license (and 
      (is-eq (get status license) DISTRIBUTION-STATUS-ACTIVE)
      (< block-height (get expiry-block license))
    )
    false
  )
)

;; Read-only function to get certification records
(define-read-only (get-certification-record (product-id uint) (certifier principal))
  (map-get? publisher-certifications { product-id: product-id, certifier: certifier })
)

;; Read-only function to check if audit is current
(define-read-only (is-audit-current (license-id uint))
  (match (map-get? distribution-licenses { license-id: license-id })
    license (< (- block-height (get last-audit-block license)) (var-get min-audit-interval))
    false
  )
)

;; Read-only function to calculate revenue share amount
(define-read-only (calculate-revenue-share (license-id uint) (usage-revenue uint))
  (match (map-get? distribution-licenses { license-id: license-id })
    license (ok (/ (* usage-revenue (get revenue-share-rate license)) u10000))
    ERR-DISTRIBUTION-LICENSE-NOT-FOUND
  )
)

;; Read-only function to get transaction details
(define-read-only (get-transaction-details (license-id uint) (transaction-id uint))
  (map-get? revenue-transactions { license-id: license-id, transaction-id: transaction-id })
)

;; Read-only function to check if auditor is certified
(define-read-only (is-auditor-certified (auditor principal))
  (match (map-get? qa-auditors { auditor: auditor })
    auditor-data (get is-certified auditor-data)
    false
  )
)

;; Read-only function to get distribution system status
(define-read-only (get-distribution-status)
  {
    is-paused: (var-get distribution-paused),
    next-product-id: (var-get next-product-id),
    next-license-id: (var-get next-license-id),
    admin: SYSTEM-ADMIN
  }
)