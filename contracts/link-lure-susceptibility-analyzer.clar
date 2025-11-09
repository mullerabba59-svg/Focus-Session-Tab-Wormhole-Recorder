;; title: link-lure-susceptibility-analyzer
;; version: 1.0.0
;; summary: Scores clickbait gravitational pull on your productivity
;; description: Analyzes link click behavior patterns and calculates susceptibility
;; to distraction during focused work sessions.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-tracking-not-found (err u201))
(define-constant err-tracking-already-exists (err u202))
(define-constant err-tracking-already-ended (err u203))
(define-constant err-invalid-link-id (err u204))
(define-constant err-invalid-relevance-score (err u205))
(define-constant err-invalid-engagement (err u206))

;; Thresholds and limits
(define-constant max-relevance-score u100)
(define-constant high-relevance-threshold u70)
(define-constant medium-relevance-threshold u40)
(define-constant max-links u200)
(define-constant susceptibility-excellent u20)
(define-constant susceptibility-good u40)
(define-constant susceptibility-fair u60)
(define-constant susceptibility-poor u80)

;; Data Variables
(define-data-var tracking-counter uint u0)

;; Data Maps

;; Main tracking session map
(define-map tracking-sessions
  { tracking-id: uint }
  {
    user: principal,
    initial-task: (string-ascii 256),
    start-timestamp: uint,
    end-timestamp: (optional uint),
    total-links-clicked: uint,
    relevant-links: uint,
    distraction-links: uint,
    total-engagement-time: uint,
    susceptibility-score: uint,
    is-active: bool
  }
)

;; Individual link interaction tracking
(define-map link-interactions
  { tracking-id: uint, link-index: uint }
  {
    link-id: uint,
    click-timestamp: uint,
    engagement-duration: uint,
    relevance-score: uint,
    is-distraction: bool,
    parent-link-index: (optional uint),
    depth-level: uint
  }
)

;; User susceptibility profile
(define-map user-profiles
  { user: principal }
  {
    total-tracking-sessions: uint,
    total-links-analyzed: uint,
    average-susceptibility: uint,
    best-susceptibility: uint,
    worst-susceptibility: uint,
    distraction-rate: uint,
    total-time-distracted: uint
  }
)

;; Domain-specific distraction patterns
(define-map domain-patterns
  { user: principal, domain-hash: uint }
  {
    visit-count: uint,
    total-engagement: uint,
    average-relevance: uint,
    distraction-frequency: uint
  }
)

;; Public Functions

;; Start a new link tracking session
(define-public (start-tracking (initial-task (string-ascii 256)))
  (let
    (
      (tracking-id (+ (var-get tracking-counter) u1))
      (current-time stacks-block-height)
    )
    ;; Create new tracking session
    (map-set tracking-sessions
      { tracking-id: tracking-id }
      {
        user: tx-sender,
        initial-task: initial-task,
        start-timestamp: current-time,
        end-timestamp: none,
        total-links-clicked: u0,
        relevant-links: u0,
        distraction-links: u0,
        total-engagement-time: u0,
        susceptibility-score: u0,
        is-active: true
      }
    )
    
    ;; Update tracking counter
    (var-set tracking-counter tracking-id)
    
    ;; Initialize user profile if first session
    (if (is-none (map-get? user-profiles { user: tx-sender }))
      (map-set user-profiles
        { user: tx-sender }
        {
          total-tracking-sessions: u0,
          total-links-analyzed: u0,
          average-susceptibility: u0,
          best-susceptibility: u100,
          worst-susceptibility: u0,
          distraction-rate: u0,
          total-time-distracted: u0
        }
      )
      true
    )
    
    (ok tracking-id)
  )
)

;; Record a link click interaction
(define-public (record-link-click 
    (tracking-id uint) 
    (link-id uint) 
    (relevance-score uint)
    (parent-link-index (optional uint))
  )
  (let
    (
      (session (unwrap! (map-get? tracking-sessions { tracking-id: tracking-id }) err-tracking-not-found))
      (current-time stacks-block-height)
      (new-link-count (+ (get total-links-clicked session) u1))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-tracking-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (<= new-link-count max-links) err-invalid-link-id)
    (asserts! (<= relevance-score max-relevance-score) err-invalid-relevance-score)
    
    ;; Determine if link is a distraction
    (let
      (
        (is-distraction (< relevance-score medium-relevance-threshold))
        (depth (calculate-depth parent-link-index))
      )
      ;; Record link interaction
      (map-set link-interactions
        { tracking-id: tracking-id, link-index: new-link-count }
        {
          link-id: link-id,
          click-timestamp: current-time,
          engagement-duration: u0,
          relevance-score: relevance-score,
          is-distraction: is-distraction,
          parent-link-index: parent-link-index,
          depth-level: depth
        }
      )
      
      ;; Update session counters
      (map-set tracking-sessions
        { tracking-id: tracking-id }
        (merge session {
          total-links-clicked: new-link-count,
          relevant-links: (if is-distraction (get relevant-links session) (+ (get relevant-links session) u1)),
          distraction-links: (if is-distraction (+ (get distraction-links session) u1) (get distraction-links session))
        })
      )
    )
    
    (ok new-link-count)
  )
)

