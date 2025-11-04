;; Corrective Action Contract
;; Tracks violations with codes, deadlines, reinspection outcomes, and resolution notes

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-ACTION-NOT-FOUND (err u201))
(define-constant ERR-INVALID-CODE (err u202))
(define-constant ERR-INVALID-DEADLINE (err u203))
(define-constant ERR-ALREADY-RESOLVED (err u204))
(define-constant ERR-INVALID-INPUT (err u205))

;; Severity levels
(define-constant SEVERITY-MINOR u1)
(define-constant SEVERITY-MAJOR u2)
(define-constant SEVERITY-CRITICAL u3)

;; Status codes
(define-constant STATUS-PENDING u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-RESOLVED u3)
(define-constant STATUS-FAILED u4)
(define-constant STATUS-CLOSED u5)

;; Data Variables
(define-data-var action-counter uint u0)
(define-data-var total-actions uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map corrective-actions
  uint ;; action-id
  {
    action-id: uint,
    inspection-id: uint,
    violation-code: uint,
    violation-description: (string-utf8 500),
    severity: uint,
    corrective-action-required: (string-utf8 1000),
    deadline: uint,
    reinspection-date: (optional uint),
    reinspection-outcome: (optional (string-ascii 20)),
    resolution-notes: (optional (string-utf8 500)),
    status: uint,
    created-by: principal,
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map inspection-actions
  { inspection-id: uint, index: uint }
  uint ;; action-id
)

(define-map inspection-action-count
  uint ;; inspection-id
  uint ;; count
)

(define-map violation-code-actions
  { violation-code: uint, index: uint }
  uint ;; action-id
)

(define-map violation-code-count
  uint ;; violation-code
  uint ;; count
)

(define-map severity-statistics
  uint ;; severity level
  uint ;; count
)

(define-map status-statistics
  uint ;; status
  uint ;; count
)

(define-map authorized-managers
  principal
  bool
)

;; Read-only functions

(define-read-only (get-action (action-id uint))
  (map-get? corrective-actions action-id)
)

(define-read-only (get-inspection-action (inspection-id uint) (index uint))
  (match (map-get? inspection-actions { inspection-id: inspection-id, index: index })
    action-id (map-get? corrective-actions action-id)
    none
  )
)

(define-read-only (get-inspection-action-count (inspection-id uint))
  (default-to u0 (map-get? inspection-action-count inspection-id))
)

(define-read-only (get-violation-code-count (violation-code uint))
  (default-to u0 (map-get? violation-code-count violation-code))
)

(define-read-only (get-severity-count (severity uint))
  (default-to u0 (map-get? severity-statistics severity))
)

(define-read-only (get-status-count (status uint))
  (default-to u0 (map-get? status-statistics status))
)

(define-read-only (get-total-actions)
  (var-get total-actions)
)

(define-read-only (is-valid-severity (severity uint))
  (or
    (is-eq severity SEVERITY-MINOR)
    (or
      (is-eq severity SEVERITY-MAJOR)
      (is-eq severity SEVERITY-CRITICAL)
    )
  )
)

(define-read-only (is-valid-status (status uint))
  (or
    (is-eq status STATUS-PENDING)
    (or
      (is-eq status STATUS-IN-PROGRESS)
      (or
        (is-eq status STATUS-RESOLVED)
        (or
          (is-eq status STATUS-FAILED)
          (is-eq status STATUS-CLOSED)
        )
      )
    )
  )
)

(define-read-only (is-authorized-manager (manager principal))
  (or
    (is-eq manager CONTRACT-OWNER)
    (default-to false (map-get? authorized-managers manager))
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-action-details (action-id uint))
  (match (map-get? corrective-actions action-id)
    action (ok action)
    ERR-ACTION-NOT-FOUND
  )
)

(define-read-only (is-deadline-passed (action-id uint))
  (match (map-get? corrective-actions action-id)
    action (ok (> stacks-block-height (get deadline action)))
    ERR-ACTION-NOT-FOUND
  )
)

;; Public functions

(define-public (create-corrective-action
  (inspection-id uint)
  (violation-code uint)
  (violation-description (string-utf8 500))
  (severity uint)
  (corrective-action-required (string-utf8 1000))
  (deadline uint)
)
  (let
    (
      (new-action-id (+ (var-get action-counter) u1))
      (inspection-index (get-inspection-action-count inspection-id))
      (code-index (get-violation-code-count violation-code))
    )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-manager tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-severity severity) ERR-INVALID-CODE)
    (asserts! (> violation-code u0) ERR-INVALID-CODE)
    (asserts! (> (len violation-description) u0) ERR-INVALID-INPUT)
    (asserts! (> (len corrective-action-required) u0) ERR-INVALID-INPUT)
    (asserts! (> deadline stacks-block-height) ERR-INVALID-DEADLINE)
    
    ;; Create action
    (map-set corrective-actions new-action-id {
      action-id: new-action-id,
      inspection-id: inspection-id,
      violation-code: violation-code,
      violation-description: violation-description,
      severity: severity,
      corrective-action-required: corrective-action-required,
      deadline: deadline,
      reinspection-date: none,
      reinspection-outcome: none,
      resolution-notes: none,
      status: STATUS-PENDING,
      created-by: tx-sender,
      created-at: stacks-block-height,
      resolved-at: none
    })
    
    ;; Map to inspection
    (map-set inspection-actions 
      { inspection-id: inspection-id, index: inspection-index }
      new-action-id
    )
    (map-set inspection-action-count inspection-id (+ inspection-index u1))
    
    ;; Map to violation code
    (map-set violation-code-actions 
      { violation-code: violation-code, index: code-index }
      new-action-id
    )
    (map-set violation-code-count violation-code (+ code-index u1))
    
    ;; Update counters
    (var-set action-counter new-action-id)
    (var-set total-actions (+ (var-get total-actions) u1))
    (map-set severity-statistics severity (+ (get-severity-count severity) u1))
    (map-set status-statistics STATUS-PENDING (+ (get-status-count STATUS-PENDING) u1))
    
    (ok new-action-id)
  )
)

