;; Ingredient Registry Contract
;; Tracks ingredient origins, batch quality tests, and supplier certifications

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-expired (err u105))

;; Data Variables
(define-data-var ingredient-id-nonce uint u0)
(define-data-var supplier-id-nonce uint u0)
(define-data-var test-id-nonce uint u0)

;; Data Maps
;; Supplier Registry
(define-map suppliers
    { supplier-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        location: (string-ascii 100),
        certification-level: (string-ascii 50),
        certified: bool,
        registration-date: uint,
        active: bool
    }
)

;; Ingredient Records
(define-map ingredients
    { ingredient-id: uint }
    {
        supplier-id: uint,
        ingredient-name: (string-ascii 100),
        origin: (string-ascii 100),
        batch-number: (string-ascii 50),
        harvest-date: uint,
        expiry-date: uint,
        quantity: uint,
        unit: (string-ascii 20),
        organic: bool,
        registered-by: principal,
        registration-date: uint,
        verified: bool
    }
)

;; Quality Test Results
(define-map quality-tests
    { test-id: uint }
    {
        ingredient-id: uint,
        test-type: (string-ascii 50),
        test-date: uint,
        lab-name: (string-ascii 100),
        result: (string-ascii 20),
        purity-percentage: uint,
        contaminants-detected: bool,
        certification-hash: (string-ascii 64),
        tested-by: principal
    }
)

;; Supplier Certifications
(define-map supplier-certifications
    { supplier-id: uint, cert-type: (string-ascii 50) }
    {
        issued-date: uint,
        expiry-date: uint,
        issuing-authority: (string-ascii 100),
        certification-number: (string-ascii 50),
        valid: bool
    }
)

;; Ingredient to Tests mapping (tracks all tests for an ingredient)
(define-map ingredient-test-count
    { ingredient-id: uint }
    { count: uint }
)

;; Public Functions

;; Register a new supplier
(define-public (register-supplier (name (string-ascii 100)) (location (string-ascii 100)) (cert-level (string-ascii 50)))
    (let
        (
            (new-supplier-id (+ (var-get supplier-id-nonce) u1))
        )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> (len location) u0) err-invalid-input)
        (map-set suppliers
            { supplier-id: new-supplier-id }
            {
                owner: tx-sender,
                name: name,
                location: location,
                certification-level: cert-level,
                certified: false,
                registration-date: stacks-block-height,
                active: true
            }
        )
        (var-set supplier-id-nonce new-supplier-id)
        (ok new-supplier-id)
    )
)

