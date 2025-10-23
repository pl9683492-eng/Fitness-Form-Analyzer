;; title: pose-detector
;; version: 1.0.0
;; summary: Extract joint angles and body keypoints from video frames
;; description: This contract manages the detection and storage of body pose data
;; extracted from workout videos or real-time camera feeds. It tracks joint angles,
;; keypoint coordinates, and maintains workout session data for fitness form analysis.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-session (err u101))
(define-constant err-invalid-pose (err u102))
(define-constant err-invalid-angle (err u103))
(define-constant err-session-not-found (err u104))
(define-constant err-unauthorized (err u105))
(define-constant err-invalid-exercise (err u106))
(define-constant err-pose-not-found (err u107))

;; Valid angle range: 0-360 degrees
(define-constant min-angle u0)
(define-constant max-angle u360)

;; Exercise type constants
(define-constant exercise-squat u1)
(define-constant exercise-deadlift u2)
(define-constant exercise-benchpress u3)
(define-constant exercise-overheadpress u4)
(define-constant exercise-pullup u5)
(define-constant exercise-pushup u6)
(define-constant exercise-lunge u7)

;; data vars
(define-data-var session-counter uint u0)
(define-data-var pose-counter uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-poses-recorded uint u0)

;; data maps
;; Store workout sessions
(define-map sessions
  { session-id: uint }
  {
    owner: principal,
    exercise-type: uint,
    start-time: uint,
    end-time: uint,
    is-active: bool,
    total-poses: uint
  }
)

;; Store individual pose data with joint angles
(define-map poses
  { pose-id: uint }
  {
    session-id: uint,
    timestamp: uint,
    owner: principal,
    
    ;; Joint angles (in degrees)
    left-shoulder-angle: uint,
    right-shoulder-angle: uint,
    left-elbow-angle: uint,
    right-elbow-angle: uint,
    left-hip-angle: uint,
    right-hip-angle: uint,
    left-knee-angle: uint,
    right-knee-angle: uint,
    spine-angle: uint
  }
)

;; Store keypoint coordinates (x, y values)
(define-map keypoints
  { pose-id: uint, keypoint-name: (string-ascii 20) }
  {
    x-coordinate: int,
    y-coordinate: int,
    confidence: uint  ;; 0-100 confidence score
  }
)

;; Track user session history
(define-map user-sessions
  { owner: principal, session-index: uint }
  { session-id: uint }
)

(define-map user-session-count
  { owner: principal }
  { count: uint }
)

;; public functions

;; Create a new workout session
(define-public (create-session (exercise-type uint))
  (let
    (
      (session-id (+ (var-get session-counter) u1))
      (user-count (default-to u0 (get count (map-get? user-session-count { owner: tx-sender }))))
    )
    ;; Validate exercise type
    (asserts! (and (>= exercise-type u1) (<= exercise-type u7)) err-invalid-exercise)
    
    ;; Create session
    (map-set sessions
      { session-id: session-id }
      {
        owner: tx-sender,
        exercise-type: exercise-type,
        start-time: stacks-block-height,
        end-time: u0,
        is-active: true,
        total-poses: u0
      }
    )
    
    ;; Update user session tracking
    (map-set user-sessions
      { owner: tx-sender, session-index: user-count }
      { session-id: session-id }
    )
    
    (map-set user-session-count
      { owner: tx-sender }
      { count: (+ user-count u1) }
    )
    
    ;; Update counters
    (var-set session-counter session-id)
    (var-set total-sessions (+ (var-get total-sessions) u1))
    
    (ok session-id)
  )
)

