;; Wildlife Poaching Alert Network
;; A decentralized system for community rangers to report wildlife poaching incidents with GPS verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-alert (err u102))
(define-constant err-alert-not-found (err u103))
(define-constant err-already-verified (err u104))
(define-constant err-already-resolved (err u105))
(define-constant err-invalid-coordinates (err u106))
(define-constant err-ranger-not-found (err u107))
(define-constant err-already-registered (err u108))
(define-constant err-insufficient-reputation (err u109))
(define-constant err-invalid-status (err u110))
(define-constant err-cannot-verify-own-alert (err u111))
(define-constant err-alert-expired (err u112))
(define-constant err-invalid-evidence (err u113))

;; Alert status types
(define-constant status-pending u1)
(define-constant status-verified u2)
(define-constant status-investigating u3)
(define-constant status-resolved u4)
(define-constant status-false-alarm u5)

;; Severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Reputation thresholds
(define-constant min-reputation-for-verification u50)
(define-constant reputation-reward-report u10)
(define-constant reputation-reward-verification u5)
(define-constant reputation-penalty-false-alarm u20)

;; Data Variables
(define-data-var alert-counter uint u0)
(define-data-var ranger-counter uint u0)
(define-data-var total-alerts-resolved uint u0)
(define-data-var emergency-contact principal contract-owner)

;; Data Maps

;; Ranger registry with reputation system
(define-map rangers
  principal
  {
    ranger-id: uint,
    name: (string-ascii 50),
    region: (string-ascii 100),
    registered-at: uint,
    reputation-score: uint,
    total-reports: uint,
    verified-reports: uint,
    false-alarms: uint,
    active: bool
  }
)

;; Alert records with comprehensive tracking
(define-map alerts
  uint
  {
    alert-id: uint,
    reporter: principal,
    latitude: int,
    longitude: int,
    region: (string-ascii 100),
    species: (string-ascii 50),
    poacher-count: uint,
    vehicle-description: (string-ascii 200),
    weapon-type: (string-ascii 100),
    severity: uint,
    status: uint,
    timestamp: uint,
    verified-by: (optional principal),
    verified-at: (optional uint),
    resolved-at: (optional uint),
    evidence-hash: (string-ascii 64),
    additional-notes: (string-ascii 500)
  }
)

;; Alert verification tracking
(define-map alert-verifications
  { alert-id: uint, verifier: principal }
  {
    verified-at: uint,
    verification-notes: (string-ascii 300),
    confidence-level: uint
  }
)

;; Regional alert statistics
(define-map regional-stats
  (string-ascii 100)
  {
    total-alerts: uint,
    resolved-alerts: uint,
    active-alerts: uint,
    last-alert-time: uint
  }
)

;; Species tracking
(define-map species-alerts
  (string-ascii 50)
  {
    total-incidents: uint,
    last-incident: uint,
    high-risk: bool
  }
)

;; Alert response log
(define-map alert-responses
  uint
  {
    responders: (list 10 principal),
    response-time: uint,
    outcome: (string-ascii 200)
  }
)

;; Read-only functions

(define-read-only (get-alert (alert-id uint))
  (map-get? alerts alert-id)
)

(define-read-only (get-ranger-info (ranger principal))
  (map-get? rangers ranger)
)

(define-read-only (get-alert-verification (alert-id uint) (verifier principal))
  (map-get? alert-verifications { alert-id: alert-id, verifier: verifier })
)

(define-read-only (get-regional-stats (region (string-ascii 100)))
  (map-get? regional-stats region)
)

(define-read-only (get-species-stats (species (string-ascii 50)))
  (map-get? species-alerts species)
)

(define-read-only (get-alert-response (alert-id uint))
  (map-get? alert-responses alert-id)
)

(define-read-only (get-total-alerts)
  (var-get alert-counter)
)

(define-read-only (get-total-rangers)
  (var-get ranger-counter)
)

(define-read-only (get-total-resolved-alerts)
  (var-get total-alerts-resolved)
)

(define-read-only (is-ranger-registered (ranger principal))
  (is-some (map-get? rangers ranger))
)

(define-read-only (get-ranger-reputation (ranger principal))
  (match (map-get? rangers ranger)
    ranger-data (ok (get reputation-score ranger-data))
    (err err-ranger-not-found)
  )
)

(define-read-only (calculate-ranger-success-rate (ranger principal))
  (match (map-get? rangers ranger)
    ranger-data
      (let
        (
          (total (get total-reports ranger-data))
          (verified (get verified-reports ranger-data))
        )
        (if (> total u0)
          (ok (/ (* verified u100) total))
          (ok u0)
        )
      )
    (err err-ranger-not-found)
  )
)

