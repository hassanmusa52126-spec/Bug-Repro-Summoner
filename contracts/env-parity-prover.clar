;; env-parity-prover
;; Shows why 'works on my machine' is a lifestyle
;; A comprehensive system for environment fingerprinting and parity verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-input (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-mismatch (err u205))

;; Data Variables
(define-data-var environment-counter uint u0)
(define-data-var dependency-counter uint u0)
(define-data-var comparison-counter uint u0)
(define-data-var total-mismatches uint u0)
(define-data-var verified-environments uint u0)

;; Data Maps
(define-map environments
  { env-id: uint }
  {
    name: (string-ascii 64),
    owner: principal,
    created-at: uint,
    config-hash: (buff 32),
    os-type: (string-ascii 32),
    runtime-version: (string-ascii 32),
    is-verified: bool,
    verification-count: uint
  }
)

(define-map dependencies
  { dep-id: uint }
  {
    env-id: uint,
    package-name: (string-ascii 128),
    version: (string-ascii 32),
    install-hash: (buff 32),
    is-critical: bool,
    added-at: uint
  }
)

(define-map environment-configs
  { env-id: uint, config-key: (string-ascii 64) }
  {
    config-value: (string-utf8 256),
    is-sensitive: bool,
    updated-at: uint
  }
)

(define-map parity-comparisons
  { comparison-id: uint }
  {
    source-env-id: uint,
    target-env-id: uint,
    compared-by: principal,
    compared-at: uint,
    match-score: uint,
    has-critical-diff: bool,
    total-diffs: uint
  }
)

(define-map environment-snapshots
  { env-id: uint, snapshot-height: uint }
  {
    state-hash: (buff 32),
    dependency-count: uint,
    config-count: uint,
    captured-by: principal
  }
)

(define-map dependency-conflicts
  { conflict-id: uint }
  {
    env1-id: uint,
    env2-id: uint,
    package-name: (string-ascii 128),
    version1: (string-ascii 32),
    version2: (string-ascii 32),
    severity: (string-ascii 20)
  }
)

;; Private Functions

(define-private (is-valid-os-type (os-type (string-ascii 32)))
  (or
    (is-eq os-type "linux")
    (or (is-eq os-type "windows")
    (or (is-eq os-type "macos")
    (is-eq os-type "unix")))
  )
)

(define-private (increment-env-counter)
  (let ((current (var-get environment-counter)))
    (var-set environment-counter (+ current u1))
    current
  )
)

(define-private (increment-dep-counter)
  (let ((current (var-get dependency-counter)))
    (var-set dependency-counter (+ current u1))
    current
  )
)

(define-private (increment-comparison-counter)
  (let ((current (var-get comparison-counter)))
    (var-set comparison-counter (+ current u1))
    current
  )
)

(define-private (calculate-match-score (matches uint) (total uint))
  (if (is-eq total u0)
    u100
    (/ (* matches u100) total)
  )
)

;; Public Functions

;; Register a new environment
(define-public (register-environment
  (name (string-ascii 64))
  (config-hash (buff 32))
  (os-type (string-ascii 32))
  (runtime-version (string-ascii 32)))
  (let
    (
      (env-id (increment-env-counter))
    )
    (asserts! (is-valid-os-type os-type) err-invalid-input)
    
    (map-set environments
      { env-id: env-id }
      {
        name: name,
        owner: tx-sender,
        created-at: stacks-block-height,
        config-hash: config-hash,
        os-type: os-type,
        runtime-version: runtime-version,
        is-verified: false,
        verification-count: u0
      }
    )
    (ok env-id)
  )
)

;; Add a dependency to an environment
(define-public (add-dependency
  (env-id uint)
  (package-name (string-ascii 128))
  (version (string-ascii 32))
  (install-hash (buff 32))
  (is-critical bool))
  (let
    (
      (dep-id (increment-dep-counter))
      (env-info (map-get? environments { env-id: env-id }))
    )
    (asserts! (is-some env-info) err-not-found)
    
    (match env-info
      env-data
      (begin
        (asserts! (is-eq (get owner env-data) tx-sender) err-unauthorized)
        
        (map-set dependencies
          { dep-id: dep-id }
          {
            env-id: env-id,
            package-name: package-name,
            version: version,
            install-hash: install-hash,
            is-critical: is-critical,
            added-at: stacks-block-height
          }
        )
        (ok dep-id)
      )
      err-not-found
    )
  )
)