;; Record a pose with joint angles
(define-public (record-pose
    (session-id uint)
    (left-shoulder uint) (right-shoulder uint)
    (left-elbow uint) (right-elbow uint)
    (left-hip uint) (right-hip uint)
    (left-knee uint) (right-knee uint)
    (spine uint))
  (let
    (
      (pose-id (+ (var-get pose-counter) u1))
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
    )
    ;; Verify session ownership and active status
    (asserts! (is-eq (get owner session-data) tx-sender) err-unauthorized)
    (asserts! (get is-active session-data) err-invalid-session)
    
    ;; Validate all angles are within range
    (asserts! (and (<= left-shoulder max-angle) (<= right-shoulder max-angle)) err-invalid-angle)
    (asserts! (and (<= left-elbow max-angle) (<= right-elbow max-angle)) err-invalid-angle)
    (asserts! (and (<= left-hip max-angle) (<= right-hip max-angle)) err-invalid-angle)
    (asserts! (and (<= left-knee max-angle) (<= right-knee max-angle)) err-invalid-angle)
    (asserts! (<= spine max-angle) err-invalid-angle)
    
    ;; Store pose data
    (map-set poses
      { pose-id: pose-id }
      {
        session-id: session-id,
        timestamp: stacks-block-height,
        owner: tx-sender,
        left-shoulder-angle: left-shoulder,
        right-shoulder-angle: right-shoulder,
        left-elbow-angle: left-elbow,
        right-elbow-angle: right-elbow,
        left-hip-angle: left-hip,
        right-hip-angle: right-hip,
        left-knee-angle: left-knee,
        right-knee-angle: right-knee,
        spine-angle: spine
      }
    )
    
    ;; Update session pose count
    (map-set sessions
      { session-id: session-id }
      (merge session-data { total-poses: (+ (get total-poses session-data) u1) })
    )
    
    ;; Update counters
    (var-set pose-counter pose-id)
    (var-set total-poses-recorded (+ (var-get total-poses-recorded) u1))
    
    (ok pose-id)
  )
)

;; Store keypoint coordinate data
(define-public (store-keypoint (pose-id uint) (keypoint-name (string-ascii 20)) (x int) (y int) (confidence uint))
  (let
    (
      (pose-data (unwrap! (map-get? poses { pose-id: pose-id }) err-pose-not-found))
    )
    ;; Verify pose ownership
    (asserts! (is-eq (get owner pose-data) tx-sender) err-unauthorized)
    
    ;; Validate confidence score (0-100)
    (asserts! (<= confidence u100) err-invalid-pose)
    
    ;; Store keypoint
    (map-set keypoints
      { pose-id: pose-id, keypoint-name: keypoint-name }
      {
        x-coordinate: x,
        y-coordinate: y,
        confidence: confidence
      }
    )
    
    (ok true)
  )
)

;; End an active workout session
(define-public (end-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions { session-id: session-id }) err-session-not-found))
    )
    ;; Verify ownership and active status
    (asserts! (is-eq (get owner session-data) tx-sender) err-unauthorized)
    (asserts! (get is-active session-data) err-invalid-session)
    
    ;; Update session
    (map-set sessions
      { session-id: session-id }
      (merge session-data { 
        is-active: false,
        end-time: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; read only functions

;; Get session details
(define-read-only (get-session (session-id uint))
  (ok (map-get? sessions { session-id: session-id }))
)

;; Get pose details
(define-read-only (get-pose (pose-id uint))
  (ok (map-get? poses { pose-id: pose-id }))
)

;; Get keypoint data
(define-read-only (get-keypoint (pose-id uint) (keypoint-name (string-ascii 20)))
  (ok (map-get? keypoints { pose-id: pose-id, keypoint-name: keypoint-name }))
)

;; Get user session count
(define-read-only (get-user-session-count (user principal))
  (ok (default-to u0 (get count (map-get? user-session-count { owner: user }))))
)

;; Get user session by index
(define-read-only (get-user-session (user principal) (session-index uint))
  (ok (map-get? user-sessions { owner: user, session-index: session-index }))
)

;; Get total sessions created
(define-read-only (get-total-sessions)
  (ok (var-get total-sessions))
)

;; Get total poses recorded
(define-read-only (get-total-poses)
  (ok (var-get total-poses-recorded))
)

;; Get current session counter
(define-read-only (get-session-counter)
  (ok (var-get session-counter))
)

;; Get current pose counter
(define-read-only (get-pose-counter)
  (ok (var-get pose-counter))
)

