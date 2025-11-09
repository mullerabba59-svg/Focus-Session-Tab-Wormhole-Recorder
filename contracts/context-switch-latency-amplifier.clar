;; title: context-switch-latency-amplifier
;; version: 1.0.0
;; summary: Measures the half-life of your original task after tab 5
;; description: Tracks context-switching behavior and calculates productivity degradation
;; as users open multiple tabs during research sessions.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-session-not-found (err u101))
(define-constant err-session-already-exists (err u102))
(define-constant err-session-already-ended (err u103))
(define-constant err-invalid-tab-count (err u104))
(define-constant err-invalid-timestamp (err u105))

;; Critical tab threshold after which latency amplification occurs
(define-constant critical-tab-threshold u5)
(define-constant max-tabs u100)
(define-constant max-retention-score u100)

;; Data Variables
(define-data-var session-counter uint u0)

;; Data Maps

;; Main session tracking map
(define-map sessions
  { session-id: uint }
  {
    user: principal,
    task-description: (string-ascii 256),
    start-timestamp: uint,
    end-timestamp: (optional uint),
    tab-count: uint,
    context-retention-score: uint,
    latency-amplification-factor: uint,
    is-active: bool
  }
)

;; Tab event tracking
(define-map tab-events
  { session-id: uint, tab-index: uint }
  {
    tab-id: uint,
    open-timestamp: uint,
    close-timestamp: (optional uint),
    switch-count: uint,
    time-active: uint
  }
)

;; User statistics
(define-map user-stats
  { user: principal }
  {
    total-sessions: uint,
    total-tabs-opened: uint,
    average-retention-score: uint,
    best-retention-score: uint,
    worst-retention-score: uint
  }
)

;; Public Functions

;; Initialize a new focus session
(define-public (initialize-session (task-description (string-ascii 256)))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (current-time stacks-block-height)
    )
    
    ;; Create new session
    (map-set sessions
      { session-id: session-id }
      {
        user: tx-sender,
        task-description: task-description,
        start-timestamp: current-time,
        end-timestamp: none,
        tab-count: u0,
        context-retention-score: max-retention-score,
        latency-amplification-factor: u0,
        is-active: true
      }
    )
    
    ;; Update session counter
    (var-set session-counter session-id)
    
    ;; Initialize user stats if first session
    (if (is-none (map-get? user-stats { user: tx-sender }))
      (map-set user-stats
        { user: tx-sender }
        {
          total-sessions: u0,
          total-tabs-opened: u0,
          average-retention-score: u0,
          best-retention-score: u0,
          worst-retention-score: max-retention-score
        }
      )
      true
    )
    
    (ok session-id)
  )
)

;; Record a new tab opening event
(define-public (record-tab-open (session-id uint) (tab-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
      (current-time stacks-block-height)
      (new-tab-count (+ (get tab-count session) u1))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-session-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (<= new-tab-count max-tabs) err-invalid-tab-count)
    
    ;; Record tab event
    (map-set tab-events
      { session-id: session-id, tab-index: new-tab-count }
      {
        tab-id: tab-id,
        open-timestamp: current-time,
        close-timestamp: none,
        switch-count: u0,
        time-active: u0
      }
    )
    
    ;; Update session with new tab count and recalculate metrics
    (let
      (
        (new-retention-score (calculate-retention-score new-tab-count))
        (new-amplification-factor (calculate-amplification-factor new-tab-count))
      )
      (map-set sessions
        { session-id: session-id }
        (merge session {
          tab-count: new-tab-count,
          context-retention-score: new-retention-score,
          latency-amplification-factor: new-amplification-factor
        })
      )
    )
    
    (ok new-tab-count)
  )
)

;; Record tab switch event
(define-public (record-tab-switch (session-id uint) (tab-index uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
      (tab-event (unwrap! (map-get? tab-events { session-id: session-id, tab-index: tab-index }) err-invalid-tab-count))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-session-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    
    ;; Increment switch count
    (map-set tab-events
      { session-id: session-id, tab-index: tab-index }
      (merge tab-event {
        switch-count: (+ (get switch-count tab-event) u1)
      })
    )
    
    (ok true)
  )
)

;; End the session and finalize metrics
(define-public (end-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
      (current-time stacks-block-height)
      (user-stat (unwrap! (map-get? user-stats { user: tx-sender }) err-unauthorized))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-session-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    
    ;; Update session as ended
    (map-set sessions
      { session-id: session-id }
      (merge session {
        end-timestamp: (some current-time),
        is-active: false
      })
    )
    
    ;; Update user statistics
    (let
      (
        (new-total-sessions (+ (get total-sessions user-stat) u1))
        (new-total-tabs (+ (get total-tabs-opened user-stat) (get tab-count session)))
        (retention-score (get context-retention-score session))
      )
      (map-set user-stats
        { user: tx-sender }
        {
          total-sessions: new-total-sessions,
          total-tabs-opened: new-total-tabs,
          average-retention-score: (/ (+ (* (get average-retention-score user-stat) (get total-sessions user-stat)) retention-score) new-total-sessions),
          best-retention-score: (if (> retention-score (get best-retention-score user-stat)) retention-score (get best-retention-score user-stat)),
          worst-retention-score: (if (< retention-score (get worst-retention-score user-stat)) retention-score (get worst-retention-score user-stat))
        }
      )
    )
    
    (ok true)
  )
)

;; Read-Only Functions

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

;; Get tab event details
(define-read-only (get-tab-event (session-id uint) (tab-index uint))
  (map-get? tab-events { session-id: session-id, tab-index: tab-index })
)

;; Get user statistics
(define-read-only (get-user-stats (user principal))
  (map-get? user-stats { user: user })
)

;; Calculate productivity score (0-100)
(define-read-only (calculate-productivity-score (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session
      (let
        (
          (retention (get context-retention-score session))
          (tab-count (get tab-count session))
          (tab-penalty (if (> tab-count u10) u20 u0))
        )
        (ok (if (>= retention tab-penalty) (- retention tab-penalty) u0))
      )
    err-session-not-found
  )
)

;; Private Functions

;; Calculate context retention score based on tab count
(define-private (calculate-retention-score (tab-count uint))
  (if (<= tab-count critical-tab-threshold)
    max-retention-score
    (let
      (
        (excess-tabs (- tab-count critical-tab-threshold))
        (decay-rate u8)
        (score-loss (* excess-tabs decay-rate))
      )
      (if (>= score-loss max-retention-score)
        u0
        (- max-retention-score score-loss)
      )
    )
  )
)

;; Calculate latency amplification factor
(define-private (calculate-amplification-factor (tab-count uint))
  (if (<= tab-count critical-tab-threshold)
    u0
    (let
      (
        (excess-tabs (- tab-count critical-tab-threshold))
      )
      (* excess-tabs u2)
    )
  )
)

