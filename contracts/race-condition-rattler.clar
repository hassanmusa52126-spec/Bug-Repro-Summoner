;; race-condition-rattler
;; Shakes threads until truth falls out
;; A comprehensive system for tracking and analyzing race conditions in concurrent systems

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-input (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var event-counter uint u0)
(define-data-var thread-counter uint u0)
(define-data-var session-counter uint u0)
(define-data-var total-reproductions uint u0)
(define-data-var active-sessions uint u0)

;; Data Maps
(define-map race-events
  { event-id: uint }
  {
    thread-id: uint,
    session-id: uint,
    execution-order: uint,
    timestamp: uint,
    reporter: principal,
    severity: (string-ascii 20),
    reproduced: bool,
    description: (string-utf8 256)
  }
)

(define-map thread-registry
  { thread-id: uint }
  {
    name: (string-ascii 64),
    created-at: uint,
    owner: principal,
    total-events: uint,
    critical-events: uint
  }
)

(define-map reproduction-sessions
  { session-id: uint }
  {
    created-by: principal,
    started-at: uint,
    ended-at: uint,
    event-count: uint,
    success-rate: uint,
    is-active: bool,
    environment-hash: (buff 32)
  }
)

(define-map thread-execution-order
  { session-id: uint, thread-id: uint }
  {
    execution-sequence: uint,
    timestamp: uint,
    lock-acquired: bool,
    lock-released: bool
  }
)

(define-map event-analysis
  { event-id: uint }
  {
    pattern-detected: bool,
    repetition-count: uint,
    related-events: (list 10 uint),
    root-cause: (string-utf8 256)
  }
)

;; Private Functions

(define-private (is-valid-severity (severity (string-ascii 20)))
  (or
    (is-eq severity "low")
    (or (is-eq severity "medium")
    (or (is-eq severity "high")
    (is-eq severity "critical")))
  )
)

(define-private (increment-event-counter)
  (let ((current (var-get event-counter)))
    (var-set event-counter (+ current u1))
    current
  )
)

(define-private (increment-thread-counter)
  (let ((current (var-get thread-counter)))
    (var-set thread-counter (+ current u1))
    current
  )
)

(define-private (increment-session-counter)
  (let ((current (var-get session-counter)))
    (var-set session-counter (+ current u1))
    current
  )
)

(define-private (calculate-success-rate (successful uint) (total uint))
  (if (is-eq total u0)
    u0
    (/ (* successful u100) total)
  )
)

;; Public Functions

;; Register a new thread for tracking
(define-public (register-thread (name (string-ascii 64)))
  (let
    (
      (thread-id (increment-thread-counter))
    )
    (map-set thread-registry
      { thread-id: thread-id }
      {
        name: name,
        created-at: stacks-block-height,
        owner: tx-sender,
        total-events: u0,
        critical-events: u0
      }
    )
    (ok thread-id)
  )
)

;; Create a new reproduction session
(define-public (start-reproduction-session (env-hash (buff 32)))
  (let
    (
      (session-id (increment-session-counter))
    )
    (map-set reproduction-sessions
      { session-id: session-id }
      {
        created-by: tx-sender,
        started-at: stacks-block-height,
        ended-at: u0,
        event-count: u0,
        success-rate: u0,
        is-active: true,
        environment-hash: env-hash
      }
    )
    (var-set active-sessions (+ (var-get active-sessions) u1))
    (ok session-id)
  )
)

