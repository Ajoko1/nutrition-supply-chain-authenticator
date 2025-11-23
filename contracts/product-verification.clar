;; Product Verification Contract
;; Allows consumers and retailers to confirm product authenticity and safety

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-unauthorized (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-expired (err u205))
(define-constant err-recalled (err u206))
(define-constant err-not-verified (err u207))

;; Data Variables
(define-data-var product-id-nonce uint u0)
(define-data-var manufacturer-id-nonce uint u0)
(define-data-var verification-id-nonce uint u0)

;; Data Maps
;; Manufacturer Registry
(define-map manufacturers
    { manufacturer-id: uint }
    {
        owner: principal,
        name: (string-ascii 100),
        license-number: (string-ascii 50),
        address: (string-ascii 150),
        verified: bool,
        registration-date: uint,
        active: bool
    }
)

;; Product Registry
(define-map products
    { product-id: uint }
    {
        manufacturer-id: uint,
        product-name: (string-ascii 100),
        product-code: (string-ascii 50),
        batch-number: (string-ascii 50),
        manufacture-date: uint,
        expiry-date: uint,
        ingredient-list: (string-ascii 500),
        dosage: (string-ascii 100),
        quantity: uint,
        registered-by: principal,
        registration-date: uint,
        verified: bool,
        recalled: bool
    }
)

;; Product Verifications (consumer/retailer scans)
(define-map verifications
    { verification-id: uint }
    {
        product-id: uint,
        verified-by: principal,
        verification-date: uint,
        location: (string-ascii 100),
        scan-type: (string-ascii 20),
        result: (string-ascii 50)
    }
)

;; Product Safety Alerts
(define-map safety-alerts
    { product-id: uint }
    {
        alert-date: uint,
        alert-type: (string-ascii 50),
        severity: (string-ascii 20),
        description: (string-ascii 300),
        issued-by: principal,
        active: bool
    }
)

;; Product to Ingredient Mapping
(define-map product-ingredients
    { product-id: uint, ingredient-index: uint }
    {
        ingredient-id: uint,
        ingredient-name: (string-ascii 100),
        percentage: uint
    }
)

;; Track verification count per product
(define-map product-verification-count
    { product-id: uint }
    { count: uint }
)

;; Public Functions

;; Register a new manufacturer
(define-public (register-manufacturer (name (string-ascii 100)) (license-number (string-ascii 50)) (address (string-ascii 150)))
    (let
        (
            (new-manufacturer-id (+ (var-get manufacturer-id-nonce) u1))
        )
        (asserts! (> (len name) u0) err-invalid-input)
        (asserts! (> (len license-number) u0) err-invalid-input)
        (asserts! (> (len address) u0) err-invalid-input)
        
        (map-set manufacturers
            { manufacturer-id: new-manufacturer-id }
            {
                owner: tx-sender,
                name: name,
                license-number: license-number,
                address: address,
                verified: false,
                registration-date: stacks-block-height,
                active: true
            }
        )
        (var-set manufacturer-id-nonce new-manufacturer-id)
        (ok new-manufacturer-id)
    )
)