(define-public (update-action-status
  (action-id uint)
  (new-status uint)
)
  (let
    (
      (action (unwrap! (map-get? corrective-actions action-id) ERR-ACTION-NOT-FOUND))
      (old-status (get status action))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-manager tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-valid-status new-status) ERR-INVALID-INPUT)
    (asserts! (is-none (get resolved-at action)) ERR-ALREADY-RESOLVED)
    
    ;; Update status
    (map-set corrective-actions action-id 
      (merge action {
        status: new-status
      })
    )
    
    ;; Update statistics
    (map-set status-statistics old-status (- (get-status-count old-status) u1))
    (map-set status-statistics new-status (+ (get-status-count new-status) u1))
    
    (ok true)
  )
)

(define-public (record-reinspection
  (action-id uint)
  (reinspection-outcome (string-ascii 20))
  (resolution-notes (string-utf8 500))
)
  (let
    (
      (action (unwrap! (map-get? corrective-actions action-id) ERR-ACTION-NOT-FOUND))
      (old-status (get status action))
      (new-status (if (is-eq reinspection-outcome "PASS") STATUS-RESOLVED STATUS-FAILED))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-manager tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (get resolved-at action)) ERR-ALREADY-RESOLVED)
    
    ;; Record reinspection
    (map-set corrective-actions action-id 
      (merge action {
        reinspection-date: (some stacks-block-height),
        reinspection-outcome: (some reinspection-outcome),
        resolution-notes: (some resolution-notes),
        status: new-status,
        resolved-at: (some stacks-block-height)
      })
    )
    
    ;; Update statistics
    (map-set status-statistics old-status (- (get-status-count old-status) u1))
    (map-set status-statistics new-status (+ (get-status-count new-status) u1))
    
    (ok true)
  )
)

(define-public (close-action (action-id uint))
  (let
    (
      (action (unwrap! (map-get? corrective-actions action-id) ERR-ACTION-NOT-FOUND))
      (old-status (get status action))
    )
    ;; Validate
    (asserts! (is-authorized-manager tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status action) STATUS-RESOLVED) ERR-INVALID-INPUT)
    
    ;; Close action
    (map-set corrective-actions action-id 
      (merge action {
        status: STATUS-CLOSED
      })
    )
    
    ;; Update statistics
    (map-set status-statistics old-status (- (get-status-count old-status) u1))
    (map-set status-statistics STATUS-CLOSED (+ (get-status-count STATUS-CLOSED) u1))
    
    (ok true)
  )
)

(define-public (extend-deadline
  (action-id uint)
  (new-deadline uint)
)
  (let
    (
      (action (unwrap! (map-get? corrective-actions action-id) ERR-ACTION-NOT-FOUND))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-manager tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-none (get resolved-at action)) ERR-ALREADY-RESOLVED)
    (asserts! (> new-deadline stacks-block-height) ERR-INVALID-DEADLINE)
    (asserts! (> new-deadline (get deadline action)) ERR-INVALID-DEADLINE)
    
    ;; Update deadline
    (map-set corrective-actions action-id 
      (merge action {
        deadline: new-deadline
      })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (add-authorized-manager (manager principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-managers manager true)
    (ok true)
  )
)

(define-public (remove-authorized-manager (manager principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete authorized-managers manager)
    (ok true)
  )
)

(define-public (toggle-contract-pause)
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

;; Initialize statistics
(begin
  (map-set severity-statistics SEVERITY-MINOR u0)
  (map-set severity-statistics SEVERITY-MAJOR u0)
  (map-set severity-statistics SEVERITY-CRITICAL u0)
  (map-set status-statistics STATUS-PENDING u0)
  (map-set status-statistics STATUS-IN-PROGRESS u0)
  (map-set status-statistics STATUS-RESOLVED u0)
  (map-set status-statistics STATUS-FAILED u0)
  (map-set status-statistics STATUS-CLOSED u0)
  (map-set authorized-managers CONTRACT-OWNER true)
)

;; title: corrective-action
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

