;; Inspection Record Contract
;; Manages restaurant health inspection records with establishment details, inspector ID, checklist results, and photos

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSPECTION-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SCORE (err u102))
(define-constant ERR-INVALID-INPUT (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))

;; Data Variables
(define-data-var inspection-counter uint u0)
(define-data-var total-inspections uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map inspections
  uint ;; inspection-id
  {
    inspection-id: uint,
    establishment-name: (string-ascii 200),
    establishment-license: (string-ascii 50),
    establishment-address: (string-ascii 300),
    inspector-id-hash: (buff 32),
    inspection-date: uint,
    inspection-score: uint,
    items-checked: uint,
    items-passed: uint,
    items-failed: uint,
    has-critical-violations: bool,
    photo-checksums: (list 5 (buff 32)),
    notes: (string-utf8 1000),
    compliance-status: (string-ascii 20),
    created-at: uint
  }
)

(define-map establishment-inspections
  { establishment-license: (string-ascii 50), index: uint }
  uint ;; inspection-id
)

(define-map establishment-inspection-count
  (string-ascii 50) ;; establishment-license
  uint ;; count
)

(define-map inspector-inspections
  { inspector-id-hash: (buff 32), index: uint }
  uint ;; inspection-id
)

(define-map inspector-inspection-count
  (buff 32) ;; inspector-id-hash
  uint ;; count
)

(define-map authorized-inspectors
  principal
  bool
)

(define-map score-statistics
  (string-ascii 1) ;; grade (A, B, C, F)
  uint ;; count
)

;; Read-only functions

(define-read-only (get-inspection (inspection-id uint))
  (map-get? inspections inspection-id)
)

(define-read-only (get-establishment-inspection (establishment-license (string-ascii 50)) (index uint))
  (match (map-get? establishment-inspections { establishment-license: establishment-license, index: index })
    inspection-id (map-get? inspections inspection-id)
    none
  )
)

(define-read-only (get-establishment-inspection-count (establishment-license (string-ascii 50)))
  (default-to u0 (map-get? establishment-inspection-count establishment-license))
)

(define-read-only (get-inspector-inspection-count (inspector-id-hash (buff 32)))
  (default-to u0 (map-get? inspector-inspection-count inspector-id-hash))
)

(define-read-only (get-total-inspections)
  (var-get total-inspections)
)

(define-read-only (is-authorized-inspector (inspector principal))
  (or
    (is-eq inspector CONTRACT-OWNER)
    (default-to false (map-get? authorized-inspectors inspector))
  )
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

(define-read-only (get-inspection-details (inspection-id uint))
  (match (map-get? inspections inspection-id)
    inspection (ok inspection)
    ERR-INSPECTION-NOT-FOUND
  )
)

(define-read-only (calculate-grade (score uint))
  (if (>= score u90)
    "A"
    (if (>= score u80)
      "B"
      (if (>= score u70)
        "C"
        "F"
      )
    )
  )
)

(define-read-only (get-score-count (grade (string-ascii 1)))
  (default-to u0 (map-get? score-statistics grade))
)

;; Public functions

(define-public (create-inspection
  (establishment-name (string-ascii 200))
  (establishment-license (string-ascii 50))
  (establishment-address (string-ascii 300))
  (inspector-id-hash (buff 32))
  (inspection-score uint)
  (items-checked uint)
  (items-passed uint)
  (items-failed uint)
  (has-critical-violations bool)
  (photo-checksums (list 5 (buff 32)))
  (notes (string-utf8 1000))
)
  (let
    (
      (new-inspection-id (+ (var-get inspection-counter) u1))
      (establishment-index (get-establishment-inspection-count establishment-license))
      (inspector-index (get-inspector-inspection-count inspector-id-hash))
      (grade (calculate-grade inspection-score))
      (compliance (if has-critical-violations "CRITICAL" 
                     (if (>= inspection-score u70) "PASS" "FAIL")))
    )
    ;; Validate inputs
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-inspector tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len establishment-name) u0) ERR-INVALID-INPUT)
    (asserts! (> (len establishment-license) u0) ERR-INVALID-INPUT)
    (asserts! (<= inspection-score u100) ERR-INVALID-SCORE)
    (asserts! (is-eq items-checked (+ items-passed items-failed)) ERR-INVALID-INPUT)
    
    ;; Create inspection
    (map-set inspections new-inspection-id {
      inspection-id: new-inspection-id,
      establishment-name: establishment-name,
      establishment-license: establishment-license,
      establishment-address: establishment-address,
      inspector-id-hash: inspector-id-hash,
      inspection-date: stacks-block-height,
      inspection-score: inspection-score,
      items-checked: items-checked,
      items-passed: items-passed,
      items-failed: items-failed,
      has-critical-violations: has-critical-violations,
      photo-checksums: photo-checksums,
      notes: notes,
      compliance-status: compliance,
      created-at: stacks-block-height
    })
    
    ;; Map to establishment
    (map-set establishment-inspections 
      { establishment-license: establishment-license, index: establishment-index }
      new-inspection-id
    )
    (map-set establishment-inspection-count establishment-license (+ establishment-index u1))
    
    ;; Map to inspector
    (map-set inspector-inspections 
      { inspector-id-hash: inspector-id-hash, index: inspector-index }
      new-inspection-id
    )
    (map-set inspector-inspection-count inspector-id-hash (+ inspector-index u1))
    
    ;; Update counters
    (var-set inspection-counter new-inspection-id)
    (var-set total-inspections (+ (var-get total-inspections) u1))
    (map-set score-statistics grade (+ (get-score-count grade) u1))
    
    (ok new-inspection-id)
  )
)

(define-public (add-photo-to-inspection
  (inspection-id uint)
  (photo-checksums (list 5 (buff 32)))
)
  (let
    (
      (inspection (unwrap! (map-get? inspections inspection-id) ERR-INSPECTION-NOT-FOUND))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-inspector tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Update photos
    (map-set inspections inspection-id 
      (merge inspection {
        photo-checksums: photo-checksums
      })
    )
    
    (ok true)
  )
)

(define-public (update-inspection-notes
  (inspection-id uint)
  (new-notes (string-utf8 1000))
)
  (let
    (
      (inspection (unwrap! (map-get? inspections inspection-id) ERR-INSPECTION-NOT-FOUND))
    )
    ;; Validate
    (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
    (asserts! (is-authorized-inspector tx-sender) ERR-NOT-AUTHORIZED)
    
    ;; Update notes
    (map-set inspections inspection-id 
      (merge inspection {
        notes: new-notes
      })
    )
    
    (ok true)
  )
)

;; Admin functions

(define-public (add-authorized-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-set authorized-inspectors inspector true)
    (ok true)
  )
)

(define-public (remove-authorized-inspector (inspector principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (map-delete authorized-inspectors inspector)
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
  (map-set score-statistics "A" u0)
  (map-set score-statistics "B" u0)
  (map-set score-statistics "C" u0)
  (map-set score-statistics "F" u0)
  (map-set authorized-inspectors CONTRACT-OWNER true)
)

;; title: inspection-record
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

