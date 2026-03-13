;; Emergency Response Coordination Map Smart Contract
;; A blockchain-based system for coordinating emergency response operations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-already-registered (err u101))
(define-constant err-responder-not-found (err u102))
(define-constant err-not-verified (err u103))
(define-constant err-incident-not-found (err u104))
(define-constant err-aid-request-not-found (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-invalid-severity (err u107))
(define-constant err-invalid-coordinates (err u108))
(define-constant err-incident-resolved (err u109))
(define-constant err-already-fulfilled (err u110))

;; Status constants
(define-constant status-active "active")
(define-constant status-in-progress "in-progress")
(define-constant status-resolved "resolved")
(define-constant status-pending "pending")
(define-constant status-fulfilled "fulfilled")
(define-constant status-cancelled "cancelled")

;; Severity levels
(define-constant severity-critical u4)
(define-constant severity-high u3)
(define-constant severity-medium u2)
(define-constant severity-low u1)

;; Data Variables
(define-data-var incident-id-nonce uint u0)
(define-data-var aid-request-id-nonce uint u0)
(define-data-var total-responders uint u0)
(define-data-var total-incidents uint u0)
(define-data-var active-incidents-count uint u0)

;; Data Maps

;; Responder information
(define-map responders
  principal
  {
    name: (string-ascii 100),
    contact: (string-ascii 100),
    verified: bool,
    registered-at: uint,
    incidents-responded: uint,
    active: bool
  }
)

;; Incident tracking
(define-map incidents
  uint
  {
    reporter: principal,
    incident-type: (string-ascii 50),
    description: (string-ascii 500),
    latitude: int,
    longitude: int,
    severity: uint,
    status: (string-ascii 20),
    created-at: uint,
    updated-at: uint,
    resolved-at: (optional uint)
  }
)

;; Aid requests
(define-map aid-requests
  uint
  {
    incident-id: uint,
    requester: principal,
    aid-type: (string-ascii 100),
    quantity: uint,
    status: (string-ascii 20),
    requested-at: uint,
    fulfilled-at: (optional uint),
    fulfilled-by: (optional principal)
  }
)

;; Rescue location updates
(define-map rescue-locations
  { incident-id: uint, update-sequence: uint }
  {
    responder: principal,
    latitude: int,
    longitude: int,
    notes: (string-ascii 300),
    updated-at: uint
  }
)

;; Track rescue location update sequences per incident
(define-map incident-rescue-updates
  uint
  uint
)

;; Track aid requests per incident
(define-map incident-aid-request-count
  uint
  uint
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-valid-severity (severity uint))
  (and (>= severity severity-low) (<= severity severity-critical))
)

(define-private (is-valid-coordinates (lat int) (lon int))
  (and 
    (and (>= lat -90000000) (<= lat 90000000))
    (and (>= lon -180000000) (<= lon 180000000))
  )
)

(define-private (increment-rescue-updates (incident-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? incident-rescue-updates incident-id)))
    )
    (map-set incident-rescue-updates incident-id (+ current-count u1))
    current-count
  )
)

(define-private (increment-aid-request-count (incident-id uint))
  (let
    (
      (current-count (default-to u0 (map-get? incident-aid-request-count incident-id)))
    )
    (map-set incident-aid-request-count incident-id (+ current-count u1))
    (ok current-count)
  )
)

;; Read-Only Functions

(define-read-only (get-responder (responder principal))
  (map-get? responders responder)
)

(define-read-only (is-verified-responder (responder principal))
  (match (map-get? responders responder)
    responder-data (get verified responder-data)
    false
  )
)

(define-read-only (get-incident (incident-id uint))
  (map-get? incidents incident-id)
)

(define-read-only (get-aid-request (request-id uint))
  (map-get? aid-requests request-id)
)

(define-read-only (get-rescue-location (incident-id uint) (sequence uint))
  (map-get? rescue-locations { incident-id: incident-id, update-sequence: sequence })
)

(define-read-only (get-incident-rescue-update-count (incident-id uint))
  (default-to u0 (map-get? incident-rescue-updates incident-id))
)