(define-read-only (is-alert-active (alert-id uint))
  (match (map-get? alerts alert-id)
    alert-data
      (let ((status (get status alert-data)))
        (or (is-eq status status-pending)
            (or (is-eq status status-verified)
                (is-eq status status-investigating))))
    false
  )
)

;; Public functions

;; Register as a community ranger
(define-public (register-ranger (name (string-ascii 50)) (region (string-ascii 100)))
  (let
    (
      (ranger-id (+ (var-get ranger-counter) u1))
    )
    (asserts! (is-none (map-get? rangers tx-sender)) (err err-already-registered))
    (map-set rangers tx-sender {
      ranger-id: ranger-id,
      name: name,
      region: region,
      registered-at: burn-block-height,
      reputation-score: u100,
      total-reports: u0,
      verified-reports: u0,
      false-alarms: u0,
      active: true
    })
    (var-set ranger-counter ranger-id)
    (ok ranger-id)
  )
)

;; Submit a new wildlife poaching alert with GPS coordinates
(define-public (submit-alert
    (latitude int)
    (longitude int)
    (region (string-ascii 100))
    (species (string-ascii 50))
    (poacher-count uint)
    (vehicle-description (string-ascii 200))
    (weapon-type (string-ascii 100))
    (severity uint)
    (evidence-hash (string-ascii 64))
    (additional-notes (string-ascii 500))
  )
  (let
    (
      (alert-id (+ (var-get alert-counter) u1))
      (ranger-info (unwrap! (map-get? rangers tx-sender) (err err-not-authorized)))
    )
    ;; Validate inputs
    (asserts! (get active ranger-info) (err err-not-authorized))
    (asserts! (and (>= latitude -90000000) (<= latitude 90000000)) (err err-invalid-coordinates))
    (asserts! (and (>= longitude -180000000) (<= longitude 180000000)) (err err-invalid-coordinates))
    (asserts! (and (>= severity severity-low) (<= severity severity-critical)) (err err-invalid-alert))
    (asserts! (> (len evidence-hash) u0) (err err-invalid-evidence))
    
    ;; Create alert record
    (map-set alerts alert-id {
      alert-id: alert-id,
      reporter: tx-sender,
      latitude: latitude,
      longitude: longitude,
      region: region,
      species: species,
      poacher-count: poacher-count,
      vehicle-description: vehicle-description,
      weapon-type: weapon-type,
      severity: severity,
      status: status-pending,
      timestamp: burn-block-height,
      verified-by: none,
      verified-at: none,
      resolved-at: none,
      evidence-hash: evidence-hash,
      additional-notes: additional-notes
    })
    
    ;; Update ranger statistics
    (map-set rangers tx-sender
      (merge ranger-info { total-reports: (+ (get total-reports ranger-info) u1) })
    )
    
    ;; Update regional statistics
    (update-regional-stats region)
    
    ;; Update species tracking
    (update-species-stats species)
    
    ;; Increment counter
    (var-set alert-counter alert-id)
    
    ;; Award reputation points for reporting
    (try! (award-reputation tx-sender reputation-reward-report))
    
    (ok alert-id)
  )
)

;; Verify an alert reported by another ranger
(define-public (verify-alert
    (alert-id uint)
    (verification-notes (string-ascii 300))
    (confidence-level uint)
  )
  (let
    (
      (alert-data (unwrap! (map-get? alerts alert-id) (err err-alert-not-found)))
      (verifier-info (unwrap! (map-get? rangers tx-sender) (err err-not-authorized)))
    )
    ;; Validation checks
    (asserts! (not (is-eq tx-sender (get reporter alert-data))) (err err-cannot-verify-own-alert))
    (asserts! (get active verifier-info) (err err-not-authorized))
    (asserts! (>= (get reputation-score verifier-info) min-reputation-for-verification) (err err-insufficient-reputation))
    (asserts! (is-eq (get status alert-data) status-pending) (err err-already-verified))
    (asserts! (and (>= confidence-level u1) (<= confidence-level u10)) (err err-invalid-alert))
    
    ;; Record verification
    (map-set alert-verifications
      { alert-id: alert-id, verifier: tx-sender }
      {
        verified-at: burn-block-height,
        verification-notes: verification-notes,
        confidence-level: confidence-level
      }
    )
    
    ;; Update alert status
    (map-set alerts alert-id
      (merge alert-data {
        status: status-verified,
        verified-by: (some tx-sender),
        verified-at: (some burn-block-height)
      })
    )
    
    ;; Update reporter's verified reports count
    (let ((reporter-info (unwrap! (map-get? rangers (get reporter alert-data)) (err err-ranger-not-found))))
      (map-set rangers (get reporter alert-data)
        (merge reporter-info { verified-reports: (+ (get verified-reports reporter-info) u1) })
      )
    )
    
    ;; Award reputation to verifier
    (try! (award-reputation tx-sender reputation-reward-verification))
    
    (ok true)
  )
)