;; Update manufacturer status (owner only)
(define-public (update-manufacturer-status (manufacturer-id uint) (verified bool) (active bool))
    (let
        (
            (manufacturer (unwrap! (map-get? manufacturers { manufacturer-id: manufacturer-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set manufacturers
            { manufacturer-id: manufacturer-id }
            (merge manufacturer { verified: verified, active: active })
        )
        (ok true)
    )
)

;; Register a new product
(define-public (register-product
    (manufacturer-id uint)
    (product-name (string-ascii 100))
    (product-code (string-ascii 50))
    (batch-number (string-ascii 50))
    (manufacture-date uint)
    (expiry-date uint)
    (ingredient-list (string-ascii 500))
    (dosage (string-ascii 100))
    (quantity uint))
    (let
        (
            (manufacturer (unwrap! (map-get? manufacturers { manufacturer-id: manufacturer-id }) err-not-found))
            (new-product-id (+ (var-get product-id-nonce) u1))
        )
        ;; Validate manufacturer ownership
        (asserts! (is-eq (get owner manufacturer) tx-sender) err-unauthorized)
        (asserts! (get active manufacturer) err-unauthorized)
        ;; Validate inputs
        (asserts! (> (len product-name) u0) err-invalid-input)
        (asserts! (> (len product-code) u0) err-invalid-input)
        (asserts! (> (len batch-number) u0) err-invalid-input)
        (asserts! (> quantity u0) err-invalid-input)
        (asserts! (> expiry-date manufacture-date) err-invalid-input)
        
        (map-set products
            { product-id: new-product-id }
            {
                manufacturer-id: manufacturer-id,
                product-name: product-name,
                product-code: product-code,
                batch-number: batch-number,
                manufacture-date: manufacture-date,
                expiry-date: expiry-date,
                ingredient-list: ingredient-list,
                dosage: dosage,
                quantity: quantity,
                registered-by: tx-sender,
                registration-date: stacks-block-height,
                verified: false,
                recalled: false
            }
        )
        (map-set product-verification-count
            { product-id: new-product-id }
            { count: u0 }
        )
        (var-set product-id-nonce new-product-id)
        (ok new-product-id)
    )
)

;; Link ingredient to product
(define-public (add-product-ingredient
    (product-id uint)
    (ingredient-index uint)
    (ingredient-id uint)
    (ingredient-name (string-ascii 100))
    (percentage uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        ;; Only product owner can add ingredients
        (asserts! (is-eq (get registered-by product) tx-sender) err-unauthorized)
        (asserts! (<= percentage u100) err-invalid-input)
        
        (map-set product-ingredients
            { product-id: product-id, ingredient-index: ingredient-index }
            {
                ingredient-id: ingredient-id,
                ingredient-name: ingredient-name,
                percentage: percentage
            }
        )
        (ok true)
    )
)

;; Verify product authenticity (consumer/retailer scan)
(define-public (verify-product-authenticity
    (product-id uint)
    (location (string-ascii 100))
    (scan-type (string-ascii 20)))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
            (new-verification-id (+ (var-get verification-id-nonce) u1))
            (verification-count-data (unwrap! (map-get? product-verification-count { product-id: product-id }) err-not-found))
            (is-valid (and 
                (get verified product)
                (<= stacks-block-height (get expiry-date product))
                (not (get recalled product))
            ))
        )
        (map-set verifications
            { verification-id: new-verification-id }
            {
                product-id: product-id,
                verified-by: tx-sender,
                verification-date: stacks-block-height,
                location: location,
                scan-type: scan-type,
                result: (if is-valid "authentic" "invalid")
            }
        )
        ;; Update verification count
        (map-set product-verification-count
            { product-id: product-id }
            { count: (+ (get count verification-count-data) u1) }
        )
        (var-set verification-id-nonce new-verification-id)
        (ok { verification-id: new-verification-id, is-valid: is-valid })
    )
)

;; Issue safety alert or recall
(define-public (issue-safety-alert
    (product-id uint)
    (alert-type (string-ascii 50))
    (severity (string-ascii 20))
    (description (string-ascii 300)))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        ;; Only contract owner can issue alerts
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set safety-alerts
            { product-id: product-id }
            {
                alert-date: stacks-block-height,
                alert-type: alert-type,
                severity: severity,
                description: description,
                issued-by: tx-sender,
                active: true
            }
        )
        ;; If it's a recall, update product status
        (if (is-eq alert-type "recall")
            (map-set products
                { product-id: product-id }
                (merge product { recalled: true })
            )
            true
        )
        (ok true)
    )
)

;; Verify product (owner only)
(define-public (verify-product (product-id uint))
    (let
        (
            (product (unwrap! (map-get? products { product-id: product-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set products
            { product-id: product-id }
            (merge product { verified: true })
        )
        (ok true)
    )
)

;; Deactivate safety alert
(define-public (deactivate-safety-alert (product-id uint))
    (let
        (
            (alert (unwrap! (map-get? safety-alerts { product-id: product-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set safety-alerts
            { product-id: product-id }
            (merge alert { active: false })
        )
        (ok true)
    )
)

;; Read-only functions

;; Get manufacturer information
(define-read-only (get-manufacturer (manufacturer-id uint))
    (ok (unwrap! (map-get? manufacturers { manufacturer-id: manufacturer-id }) err-not-found))
)

;; Get product details
(define-read-only (get-product (product-id uint))
    (ok (unwrap! (map-get? products { product-id: product-id }) err-not-found))
)

;; Get verification record
(define-read-only (get-verification (verification-id uint))
    (ok (unwrap! (map-get? verifications { verification-id: verification-id }) err-not-found))
)

;; Get safety alert
(define-read-only (get-safety-alert (product-id uint))
    (ok (unwrap! (map-get? safety-alerts { product-id: product-id }) err-not-found))
)

;; Get product ingredient
(define-read-only (get-product-ingredient (product-id uint) (ingredient-index uint))
    (ok (unwrap! (map-get? product-ingredients { product-id: product-id, ingredient-index: ingredient-index }) err-not-found))
)

;; Get product verification count
(define-read-only (get-product-verification-count (product-id uint))
    (ok (unwrap! (map-get? product-verification-count { product-id: product-id }) err-not-found))
)

;; Check if product is safe to consume
(define-read-only (is-product-safe (product-id uint))
    (match (map-get? products { product-id: product-id })
        product 
            (let
                (
                    (has-alert (is-some (map-get? safety-alerts { product-id: product-id })))
                    (alert-data (map-get? safety-alerts { product-id: product-id }))
                )
                (ok {
                    verified: (get verified product),
                    expired: (> stacks-block-height (get expiry-date product)),
                    recalled: (get recalled product),
                    has-active-alert: (if has-alert (default-to false (some (get active (unwrap-panic alert-data)))) false),
                    safe: (and 
                        (get verified product)
                        (<= stacks-block-height (get expiry-date product))
                        (not (get recalled product))
                        (not (if has-alert (default-to false (some (get active (unwrap-panic alert-data)))) false))
                    )
                })
            )
        err-not-found
    )
)

;; Get current nonces
(define-read-only (get-product-nonce)
    (ok (var-get product-id-nonce))
)

(define-read-only (get-manufacturer-nonce)
    (ok (var-get manufacturer-id-nonce))
)

(define-read-only (get-verification-nonce)
    (ok (var-get verification-id-nonce))
)