(define-read-only (get-incident-aid-request-count (incident-id uint))
  (default-to u0 (map-get? incident-aid-request-count incident-id))
)

(define-read-only (get-incidents-count)
  (var-get total-incidents)
)

(define-read-only (get-active-incidents-count)
  (var-get active-incidents-count)
)

(define-read-only (get-total-responders)
  (var-get total-responders)
)

(define-read-only (get-contract-owner)
  contract-owner
)

;; Public Functions

;; Register as an emergency responder
(define-public (register-responder (name (string-ascii 100)) (contact (string-ascii 100)))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (is-none (map-get? responders caller)) err-already-registered)
    (map-set responders caller {
      name: name,
      contact: contact,
      verified: false,
      registered-at: stacks-block-height,
      incidents-responded: u0,
      active: true
    })
    (var-set total-responders (+ (var-get total-responders) u1))
    (ok true)
  )
)

;; Verify a responder (admin only)
(define-public (verify-responder (responder principal))
  (let
    (
      (responder-data (unwrap! (map-get? responders responder) err-responder-not-found))
    )
    (asserts! (is-contract-owner) err-unauthorized)
    (map-set responders responder
      (merge responder-data { verified: true })
    )
    (ok true)
  )
)

;; Unverify a responder (admin only)
(define-public (unverify-responder (responder principal))
  (let
    (
      (responder-data (unwrap! (map-get? responders responder) err-responder-not-found))
    )
    (asserts! (is-contract-owner) err-unauthorized)
    (map-set responders responder
      (merge responder-data { verified: false })
    )
    (ok true)
  )
)

;; Create a new emergency incident
(define-public (create-incident 
  (incident-type (string-ascii 50))
  (description (string-ascii 500))
  (latitude int)
  (longitude int)
  (severity uint)
)
  (let
    (
      (caller tx-sender)
      (new-incident-id (var-get incident-id-nonce))
      (responder-data (unwrap! (map-get? responders caller) err-responder-not-found))
    )
    (asserts! (get verified responder-data) err-not-verified)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    
    (map-set incidents new-incident-id {
      reporter: caller,
      incident-type: incident-type,
      description: description,
      latitude: latitude,
      longitude: longitude,
      severity: severity,
      status: status-active,
      created-at: stacks-block-height,
      updated-at: stacks-block-height,
      resolved-at: none
    })
    
    (map-set responders caller
      (merge responder-data { 
        incidents-responded: (+ (get incidents-responded responder-data) u1)
      })
    )
    
    (var-set incident-id-nonce (+ new-incident-id u1))
    (var-set total-incidents (+ (var-get total-incidents) u1))
    (var-set active-incidents-count (+ (var-get active-incidents-count) u1))
    
    (ok new-incident-id)
  )
)

;; Update incident status
(define-public (update-incident-status (incident-id uint) (new-status (string-ascii 20)))
  (let
    (
      (caller tx-sender)
      (incident-data (unwrap! (map-get? incidents incident-id) err-incident-not-found))
    )
    (asserts! (is-verified-responder caller) err-not-verified)
    (asserts! (not (is-eq (get status incident-data) status-resolved)) err-incident-resolved)
    
    (map-set incidents incident-id
      (merge incident-data {
        status: new-status,
        updated-at: stacks-block-height,
        resolved-at: (if (is-eq new-status status-resolved)
          (some stacks-block-height)
          (get resolved-at incident-data)
        )
      })
    )
    
    (if (is-eq new-status status-resolved)
      (var-set active-incidents-count (- (var-get active-incidents-count) u1))
      true
    )
    
    (ok true)
  )
)

