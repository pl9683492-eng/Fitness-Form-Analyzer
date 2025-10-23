;; title: form-evaluator
;; version: 1.0.0
;; summary: Compare detected pose against ideal form and flag errors
;; description: This contract evaluates workout form by comparing detected poses
;; against ideal form standards, calculates deviation scores, flags errors,
;; and provides detailed correction feedback for fitness improvement.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-evaluation (err u201))
(define-constant err-evaluation-not-found (err u202))
(define-constant err-invalid-score (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-standard-not-found (err u205))
(define-constant err-invalid-exercise (err u206))
(define-constant err-invalid-deviation (err u207))

;; Score ranges
(define-constant min-score u0)
(define-constant max-score u100)

;; Form quality thresholds
(define-constant excellent-threshold u90)
(define-constant good-threshold u75)
(define-constant acceptable-threshold u60)

;; Exercise type constants (matching pose-detector)
(define-constant exercise-squat u1)
(define-constant exercise-deadlift u2)
(define-constant exercise-benchpress u3)
(define-constant exercise-overheadpress u4)
(define-constant exercise-pullup u5)
(define-constant exercise-pushup u6)
(define-constant exercise-lunge u7)

;; Error severity levels
(define-constant severity-minor u1)
(define-constant severity-moderate u2)
(define-constant severity-severe u3)

;; data vars
(define-data-var evaluation-counter uint u0)
(define-data-var standard-counter uint u0)
(define-data-var total-evaluations uint u0)
(define-data-var total-errors-flagged uint u0)

;; data maps
;; Store ideal form standards for exercises
(define-map form-standards
  { exercise-type: uint, standard-name: (string-ascii 30) }
  {
    ideal-angle: uint,
    min-acceptable: uint,
    max-acceptable: uint,
    weight: uint  ;; Importance weight (1-10)
  }
)

;; Store form evaluations
(define-map evaluations
  { evaluation-id: uint }
  {
    user: principal,
    pose-id: uint,
    exercise-type: uint,
    timestamp: uint,
    overall-score: uint,
    
    ;; Individual joint scores
    left-shoulder-score: uint,
    right-shoulder-score: uint,
    left-elbow-score: uint,
    right-elbow-score: uint,
    left-hip-score: uint,
    right-hip-score: uint,
    left-knee-score: uint,
    right-knee-score: uint,
    spine-score: uint,
    
    total-errors: uint,
    needs-correction: bool
  }
)

;; Store detected form errors
(define-map form-errors
  { evaluation-id: uint, error-index: uint }
  {
    joint-name: (string-ascii 30),
    error-type: (string-ascii 50),
    severity: uint,
    deviation: uint,
    correction: (string-ascii 100)
  }
)

;; Track user evaluation history
(define-map user-evaluations
  { user: principal, evaluation-index: uint }
  { evaluation-id: uint }
)

(define-map user-evaluation-count
  { user: principal }
  { count: uint }
)

;; Track user improvement over time
(define-map user-stats
  { user: principal, exercise-type: uint }
  {
    total-attempts: uint,
    average-score: uint,
    best-score: uint,
    last-score: uint,
    improvement-trend: int  ;; Positive = improving, negative = declining
  }
)

;; public functions

;; Set ideal form standard for an exercise
(define-public (set-form-standard 
    (exercise-type uint)
    (standard-name (string-ascii 30))
    (ideal-angle uint)
    (min-acceptable uint)
    (max-acceptable uint)
    (weight uint))
  (begin
    ;; Only contract owner can set standards
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Validate inputs
    (asserts! (and (>= exercise-type u1) (<= exercise-type u7)) err-invalid-exercise)
    (asserts! (<= ideal-angle u360) err-invalid-deviation)
    (asserts! (and (<= min-acceptable ideal-angle) (>= max-acceptable ideal-angle)) err-invalid-deviation)
    (asserts! (and (>= weight u1) (<= weight u10)) err-invalid-deviation)
    
    ;; Set standard
    (map-set form-standards
      { exercise-type: exercise-type, standard-name: standard-name }
      {
        ideal-angle: ideal-angle,
        min-acceptable: min-acceptable,
        max-acceptable: max-acceptable,
        weight: weight
      }
    )
    
    (var-set standard-counter (+ (var-get standard-counter) u1))
    (ok true)
  )
)

;; Evaluate a pose and calculate scores
(define-public (evaluate-pose
    (pose-id uint)
    (exercise-type uint)
    (left-shoulder uint) (right-shoulder uint)
    (left-elbow uint) (right-elbow uint)
    (left-hip uint) (right-hip uint)
    (left-knee uint) (right-knee uint)
    (spine uint))
  (let
    (
      (evaluation-id (+ (var-get evaluation-counter) u1))
      (user-count (default-to u0 (get count (map-get? user-evaluation-count { user: tx-sender }))))
      
      ;; Calculate individual joint scores (simplified scoring)
      (ls-score (calculate-joint-score left-shoulder u90 u70 u110))  ;; Example ideal ranges
      (rs-score (calculate-joint-score right-shoulder u90 u70 u110))
      (le-score (calculate-joint-score left-elbow u90 u60 u120))
      (re-score (calculate-joint-score right-elbow u90 u60 u120))
      (lh-score (calculate-joint-score left-hip u90 u70 u110))
      (rh-score (calculate-joint-score right-hip u90 u70 u110))
      (lk-score (calculate-joint-score left-knee u90 u70 u120))
      (rk-score (calculate-joint-score right-knee u90 u70 u120))
      (sp-score (calculate-joint-score spine u180 u160 u200))
      
      ;; Calculate overall score (average of all joints)
      (total (+ (+ (+ ls-score rs-score) (+ le-score re-score))
                (+ (+ lh-score rh-score) (+ lk-score rk-score))))
      (overall (/ (+ total sp-score) u9))
      (error-count u0)
    )
    ;; Validate exercise type
    (asserts! (and (>= exercise-type u1) (<= exercise-type u7)) err-invalid-exercise)
    
    ;; Store evaluation
    (map-set evaluations
      { evaluation-id: evaluation-id }
      {
        user: tx-sender,
        pose-id: pose-id,
        exercise-type: exercise-type,
        timestamp: stacks-block-height,
        overall-score: overall,
        left-shoulder-score: ls-score,
        right-shoulder-score: rs-score,
        left-elbow-score: le-score,
        right-elbow-score: re-score,
        left-hip-score: lh-score,
        right-hip-score: rh-score,
        left-knee-score: lk-score,
        right-knee-score: rk-score,
        spine-score: sp-score,
        total-errors: error-count,
        needs-correction: (< overall acceptable-threshold)
      }
    )
    
    ;; Update user evaluation tracking
    (map-set user-evaluations
      { user: tx-sender, evaluation-index: user-count }
      { evaluation-id: evaluation-id }
    )
    
    (map-set user-evaluation-count
      { user: tx-sender }
      { count: (+ user-count u1) }
    )
    
    ;; Update user stats
    (update-user-stats tx-sender exercise-type overall)
    
    ;; Update counters
    (var-set evaluation-counter evaluation-id)
    (var-set total-evaluations (+ (var-get total-evaluations) u1))
    
    (ok evaluation-id)
  )
)

;; Flag a form error
(define-public (flag-error
    (evaluation-id uint)
    (error-index uint)
    (joint-name (string-ascii 30))
    (error-type (string-ascii 50))
    (severity uint)
    (deviation uint)
    (correction (string-ascii 100)))
  (let
    (
      (eval-data (unwrap! (map-get? evaluations { evaluation-id: evaluation-id }) err-evaluation-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq (get user eval-data) tx-sender) err-unauthorized)
    
    ;; Validate severity
    (asserts! (and (>= severity u1) (<= severity u3)) err-invalid-evaluation)
    
    ;; Store error
    (map-set form-errors
      { evaluation-id: evaluation-id, error-index: error-index }
      {
        joint-name: joint-name,
        error-type: error-type,
        severity: severity,
        deviation: deviation,
        correction: correction
      }
    )
    
    ;; Update error count
    (map-set evaluations
      { evaluation-id: evaluation-id }
      (merge eval-data { total-errors: (+ (get total-errors eval-data) u1) })
    )
    
    (var-set total-errors-flagged (+ (var-get total-errors-flagged) u1))
    (ok true)
  )
)

;; read only functions

;; Get evaluation details
(define-read-only (get-evaluation (evaluation-id uint))
  (ok (map-get? evaluations { evaluation-id: evaluation-id }))
)

;; Get form error details
(define-read-only (get-form-error (evaluation-id uint) (error-index uint))
  (ok (map-get? form-errors { evaluation-id: evaluation-id, error-index: error-index }))
)

;; Get form standard
(define-read-only (get-form-standard (exercise-type uint) (standard-name (string-ascii 30)))
  (ok (map-get? form-standards { exercise-type: exercise-type, standard-name: standard-name }))
)

;; Get user stats for exercise
(define-read-only (get-user-stats (user principal) (exercise-type uint))
  (ok (map-get? user-stats { user: user, exercise-type: exercise-type }))
)

;; Get user evaluation count
(define-read-only (get-user-evaluation-count (user principal))
  (ok (default-to u0 (get count (map-get? user-evaluation-count { user: user }))))
)

;; Get user evaluation by index
(define-read-only (get-user-evaluation (user principal) (evaluation-index uint))
  (ok (map-get? user-evaluations { user: user, evaluation-index: evaluation-index }))
)

;; Get total evaluations
(define-read-only (get-total-evaluations)
  (ok (var-get total-evaluations))
)

;; Get total errors flagged
(define-read-only (get-total-errors)
  (ok (var-get total-errors-flagged))
)

;; private functions

;; Calculate score for a joint based on angle and acceptable range
(define-private (calculate-joint-score (actual uint) (ideal uint) (min-accept uint) (max-accept uint))
  (if (and (>= actual min-accept) (<= actual max-accept))
    ;; Within acceptable range - calculate proportional score
    (if (is-eq actual ideal)
      u100  ;; Perfect score
      (let
        (
          (deviation (if (> actual ideal) (- actual ideal) (- ideal actual)))
          (max-dev (if (> actual ideal) (- max-accept ideal) (- ideal min-accept)))
        )
        ;; Score decreases proportionally with deviation
        (- u100 (/ (* deviation u40) max-dev))  ;; Max 40 point deduction within range
      )
    )
    ;; Outside acceptable range - low score
    (let
      (
        (deviation (if (< actual min-accept) (- min-accept actual) (- actual max-accept)))
      )
      ;; Severe penalty for being outside range
      (if (> deviation u30)
        u0  ;; Very poor form
        (- u50 deviation)  ;; Some points for being close
      )
    )
  )
)

;; Update user statistics
(define-private (update-user-stats (user principal) (exercise-type uint) (new-score uint))
  (let
    (
      (current-stats (default-to 
        { total-attempts: u0, average-score: u0, best-score: u0, last-score: u0, improvement-trend: 0 }
        (map-get? user-stats { user: user, exercise-type: exercise-type })))
      (attempts (+ (get total-attempts current-stats) u1))
      (new-avg (/ (+ (* (get average-score current-stats) (get total-attempts current-stats)) new-score) attempts))
      (new-best (if (> new-score (get best-score current-stats)) new-score (get best-score current-stats)))
      (trend (if (> new-score (get last-score current-stats)) 1 -1))
    )
    (map-set user-stats
      { user: user, exercise-type: exercise-type }
      {
        total-attempts: attempts,
        average-score: new-avg,
        best-score: new-best,
        last-score: new-score,
        improvement-trend: trend
      }
    )
    true
  )
)