;; Log a race condition event
(define-public (log-race-event 
  (thread-id uint)
  (session-id uint)
  (execution-order uint)
  (severity (string-ascii 20))
  (description (string-utf8 256)))
  (let
    (
      (event-id (increment-event-counter))
      (thread-info (map-get? thread-registry { thread-id: thread-id }))
      (session-info (map-get? reproduction-sessions { session-id: session-id }))
    )
    (asserts! (is-valid-severity severity) err-invalid-input)
    (asserts! (is-some thread-info) err-not-found)
    (asserts! (is-some session-info) err-not-found)
    
    (map-set race-events
      { event-id: event-id }
      {
        thread-id: thread-id,
        session-id: session-id,
        execution-order: execution-order,
        timestamp: stacks-block-height,
        reporter: tx-sender,
        severity: severity,
        reproduced: false,
        description: description
      }
    )
    
    ;; Update thread statistics
    (match thread-info
      thread-data
      (map-set thread-registry
        { thread-id: thread-id }
        (merge thread-data {
          total-events: (+ (get total-events thread-data) u1),
          critical-events: (if (is-eq severity "critical")
            (+ (get critical-events thread-data) u1)
            (get critical-events thread-data))
        })
      )
      false
    )
    
    (ok event-id)
  )
)

;; Mark an event as successfully reproduced
(define-public (mark-reproduced (event-id uint))
  (let
    (
      (event-info (map-get? race-events { event-id: event-id }))
    )
    (asserts! (is-some event-info) err-not-found)
    
    (match event-info
      event-data
      (begin
        (map-set race-events
          { event-id: event-id }
          (merge event-data { reproduced: true })
        )
        (var-set total-reproductions (+ (var-get total-reproductions) u1))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Record thread execution order within a session
(define-public (record-execution-order
  (session-id uint)
  (thread-id uint)
  (sequence uint)
  (lock-acquired bool)
  (lock-released bool))
  (begin
    (map-set thread-execution-order
      { session-id: session-id, thread-id: thread-id }
      {
        execution-sequence: sequence,
        timestamp: stacks-block-height,
        lock-acquired: lock-acquired,
        lock-released: lock-released
      }
    )
    (ok true)
  )
)

;; Add analysis data for an event
(define-public (add-event-analysis
  (event-id uint)
  (pattern-detected bool)
  (repetition-count uint)
  (related-events (list 10 uint))
  (root-cause (string-utf8 256)))
  (let
    (
      (event-info (map-get? race-events { event-id: event-id }))
    )
    (asserts! (is-some event-info) err-not-found)
    
    (map-set event-analysis
      { event-id: event-id }
      {
        pattern-detected: pattern-detected,
        repetition-count: repetition-count,
        related-events: related-events,
        root-cause: root-cause
      }
    )
    (ok true)
  )
)

;; End a reproduction session
(define-public (end-reproduction-session 
  (session-id uint)
  (successful-reproductions uint)
  (total-attempts uint))
  (let
    (
      (session-info (map-get? reproduction-sessions { session-id: session-id }))
    )
    (asserts! (is-some session-info) err-not-found)
    
    (match session-info
      session-data
      (begin
        (asserts! (is-eq (get created-by session-data) tx-sender) err-unauthorized)
        (asserts! (get is-active session-data) err-invalid-input)
        
        (map-set reproduction-sessions
          { session-id: session-id }
          (merge session-data {
            ended-at: stacks-block-height,
            is-active: false,
            success-rate: (calculate-success-rate successful-reproductions total-attempts)
          })
        )
        (var-set active-sessions (- (var-get active-sessions) u1))
        (ok true)
      )
      err-not-found
    )
  )
)

;; Read-only Functions

(define-read-only (get-event (event-id uint))
  (map-get? race-events { event-id: event-id })
)

(define-read-only (get-thread-info (thread-id uint))
  (map-get? thread-registry { thread-id: thread-id })
)

(define-read-only (get-session-info (session-id uint))
  (map-get? reproduction-sessions { session-id: session-id })
)

(define-read-only (get-execution-order (session-id uint) (thread-id uint))
  (map-get? thread-execution-order { session-id: session-id, thread-id: thread-id })
)

(define-read-only (get-event-analysis (event-id uint))
  (map-get? event-analysis { event-id: event-id })
)

(define-read-only (get-statistics)
  {
    total-events: (var-get event-counter),
    total-threads: (var-get thread-counter),
    total-sessions: (var-get session-counter),
    total-reproductions: (var-get total-reproductions),
    active-sessions: (var-get active-sessions)
  }
)

(define-read-only (get-contract-owner)
  contract-owner
)