;; Update incident severity
(define-public (update-incident-severity (incident-id uint) (new-severity uint))
  (let
    (
      (caller tx-sender)
      (incident-data (unwrap! (map-get? incidents incident-id) err-incident-not-found))
    )
    (asserts! (is-verified-responder caller) err-not-verified)
    (asserts! (is-valid-severity new-severity) err-invalid-severity)
    (asserts! (not (is-eq (get status incident-data) status-resolved)) err-incident-resolved)
    
    (map-set incidents incident-id
      (merge incident-data {
        severity: new-severity,
        updated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Submit an aid request for an incident
(define-public (submit-aid-request
  (incident-id uint)
  (aid-type (string-ascii 100))
  (quantity uint)
)
  (let
    (
      (caller tx-sender)
      (new-request-id (var-get aid-request-id-nonce))
      (incident-data (unwrap! (map-get? incidents incident-id) err-incident-not-found))
    )
    (asserts! (is-verified-responder caller) err-not-verified)
    (asserts! (not (is-eq (get status incident-data) status-resolved)) err-incident-resolved)
    
    (map-set aid-requests new-request-id {
      incident-id: incident-id,
      requester: caller,
      aid-type: aid-type,
      quantity: quantity,
      status: status-pending,
      requested-at: stacks-block-height,
      fulfilled-at: none,
      fulfilled-by: none
    })
    
    (unwrap! (increment-aid-request-count incident-id) err-invalid-status)
    (var-set aid-request-id-nonce (+ new-request-id u1))
    
    (ok new-request-id)
  )
)

;; Fulfill an aid request
(define-public (fulfill-aid-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (request-data (unwrap! (map-get? aid-requests request-id) err-aid-request-not-found))
    )
    (asserts! (is-verified-responder caller) err-not-verified)
    (asserts! (is-eq (get status request-data) status-pending) err-already-fulfilled)
    
    (map-set aid-requests request-id
      (merge request-data {
        status: status-fulfilled,
        fulfilled-at: (some stacks-block-height),
        fulfilled-by: (some caller)
      })
    )
    
    (ok true)
  )
)

;; Cancel an aid request
(define-public (cancel-aid-request (request-id uint))
  (let
    (
      (caller tx-sender)
      (request-data (unwrap! (map-get? aid-requests request-id) err-aid-request-not-found))
    )
    (asserts! (or (is-eq caller (get requester request-data)) (is-contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status request-data) status-pending) err-already-fulfilled)
    
    (map-set aid-requests request-id
      (merge request-data {
        status: status-cancelled
      })
    )
    
    (ok true)
  )
)

;; Update rescue location for an incident
(define-public (update-rescue-location
  (incident-id uint)
  (latitude int)
  (longitude int)
  (notes (string-ascii 300))
)
  (let
    (
      (caller tx-sender)
      (incident-data (unwrap! (map-get? incidents incident-id) err-incident-not-found))
      (update-sequence (increment-rescue-updates incident-id))
    )
    (asserts! (is-verified-responder caller) err-not-verified)
    (asserts! (is-valid-coordinates latitude longitude) err-invalid-coordinates)
    (asserts! (not (is-eq (get status incident-data) status-resolved)) err-incident-resolved)
    
    (map-set rescue-locations 
      { incident-id: incident-id, update-sequence: update-sequence }
      {
        responder: caller,
        latitude: latitude,
        longitude: longitude,
        notes: notes,
        updated-at: stacks-block-height
      }
    )
    
    (ok update-sequence)
  )
)

;; Update responder contact information
(define-public (update-responder-contact (new-contact (string-ascii 100)))
  (let
    (
      (caller tx-sender)
      (responder-data (unwrap! (map-get? responders caller) err-responder-not-found))
    )
    (map-set responders caller
      (merge responder-data { contact: new-contact })
    )
    (ok true)
  )
)

;; Deactivate responder account
(define-public (deactivate-responder)
  (let
    (
      (caller tx-sender)
      (responder-data (unwrap! (map-get? responders caller) err-responder-not-found))
    )
    (map-set responders caller
      (merge responder-data { active: false })
    )
    (ok true)
  )
)

;; Reactivate responder account
(define-public (reactivate-responder)
  (let
    (
      (caller tx-sender)
      (responder-data (unwrap! (map-get? responders caller) err-responder-not-found))
    )
    (map-set responders caller
      (merge responder-data { active: true })
    )
    (ok true)
  )
)

;; title: emergency-response-coordinator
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