;; Update alert status (for authorized personnel)
(define-public (update-alert-status (alert-id uint) (new-status uint))
  (let
    (
      (alert-data (unwrap! (map-get? alerts alert-id) (err err-alert-not-found)))
      (ranger-info (unwrap! (map-get? rangers tx-sender) (err err-not-authorized)))
    )
    (asserts! (get active ranger-info) (err err-not-authorized))
    (asserts! (and (>= new-status status-pending) (<= new-status status-false-alarm)) (err err-invalid-status))
    
    ;; Update alert
    (map-set alerts alert-id
      (merge alert-data { status: new-status })
    )
    
    ;; If resolved, update counters
    (if (is-eq new-status status-resolved)
      (begin
        (var-set total-alerts-resolved (+ (var-get total-alerts-resolved) u1))
        (map-set alerts alert-id
          (merge alert-data {
            status: new-status,
            resolved-at: (some burn-block-height)
          })
        )
      )
      true
    )
    
    ;; Handle false alarm penalty
    (if (is-eq new-status status-false-alarm)
      (try! (penalize-false-alarm (get reporter alert-data)))
      true
    )
    
    (ok true)
  )
)

;; Record alert response
(define-public (record-response
    (alert-id uint)
    (responders (list 10 principal))
    (outcome (string-ascii 200))
  )
  (let
    (
      (alert-data (unwrap! (map-get? alerts alert-id) (err err-alert-not-found)))
      (ranger-info (unwrap! (map-get? rangers tx-sender) (err err-not-authorized)))
    )
    (asserts! (get active ranger-info) (err err-not-authorized))
    
    (map-set alert-responses alert-id {
      responders: responders,
      response-time: (- burn-block-height (get timestamp alert-data)),
      outcome: outcome
    })
    
    (ok true)
  )
)

;; Deactivate a ranger account
(define-public (deactivate-ranger (ranger principal))
  (let
    (
      (ranger-info (unwrap! (map-get? rangers ranger) (err err-ranger-not-found)))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-eq tx-sender ranger)) (err err-owner-only))
    
    (map-set rangers ranger
      (merge ranger-info { active: false })
    )
    
    (ok true)
  )
)

;; Reactivate a ranger account
(define-public (reactivate-ranger (ranger principal))
  (let
    (
      (ranger-info (unwrap! (map-get? rangers ranger) (err err-ranger-not-found)))
    )
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    
    (map-set rangers ranger
      (merge ranger-info { active: true })
    )
    
    (ok true)
  )
)

;; Update emergency contact
(define-public (set-emergency-contact (new-contact principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err err-owner-only))
    (var-set emergency-contact new-contact)
    (ok true)
  )
)

;; Private helper functions

(define-private (update-regional-stats (region (string-ascii 100)))
  (match (map-get? regional-stats region)
    existing-stats
      (map-set regional-stats region {
        total-alerts: (+ (get total-alerts existing-stats) u1),
        resolved-alerts: (get resolved-alerts existing-stats),
        active-alerts: (+ (get active-alerts existing-stats) u1),
        last-alert-time: burn-block-height
      })
    (map-set regional-stats region {
      total-alerts: u1,
      resolved-alerts: u0,
      active-alerts: u1,
      last-alert-time: burn-block-height
    })
  )
)

(define-private (update-species-stats (species (string-ascii 50)))
  (match (map-get? species-alerts species)
    existing-stats
      (map-set species-alerts species {
        total-incidents: (+ (get total-incidents existing-stats) u1),
        last-incident: burn-block-height,
        high-risk: (>= (+ (get total-incidents existing-stats) u1) u10)
      })
    (map-set species-alerts species {
      total-incidents: u1,
      last-incident: burn-block-height,
      high-risk: false
    })
  )
)

(define-private (award-reputation (ranger principal) (points uint))
  (match (map-get? rangers ranger)
    ranger-info
      (begin
        (map-set rangers ranger
          (merge ranger-info {
            reputation-score: (+ (get reputation-score ranger-info) points)
          })
        )
        (ok true)
      )
    (err err-ranger-not-found)
  )
)

(define-private (penalize-false-alarm (ranger principal))
  (match (map-get? rangers ranger)
    ranger-info
      (begin
        (map-set rangers ranger
          (merge ranger-info {
            reputation-score: (if (>= (get reputation-score ranger-info) reputation-penalty-false-alarm)
                                (- (get reputation-score ranger-info) reputation-penalty-false-alarm)
                                u0),
            false-alarms: (+ (get false-alarms ranger-info) u1)
          })
        )
        (ok true)
      )
    (err err-ranger-not-found)
  )
)

;; title: wildlife-alert-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

