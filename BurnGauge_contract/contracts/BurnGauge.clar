;; title: BurnGauge
;; version: 1.0.0
;; summary: Tokenizes fuel quality and origin data for environmental compliance
;; description: A smart contract that records and verifies fuel quality metrics,
;;              origin data, and environmental compliance for on-chain transparency

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-data (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-inactive-record (err u105))

;; data vars
(define-data-var next-fuel-id uint u1)
(define-data-var authorized-verifiers (list 50 principal) (list))

;; data maps
;; Stores fuel batch records with quality and origin data
(define-map fuel-records
    { fuel-id: uint }
    {
        batch-number: (string-ascii 64),
        origin: (string-ascii 128),
        fuel-type: (string-ascii 32),
        octane-rating: uint,
        sulfur-content: uint, ;; parts per million
        carbon-intensity: uint, ;; grams CO2e per MJ
        production-date: uint,
        certifier: principal,
        is-compliant: bool,
        is-active: bool,
        metadata-uri: (optional (string-ascii 256))
    }
)

;; Maps fuel batch to performance metrics
(define-map performance-metrics
    { fuel-id: uint }
    {
        energy-density: uint, ;; MJ/L
        combustion-efficiency: uint, ;; percentage (0-100)
        emissions-rating: (string-ascii 16), ;; e.g., "ULTRA-LOW", "LOW", "MEDIUM", "HIGH"
        test-date: uint,
        verified-by: principal
    }
)

;; Maps batch number to fuel-id for easy lookup
(define-map batch-to-id
    { batch-number: (string-ascii 64) }
    { fuel-id: uint }
)

;; Tracks compliance history
(define-map compliance-history
    { fuel-id: uint, check-number: uint }
    {
        check-date: uint,
        inspector: principal,
        passed: bool,
        notes: (string-ascii 256)
    }
)

;; Track number of compliance checks per fuel-id
(define-map compliance-check-count
    { fuel-id: uint }
    { count: uint }
)

;; public functions

;; Register a new fuel batch with quality and origin data
(define-public (register-fuel-batch
    (batch-number (string-ascii 64))
    (origin (string-ascii 128))
    (fuel-type (string-ascii 32))
    (octane-rating uint)
    (sulfur-content uint)
    (carbon-intensity uint)
    (production-date uint)
    (metadata-uri (optional (string-ascii 256)))
)
    (let
        (
            (fuel-id (var-get next-fuel-id))
            (is-authorized (is-authorized-verifier tx-sender))
        )
        ;; Only authorized verifiers can register fuel batches
        (asserts! is-authorized err-unauthorized)

        ;; Check if batch number already exists
        (asserts! (is-none (map-get? batch-to-id { batch-number: batch-number })) err-already-exists)

        ;; Validate data ranges
        (asserts! (and (> octane-rating u0) (<= octane-rating u200)) err-invalid-data)
        (asserts! (<= sulfur-content u10000) err-invalid-data) ;; max 10000 ppm

        ;; Determine compliance based on environmental standards
        (let
            (
                (is-compliant (and
                    (<= sulfur-content u15) ;; Ultra-low sulfur diesel standard
                    (<= carbon-intensity u100) ;; Low carbon intensity threshold
                ))
            )

            ;; Store fuel record
            (map-set fuel-records
                { fuel-id: fuel-id }
                {
                    batch-number: batch-number,
                    origin: origin,
                    fuel-type: fuel-type,
                    octane-rating: octane-rating,
                    sulfur-content: sulfur-content,
                    carbon-intensity: carbon-intensity,
                    production-date: production-date,
                    certifier: tx-sender,
                    is-compliant: is-compliant,
                    is-active: true,
                    metadata-uri: metadata-uri
                }
            )

            ;; Map batch number to fuel-id
            (map-set batch-to-id
                { batch-number: batch-number }
                { fuel-id: fuel-id }
            )

            ;; Initialize compliance check count
            (map-set compliance-check-count
                { fuel-id: fuel-id }
                { count: u0 }
            )

            ;; Increment next fuel-id
            (var-set next-fuel-id (+ fuel-id u1))

            (ok fuel-id)
        )
    )
)

;; Add performance metrics to a fuel batch
(define-public (add-performance-metrics
    (fuel-id uint)
    (energy-density uint)
    (combustion-efficiency uint)
    (emissions-rating (string-ascii 16))
    (test-date uint)
)
    (let
        (
            (fuel-record (unwrap! (map-get? fuel-records { fuel-id: fuel-id }) err-not-found))
            (is-authorized (is-authorized-verifier tx-sender))
        )
        ;; Only authorized verifiers can add metrics
        (asserts! is-authorized err-unauthorized)

        ;; Check if fuel record is active
        (asserts! (get is-active fuel-record) err-inactive-record)

        ;; Validate data
        (asserts! (and (> energy-density u0) (<= energy-density u50)) err-invalid-data)
        (asserts! (<= combustion-efficiency u100) err-invalid-data)

        ;; Store performance metrics
        (map-set performance-metrics
            { fuel-id: fuel-id }
            {
                energy-density: energy-density,
                combustion-efficiency: combustion-efficiency,
                emissions-rating: emissions-rating,
                test-date: test-date,
                verified-by: tx-sender
            }
        )

        (ok true)
    )
)

