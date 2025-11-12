;; Keylo - Portal Access Control System
;; A smart contract for managing digital gateways with entry permissions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-gate-closed (err u104))
(define-constant err-gate-open (err u105))
(define-constant err-invalid-time (err u106))

;; Data Variables
(define-data-var gateway-counter uint u0)

;; Data Maps
(define-map gateways
    { gateway-id: uint }
    {
        administrator: principal,
        designation: (string-ascii 50),
        is-closed: bool,
        initialized-at: uint,
        last-updated: uint
    }
)

(define-map entry-rights
    { gateway-id: uint, user: principal }
    { 
        can-close: bool,
        can-open: bool,
        bestowed-at: uint,
        bestowed-by: principal
    }
)

(define-map gateway-log
    { gateway-id: uint, sequence: uint }
    {
        event: (string-ascii 20),
        executor: principal,
        timestamp: uint
    }
)

(define-map gateway-log-counter
    { gateway-id: uint }
    { count: uint }
)

;; Read-Only Functions

(define-read-only (get-gateway (gateway-id uint))
    (ok (map-get? gateways { gateway-id: gateway-id }))
)

(define-read-only (get-gateway-status (gateway-id uint))
    (match (map-get? gateways { gateway-id: gateway-id })
        gateway-data (ok (get is-closed gateway-data))
        (err err-not-found)
    )
)

(define-read-only (get-entry-right (gateway-id uint) (user principal))
    (ok (map-get? entry-rights { gateway-id: gateway-id, user: user }))
)

(define-read-only (get-gateway-counter)
    (ok (var-get gateway-counter))
)

(define-read-only (is-gateway-administrator (gateway-id uint) (user principal))
    (match (map-get? gateways { gateway-id: gateway-id })
        gateway-data (ok (is-eq (get administrator gateway-data) user))
        (err err-not-found)
    )
)

(define-read-only (can-user-close (gateway-id uint) (user principal))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) (err err-not-found)))
            (right (map-get? entry-rights { gateway-id: gateway-id, user: user }))
        )
        (ok (or 
            (is-eq (get administrator gateway-data) user)
            (match right
                rt (get can-close rt)
                false
            )
        ))
    )
)

(define-read-only (can-user-open (gateway-id uint) (user principal))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) (err err-not-found)))
            (right (map-get? entry-rights { gateway-id: gateway-id, user: user }))
        )
        (ok (or 
            (is-eq (get administrator gateway-data) user)
            (match right
                rt (get can-open rt)
                false
            )
        ))
    )
)

(define-read-only (get-gateway-log-entry (gateway-id uint) (sequence uint))
    (ok (map-get? gateway-log { gateway-id: gateway-id, sequence: sequence }))
)

(define-read-only (get-gateway-log-count (gateway-id uint))
    (match (map-get? gateway-log-counter { gateway-id: gateway-id })
        counter (ok (get count counter))
        (ok u0)
    )
)

;; Private Functions

(define-private (record-log (gateway-id uint) (event (string-ascii 20)))
    (let
        (
            (current-count (match (map-get? gateway-log-counter { gateway-id: gateway-id })
                counter (get count counter)
                u0
            ))
        )
        (map-set gateway-log
            { gateway-id: gateway-id, sequence: current-count }
            {
                event: event,
                executor: tx-sender,
                timestamp: stacks-block-height
            }
        )
        (map-set gateway-log-counter
            { gateway-id: gateway-id }
            { count: (+ current-count u1) }
        )
        (ok true)
    )
)

;; Public Functions

(define-public (create-gateway (designation (string-ascii 50)))
    (let
        (
            (new-gateway-id (+ (var-get gateway-counter) u1))
        )
        (map-set gateways
            { gateway-id: new-gateway-id }
            {
                administrator: tx-sender,
                designation: designation,
                is-closed: false,
                initialized-at: stacks-block-height,
                last-updated: stacks-block-height
            }
        )
        (var-set gateway-counter new-gateway-id)
        (unwrap! (record-log new-gateway-id "created") (err u999))
        (ok new-gateway-id)
    )
)

(define-public (close-gateway (gateway-id uint))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
            (has-right (unwrap! (can-user-close gateway-id tx-sender) err-unauthorized))
        )
        (asserts! has-right err-unauthorized)
        (asserts! (not (get is-closed gateway-data)) err-gate-closed)
        
        (map-set gateways
            { gateway-id: gateway-id }
            (merge gateway-data { 
                is-closed: true,
                last-updated: stacks-block-height
            })
        )
        (unwrap! (record-log gateway-id "closed") (err u999))
        (ok true)
    )
)

(define-public (open-gateway (gateway-id uint))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
            (has-right (unwrap! (can-user-open gateway-id tx-sender) err-unauthorized))
        )
        (asserts! has-right err-unauthorized)
        (asserts! (get is-closed gateway-data) err-gate-open)
        
        (map-set gateways
            { gateway-id: gateway-id }
            (merge gateway-data { 
                is-closed: false,
                last-updated: stacks-block-height
            })
        )
        (unwrap! (record-log gateway-id "opened") (err u999))
        (ok true)
    )
)

(define-public (bestow-access (gateway-id uint) (user principal) (can-close bool) (can-open bool))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
        )
        (asserts! (is-eq (get administrator gateway-data) tx-sender) err-owner-only)
        
        (map-set entry-rights
            { gateway-id: gateway-id, user: user }
            {
                can-close: can-close,
                can-open: can-open,
                bestowed-at: stacks-block-height,
                bestowed-by: tx-sender
            }
        )
        (unwrap! (record-log gateway-id "access-bestowed") (err u999))
        (ok true)
    )
)

(define-public (revoke-right (gateway-id uint) (user principal))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
        )
        (asserts! (is-eq (get administrator gateway-data) tx-sender) err-owner-only)
        (asserts! (map-delete entry-rights { gateway-id: gateway-id, user: user }) err-not-found)
        (unwrap! (record-log gateway-id "access-revoked") (err u999))
        (ok true)
    )
)

(define-public (transfer-administration (gateway-id uint) (new-administrator principal))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
        )
        (asserts! (is-eq (get administrator gateway-data) tx-sender) err-owner-only)
        
        (map-set gateways
            { gateway-id: gateway-id }
            (merge gateway-data { 
                administrator: new-administrator,
                last-updated: stacks-block-height
            })
        )
        (unwrap! (record-log gateway-id "admin-transfer") (err u999))
        (ok true)
    )
)

(define-public (update-gateway-designation (gateway-id uint) (new-designation (string-ascii 50)))
    (let
        (
            (gateway-data (unwrap! (map-get? gateways { gateway-id: gateway-id }) err-not-found))
        )
        (asserts! (is-eq (get administrator gateway-data) tx-sender) err-owner-only)
        
        (map-set gateways
            { gateway-id: gateway-id }
            (merge gateway-data { 
                designation: new-designation,
                last-updated: stacks-block-height
            })
        )
        (unwrap! (record-log gateway-id "designation-updated") (err u999))
        (ok true)
    )
)