;; Update engagement duration for a link
(define-public (update-engagement (tracking-id uint) (link-index uint) (duration uint))
  (let
    (
      (session (unwrap! (map-get? tracking-sessions { tracking-id: tracking-id }) err-tracking-not-found))
      (link-data (unwrap! (map-get? link-interactions { tracking-id: tracking-id, link-index: link-index }) err-invalid-link-id))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-tracking-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    (asserts! (> duration u0) err-invalid-engagement)
    
    ;; Update link engagement
    (map-set link-interactions
      { tracking-id: tracking-id, link-index: link-index }
      (merge link-data {
        engagement-duration: duration
      })
    )
    
    ;; Update session total engagement
    (map-set tracking-sessions
      { tracking-id: tracking-id }
      (merge session {
        total-engagement-time: (+ (get total-engagement-time session) duration)
      })
    )
    
    (ok true)
  )
)

;; Record domain-specific pattern
(define-public (record-domain-pattern (domain-hash uint) (relevance uint) (engagement uint))
  (let
    (
      (existing-pattern (map-get? domain-patterns { user: tx-sender, domain-hash: domain-hash }))
    )
    (match existing-pattern
      pattern
        (let
          (
            (new-visit-count (+ (get visit-count pattern) u1))
            (new-total-engagement (+ (get total-engagement pattern) engagement))
            (new-avg-relevance (/ (+ (* (get average-relevance pattern) (get visit-count pattern)) relevance) new-visit-count))
          )
          (map-set domain-patterns
            { user: tx-sender, domain-hash: domain-hash }
            {
              visit-count: new-visit-count,
              total-engagement: new-total-engagement,
              average-relevance: new-avg-relevance,
              distraction-frequency: (if (< relevance medium-relevance-threshold) 
                                        (+ (get distraction-frequency pattern) u1) 
                                        (get distraction-frequency pattern))
            }
          )
          (ok true)
        )
      ;; First visit to this domain
      (begin
        (map-set domain-patterns
          { user: tx-sender, domain-hash: domain-hash }
          {
            visit-count: u1,
            total-engagement: engagement,
            average-relevance: relevance,
            distraction-frequency: (if (< relevance medium-relevance-threshold) u1 u0)
          }
        )
        (ok true)
      )
    )
  )
)

;; End tracking session and calculate final susceptibility score
(define-public (end-tracking (tracking-id uint))
  (let
    (
      (session (unwrap! (map-get? tracking-sessions { tracking-id: tracking-id }) err-tracking-not-found))
      (current-time stacks-block-height)
      (user-profile (unwrap! (map-get? user-profiles { user: tx-sender }) err-unauthorized))
    )
    ;; Verify session is active and belongs to caller
    (asserts! (get is-active session) err-tracking-already-ended)
    (asserts! (is-eq (get user session) tx-sender) err-unauthorized)
    
    ;; Calculate final susceptibility score
    (let
      (
        (total-links (get total-links-clicked session))
        (distraction-links (get distraction-links session))
        (susceptibility (if (> total-links u0)
                          (/ (* distraction-links u100) total-links)
                          u0))
      )
      ;; Update session with final score
      (map-set tracking-sessions
        { tracking-id: tracking-id }
        (merge session {
          end-timestamp: (some current-time),
          susceptibility-score: susceptibility,
          is-active: false
        })
      )
      
      ;; Update user profile
      (let
        (
          (new-total-sessions (+ (get total-tracking-sessions user-profile) u1))
          (new-total-links (+ (get total-links-analyzed user-profile) total-links))
          (new-distraction-time (+ (get total-time-distracted user-profile) (get total-engagement-time session)))
        )
        (map-set user-profiles
          { user: tx-sender }
          {
            total-tracking-sessions: new-total-sessions,
            total-links-analyzed: new-total-links,
            average-susceptibility: (/ (+ (* (get average-susceptibility user-profile) (get total-tracking-sessions user-profile)) susceptibility) new-total-sessions),
            best-susceptibility: (if (< susceptibility (get best-susceptibility user-profile)) susceptibility (get best-susceptibility user-profile)),
            worst-susceptibility: (if (> susceptibility (get worst-susceptibility user-profile)) susceptibility (get worst-susceptibility user-profile)),
            distraction-rate: (if (> new-total-links u0) (/ (* distraction-links u100) new-total-links) u0),
            total-time-distracted: new-distraction-time
          }
        )
      )
      
      (ok susceptibility)
    )
  )
)

;; Read-Only Functions

;; Get tracking session details
(define-read-only (get-tracking-session (tracking-id uint))
  (map-get? tracking-sessions { tracking-id: tracking-id })
)

;; Get link interaction details
(define-read-only (get-link-interaction (tracking-id uint) (link-index uint))
  (map-get? link-interactions { tracking-id: tracking-id, link-index: link-index })
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles { user: user })
)

;; Get domain pattern
(define-read-only (get-domain-pattern (user principal) (domain-hash uint))
  (map-get? domain-patterns { user: user, domain-hash: domain-hash })
)

;; Calculate productivity impact score
(define-read-only (calculate-productivity-impact (tracking-id uint))
  (match (map-get? tracking-sessions { tracking-id: tracking-id })
    session
      (let
        (
          (susceptibility (get susceptibility-score session))
          (total-time (get total-engagement-time session))
          (impact-score (if (> total-time u0)
                          (/ (* susceptibility total-time) u100)
                          u0))
        )
        (ok impact-score)
      )
    err-tracking-not-found
  )
)

;; Get susceptibility rating as string representation
(define-read-only (get-susceptibility-rating (susceptibility-score uint))
  (if (<= susceptibility-score susceptibility-excellent)
    "Excellent"
    (if (<= susceptibility-score susceptibility-good)
      "Good"
      (if (<= susceptibility-score susceptibility-fair)
        "Fair"
        (if (<= susceptibility-score susceptibility-poor)
          "Poor"
          "Critical"
        )
      )
    )
  )
)

;; Private Functions

;; Calculate depth level from parent link
(define-private (calculate-depth (parent-link-index (optional uint)))
  (match parent-link-index
    index u1
    u0
  )
)

;; Calculate weighted relevance score
(define-private (calculate-weighted-relevance (relevance uint) (engagement uint))
  (if (> engagement u0)
    (/ (* relevance engagement) u100)
    u0
  )
)