;; Add a compliance check record
(define-public (add-compliance-check
    (fuel-id uint)
    (check-date uint)
    (passed bool)
    (notes (string-ascii 256))
)
    (let
        (
            (fuel-record (unwrap! (map-get? fuel-records { fuel-id: fuel-id }) err-not-found))
            (is-authorized (is-authorized-verifier tx-sender))
            (current-count (default-to { count: u0 } (map-get? compliance-check-count { fuel-id: fuel-id })))
            (next-check-number (+ (get count current-count) u1))
        )
        ;; Only authorized verifiers can add compliance checks
        (asserts! is-authorized err-unauthorized)

        ;; Check if fuel record is active
        (asserts! (get is-active fuel-record) err-inactive-record)

        ;; Store compliance check
        (map-set compliance-history
            { fuel-id: fuel-id, check-number: next-check-number }
            {
                check-date: check-date,
                inspector: tx-sender,
                passed: passed,
                notes: notes
            }
        )

        ;; Update check count
        (map-set compliance-check-count
            { fuel-id: fuel-id }
            { count: next-check-number }
        )

        (ok next-check-number)
    )
)

;; Deactivate a fuel batch (e.g., if recalled or expired)
(define-public (deactivate-fuel-batch (fuel-id uint))
    (let
        (
            (fuel-record (unwrap! (map-get? fuel-records { fuel-id: fuel-id }) err-not-found))
            (is-authorized (is-authorized-verifier tx-sender))
        )
        ;; Only the original certifier or contract owner can deactivate
        (asserts! (or
            (is-eq tx-sender (get certifier fuel-record))
            (is-eq tx-sender contract-owner)
        ) err-unauthorized)

        ;; Update the record to inactive
        (map-set fuel-records
            { fuel-id: fuel-id }
            (merge fuel-record { is-active: false })
        )

        (ok true)
    )
)

;; Add an authorized verifier (owner only)
(define-public (add-verifier (verifier principal))
    (let
        (
            (current-verifiers (var-get authorized-verifiers))
        )
        ;; Only contract owner can add verifiers
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Add verifier to the list
        (var-set authorized-verifiers (unwrap! (as-max-len? (append current-verifiers verifier) u50) err-invalid-data))

        (ok true)
    )
)

;; Remove an authorized verifier (owner only)
(define-public (remove-verifier (verifier principal))
    (let
        (
            (current-verifiers (var-get authorized-verifiers))
        )
        ;; Only contract owner can remove verifiers
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)

        ;; Remove verifier from the list
        (var-set authorized-verifiers (filter is-not-target-verifier current-verifiers))

        (ok true)
    )
)

;; read only functions

;; Get fuel record by ID
(define-read-only (get-fuel-record (fuel-id uint))
    (map-get? fuel-records { fuel-id: fuel-id })
)

;; Get fuel record by batch number
(define-read-only (get-fuel-by-batch (batch-number (string-ascii 64)))
    (match (map-get? batch-to-id { batch-number: batch-number })
        batch-data (map-get? fuel-records { fuel-id: (get fuel-id batch-data) })
        none
    )
)

;; Get performance metrics for a fuel batch
(define-read-only (get-performance-metrics (fuel-id uint))
    (map-get? performance-metrics { fuel-id: fuel-id })
)

;; Get compliance check by fuel-id and check number
(define-read-only (get-compliance-check (fuel-id uint) (check-number uint))
    (map-get? compliance-history { fuel-id: fuel-id, check-number: check-number })
)

;; Get total number of compliance checks for a fuel batch
(define-read-only (get-compliance-check-count (fuel-id uint))
    (default-to { count: u0 } (map-get? compliance-check-count { fuel-id: fuel-id }))
)

;; Get the next fuel ID that will be assigned
(define-read-only (get-next-fuel-id)
    (var-get next-fuel-id)
)

;; Check if a principal is an authorized verifier
(define-read-only (is-authorized-verifier (verifier principal))
    (or
        (is-eq verifier contract-owner)
        (is-some (index-of (var-get authorized-verifiers) verifier))
    )
)

;; Get all authorized verifiers
(define-read-only (get-authorized-verifiers)
    (var-get authorized-verifiers)
)

;; Get contract owner
(define-read-only (get-contract-owner)
    contract-owner
)

;; Check if a fuel batch is compliant
(define-read-only (is-fuel-compliant (fuel-id uint))
    (match (map-get? fuel-records { fuel-id: fuel-id })
        record (ok (get is-compliant record))
        err-not-found
    )
)

;; Check if a fuel batch is active
(define-read-only (is-fuel-active (fuel-id uint))
    (match (map-get? fuel-records { fuel-id: fuel-id })
        record (ok (get is-active record))
        err-not-found
    )
)

;; private functions

;; Helper function for filtering verifiers
(define-private (is-not-target-verifier (verifier principal))
    (not (is-eq verifier tx-sender))
)