;; Update supplier status (owner only)
(define-public (update-supplier-status (supplier-id uint) (certified bool) (active bool))
    (let
        (
            (supplier (unwrap! (map-get? suppliers { supplier-id: supplier-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set suppliers
            { supplier-id: supplier-id }
            (merge supplier { certified: certified, active: active })
        )
        (ok true)
    )
)

;; Register a new ingredient batch
(define-public (register-ingredient 
    (supplier-id uint)
    (ingredient-name (string-ascii 100))
    (origin (string-ascii 100))
    (batch-number (string-ascii 50))
    (harvest-date uint)
    (expiry-date uint)
    (quantity uint)
    (unit (string-ascii 20))
    (organic bool))
    (let
        (
            (supplier (unwrap! (map-get? suppliers { supplier-id: supplier-id }) err-not-found))
            (new-ingredient-id (+ (var-get ingredient-id-nonce) u1))
        )
        ;; Validate supplier ownership
        (asserts! (is-eq (get owner supplier) tx-sender) err-unauthorized)
        (asserts! (get active supplier) err-unauthorized)
        ;; Validate inputs
        (asserts! (> (len ingredient-name) u0) err-invalid-input)
        (asserts! (> (len batch-number) u0) err-invalid-input)
        (asserts! (> quantity u0) err-invalid-input)
        (asserts! (> expiry-date harvest-date) err-invalid-input)
        
        (map-set ingredients
            { ingredient-id: new-ingredient-id }
            {
                supplier-id: supplier-id,
                ingredient-name: ingredient-name,
                origin: origin,
                batch-number: batch-number,
                harvest-date: harvest-date,
                expiry-date: expiry-date,
                quantity: quantity,
                unit: unit,
                organic: organic,
                registered-by: tx-sender,
                registration-date: stacks-block-height,
                verified: false
            }
        )
        (map-set ingredient-test-count
            { ingredient-id: new-ingredient-id }
            { count: u0 }
        )
        (var-set ingredient-id-nonce new-ingredient-id)
        (ok new-ingredient-id)
    )
)

;; Submit quality test results
(define-public (submit-quality-test
    (ingredient-id uint)
    (test-type (string-ascii 50))
    (lab-name (string-ascii 100))
    (result (string-ascii 20))
    (purity-percentage uint)
    (contaminants-detected bool)
    (certification-hash (string-ascii 64)))
    (let
        (
            (ingredient (unwrap! (map-get? ingredients { ingredient-id: ingredient-id }) err-not-found))
            (new-test-id (+ (var-get test-id-nonce) u1))
            (test-count-data (unwrap! (map-get? ingredient-test-count { ingredient-id: ingredient-id }) err-not-found))
        )
        ;; Validate ingredient exists and not expired
        (asserts! (<= stacks-block-height (get expiry-date ingredient)) err-expired)
        ;; Validate test inputs
        (asserts! (> (len test-type) u0) err-invalid-input)
        (asserts! (> (len lab-name) u0) err-invalid-input)
        (asserts! (<= purity-percentage u100) err-invalid-input)
        
        (map-set quality-tests
            { test-id: new-test-id }
            {
                ingredient-id: ingredient-id,
                test-type: test-type,
                test-date: stacks-block-height,
                lab-name: lab-name,
                result: result,
                purity-percentage: purity-percentage,
                contaminants-detected: contaminants-detected,
                certification-hash: certification-hash,
                tested-by: tx-sender
            }
        )
        ;; Update test count
        (map-set ingredient-test-count
            { ingredient-id: ingredient-id }
            { count: (+ (get count test-count-data) u1) }
        )
        (var-set test-id-nonce new-test-id)
        (ok new-test-id)
    )
)

;; Add supplier certification
(define-public (add-supplier-certification
    (supplier-id uint)
    (cert-type (string-ascii 50))
    (expiry-date uint)
    (issuing-authority (string-ascii 100))
    (certification-number (string-ascii 50)))
    (let
        (
            (supplier (unwrap! (map-get? suppliers { supplier-id: supplier-id }) err-not-found))
        )
        ;; Only supplier owner can add certifications
        (asserts! (is-eq (get owner supplier) tx-sender) err-unauthorized)
        (asserts! (> expiry-date stacks-block-height) err-invalid-input)
        
        (map-set supplier-certifications
            { supplier-id: supplier-id, cert-type: cert-type }
            {
                issued-date: stacks-block-height,
                expiry-date: expiry-date,
                issuing-authority: issuing-authority,
                certification-number: certification-number,
                valid: true
            }
        )
        (ok true)
    )
)

;; Verify ingredient (owner only)
(define-public (verify-ingredient (ingredient-id uint))
    (let
        (
            (ingredient (unwrap! (map-get? ingredients { ingredient-id: ingredient-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set ingredients
            { ingredient-id: ingredient-id }
            (merge ingredient { verified: true })
        )
        (ok true)
    )
)

;; Read-only functions

;; Get supplier information
(define-read-only (get-supplier (supplier-id uint))
    (ok (unwrap! (map-get? suppliers { supplier-id: supplier-id }) err-not-found))
)

;; Get ingredient details
(define-read-only (get-ingredient (ingredient-id uint))
    (ok (unwrap! (map-get? ingredients { ingredient-id: ingredient-id }) err-not-found))
)

;; Get quality test results
(define-read-only (get-quality-test (test-id uint))
    (ok (unwrap! (map-get? quality-tests { test-id: test-id }) err-not-found))
)

;; Get supplier certification
(define-read-only (get-supplier-certification (supplier-id uint) (cert-type (string-ascii 50)))
    (ok (unwrap! (map-get? supplier-certifications { supplier-id: supplier-id, cert-type: cert-type }) err-not-found))
)

;; Get ingredient test count
(define-read-only (get-ingredient-test-count (ingredient-id uint))
    (ok (unwrap! (map-get? ingredient-test-count { ingredient-id: ingredient-id }) err-not-found))
)

;; Check if ingredient is verified and not expired
(define-read-only (is-ingredient-valid (ingredient-id uint))
    (match (map-get? ingredients { ingredient-id: ingredient-id })
        ingredient (ok {
            verified: (get verified ingredient),
            expired: (> stacks-block-height (get expiry-date ingredient)),
            valid: (and (get verified ingredient) (<= stacks-block-height (get expiry-date ingredient)))
        })
        err-not-found
    )
)

;; Get current nonces
(define-read-only (get-ingredient-nonce)
    (ok (var-get ingredient-id-nonce))
)

(define-read-only (get-supplier-nonce)
    (ok (var-get supplier-id-nonce))
)

(define-read-only (get-test-nonce)
    (ok (var-get test-id-nonce))
)