;; Set environment configuration
(define-public (set-config
  (env-id uint)
  (config-key (string-ascii 64))
  (config-value (string-utf8 256))
  (is-sensitive bool))
  (let
    (
      (env-info (map-get? environments { env-id: env-id }))
    )
    (asserts! (is-some env-info) err-not-found)
    
    (match env-info
      env-data
      (begin
        (asserts! (is-eq (get owner env-data) tx-sender) err-unauthorized)
        
        (map-set environment-configs
          { env-id: env-id, config-key: config-key }
          {
            config-value: config-value,
            is-sensitive: is-sensitive,
            updated-at: stacks-block-height
          }
        )
        (ok true)
      )
      err-not-found
    )
  )
)

;; Create environment snapshot
(define-public (create-snapshot
  (env-id uint)
  (state-hash (buff 32))
  (dependency-count uint)
  (config-count uint))
  (let
    (
      (env-info (map-get? environments { env-id: env-id }))
    )
    (asserts! (is-some env-info) err-not-found)
    
    (map-set environment-snapshots
      { env-id: env-id, snapshot-height: stacks-block-height }
      {
        state-hash: state-hash,
        dependency-count: dependency-count,
        config-count: config-count,
        captured-by: tx-sender
      }
    )
    (ok true)
  )
)

;; Compare two environments for parity
(define-public (compare-environments
  (source-env-id uint)
  (target-env-id uint)
  (match-score uint)
  (total-diffs uint)
  (has-critical-diff bool))
  (let
    (
      (comparison-id (increment-comparison-counter))
      (source-env (map-get? environments { env-id: source-env-id }))
      (target-env (map-get? environments { env-id: target-env-id }))
    )
    (asserts! (is-some source-env) err-not-found)
    (asserts! (is-some target-env) err-not-found)
    (asserts! (<= match-score u100) err-invalid-input)
    
    (map-set parity-comparisons
      { comparison-id: comparison-id }
      {
        source-env-id: source-env-id,
        target-env-id: target-env-id,
        compared-by: tx-sender,
        compared-at: stacks-block-height,
        match-score: match-score,
        has-critical-diff: has-critical-diff,
        total-diffs: total-diffs
      }
    )
    
    (if (> total-diffs u0)
      (var-set total-mismatches (+ (var-get total-mismatches) total-diffs))
      false
    )
    
    (ok comparison-id)
  )
)

;; Record dependency conflict between environments
(define-public (record-dependency-conflict
  (env1-id uint)
  (env2-id uint)
  (package-name (string-ascii 128))
  (version1 (string-ascii 32))
  (version2 (string-ascii 32))
  (severity (string-ascii 20)))
  (let
    (
      (conflict-id (var-get total-mismatches))
    )
    (map-set dependency-conflicts
      { conflict-id: conflict-id }
      {
        env1-id: env1-id,
        env2-id: env2-id,
        package-name: package-name,
        version1: version1,
        version2: version2,
        severity: severity
      }
    )
    (ok conflict-id)
  )
)

;; Verify an environment
(define-public (verify-environment (env-id uint))
  (let
    (
      (env-info (map-get? environments { env-id: env-id }))
    )
    (asserts! (is-some env-info) err-not-found)
    
    (match env-info
      env-data
      (begin
        (map-set environments
          { env-id: env-id }
          (merge env-data {
            is-verified: true,
            verification-count: (+ (get verification-count env-data) u1)
          })
        )
        (var-set verified-environments (+ (var-get verified-environments) u1))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only Functions

(define-read-only (get-environment (env-id uint))
  (map-get? environments { env-id: env-id })
)

(define-read-only (get-dependency (dep-id uint))
  (map-get? dependencies { dep-id: dep-id })
)

(define-read-only (get-config (env-id uint) (config-key (string-ascii 64)))
  (map-get? environment-configs { env-id: env-id, config-key: config-key })
)

(define-read-only (get-snapshot (env-id uint) (snapshot-height uint))
  (map-get? environment-snapshots { env-id: env-id, snapshot-height: snapshot-height })
)

(define-read-only (get-comparison (comparison-id uint))
  (map-get? parity-comparisons { comparison-id: comparison-id })
)

(define-read-only (get-conflict (conflict-id uint))
  (map-get? dependency-conflicts { conflict-id: conflict-id })
)

(define-read-only (get-statistics)
  {
    total-environments: (var-get environment-counter),
    total-dependencies: (var-get dependency-counter),
    total-comparisons: (var-get comparison-counter),
    total-mismatches: (var-get total-mismatches),
    verified-environments: (var-get verified-environments)
  }
)

(define-read-only (get-contract-owner)
  contract-owner
)

