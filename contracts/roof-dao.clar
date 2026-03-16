;; RoofDAO - Local Housing DAO for Rent Control & Maintenance Management
;; A decentralized platform for community-driven housing governance

;; Error Constants
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-ALREADY-MEMBER (err u1001))
(define-constant ERR-NOT-MEMBER (err u1002))
(define-constant ERR-INSUFFICIENT-TOKENS (err u1003))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u1004))
(define-constant ERR-PROPOSAL-EXPIRED (err u1005))
(define-constant ERR-ALREADY-VOTED (err u1006))
(define-constant ERR-INVALID-PROPERTY (err u1007))
(define-constant ERR-INVALID-RENT-AMOUNT (err u1008))
(define-constant ERR-RENT-CAP-EXCEEDED (err u1009))
(define-constant ERR-MAINTENANCE-NOT-FOUND (err u1010))
(define-constant ERR-INVALID-STATUS (err u1011))
(define-constant ERR-CONTRACTOR-NOT-APPROVED (err u1012))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1013))
(define-constant ERR-INVALID-AMOUNT (err u1014))

;; Status Constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-EXECUTED u4)

;; Maintenance Status Constants
(define-constant MAINTENANCE-SUBMITTED u0)
(define-constant MAINTENANCE-ASSIGNED u1)
(define-constant MAINTENANCE-IN-PROGRESS u2)
(define-constant MAINTENANCE-COMPLETED u3)
(define-constant MAINTENANCE-PAID u4)

;; Proposal Type Constants
(define-constant PROPOSAL-RENT-CAP u0)
(define-constant PROPOSAL-MAINTENANCE-BUDGET u1)
(define-constant PROPOSAL-CONTRACTOR-APPROVAL u2)
(define-constant PROPOSAL-GOVERNANCE u3)

;; Contract Owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data Variables
(define-data-var next-proposal-id uint u1)
(define-data-var next-property-id uint u1)
(define-data-var next-maintenance-id uint u1)
(define-data-var global-rent-cap uint u10) ;; 10% default rent increase cap
(define-data-var dao-treasury uint u0)
(define-data-var total-members uint u0)
(define-data-var voting-period uint u1440) ;; 1440 blocks (~10 days)

;; Data Maps

;; Member management
(define-map members principal {
    token-balance: uint,
    join-date: uint,
    voting-power: uint,
    is-active: bool
})

;; Governance proposals
(define-map proposals uint {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    proposal-type: uint,
    target-value: uint,
    votes-for: uint,
    votes-against: uint,
    start-block: uint,
    end-block: uint,
    status: uint,
    executed: bool
})

;; Voting records
(define-map votes { proposal-id: uint, voter: principal } {
    vote: bool,
    voting-power: uint,
    block-height: uint
})

;; Property registry
(define-map properties uint {
    address: (string-ascii 200),
    owner: principal,
    current-rent: uint,
    last-rent-increase: uint,
    rent-cap-override: (optional uint),
    is-active: bool
})

;; Maintenance requests
(define-map maintenance-requests uint {
    property-id: uint,
    requester: principal,
    description: (string-ascii 300),
    estimated-cost: uint,
    assigned-contractor: (optional principal),
    status: uint,
    submission-date: uint,
    completion-date: (optional uint),
    actual-cost: uint
})

;; Approved contractors
(define-map contractors principal {
    name: (string-ascii 100),
    specialties: (string-ascii 200),
    approval-date: uint,
    total-jobs-completed: uint,
    average-rating: uint,
    is-approved: bool
})

;; Public Functions

;; Membership Functions
(define-public (join-dao (token-amount uint))
    (let (
        (caller tx-sender)
    )
        (asserts! (> token-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (is-none (map-get? members caller)) ERR-ALREADY-MEMBER)
        
        (map-set members caller {
            token-balance: token-amount,
            join-date: stacks-block-height,
            voting-power: token-amount,
            is-active: true
        })
        
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
    )
)

(define-public (add-tokens (amount uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        (map-set members caller (merge member-data {
            token-balance: (+ (get token-balance member-data) amount),
            voting-power: (+ (get voting-power member-data) amount)
        }))
        
        (ok true)
    )
)

;; Governance Functions
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (proposal-type uint) (target-value uint))
    (let (
        (caller tx-sender)
        (proposal-id (var-get next-proposal-id))
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (>= (get token-balance member-data) u100) ERR-INSUFFICIENT-TOKENS) ;; Minimum 100 tokens to propose
        
        (map-set proposals proposal-id {
            creator: caller,
            title: title,
            description: description,
            proposal-type: proposal-type,
            target-value: target-value,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height (var-get voting-period)),
            status: STATUS-ACTIVE,
            executed: false
        })
        
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

(define-public (cast-vote (proposal-id uint) (vote-for bool))
    (let (
        (caller tx-sender)
        (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
        (vote-key { proposal-id: proposal-id, voter: caller })
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status proposal-data) STATUS-ACTIVE) ERR-INVALID-STATUS)
        (asserts! (<= stacks-block-height (get end-block proposal-data)) ERR-PROPOSAL-EXPIRED)
        (asserts! (is-none (map-get? votes vote-key)) ERR-ALREADY-VOTED)
        
        (let (
            (voting-power (get voting-power member-data))
            (updated-proposal 
                (if vote-for
                    (merge proposal-data { votes-for: (+ (get votes-for proposal-data) voting-power) })
                    (merge proposal-data { votes-against: (+ (get votes-against proposal-data) voting-power) })
                )
            )
        )
            (map-set votes vote-key {
                vote: vote-for,
                voting-power: voting-power,
                block-height: stacks-block-height
            })
            
            (map-set proposals proposal-id updated-proposal)
            (ok true)
        )
    )
)

(define-public (execute-proposal (proposal-id uint))
    (let (
        (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
        (total-votes (+ (get votes-for proposal-data) (get votes-against proposal-data)))
    )
        (asserts! (is-eq (get status proposal-data) STATUS-ACTIVE) ERR-INVALID-STATUS)
        (asserts! (> stacks-block-height (get end-block proposal-data)) ERR-PROPOSAL-EXPIRED)
        (asserts! (not (get executed proposal-data)) ERR-INVALID-STATUS)
        
        (let (
            (approved (and (> total-votes u0) (> (get votes-for proposal-data) (get votes-against proposal-data))))
            (new-status (if approved STATUS-APPROVED STATUS-REJECTED))
        )
            (map-set proposals proposal-id (merge proposal-data {
                status: new-status,
                executed: true
            }))
            
            (if (and approved (is-eq (get proposal-type proposal-data) PROPOSAL-RENT-CAP))
                (var-set global-rent-cap (get target-value proposal-data))
                true
            )
            
            (ok approved)
        )
    )
)

;; Property Management Functions
(define-public (register-property (address (string-ascii 200)) (initial-rent uint))
    (let (
        (caller tx-sender)
        (property-id (var-get next-property-id))
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (> initial-rent u0) ERR-INVALID-RENT-AMOUNT)
        
        (map-set properties property-id {
            address: address,
            owner: caller,
            current-rent: initial-rent,
            last-rent-increase: stacks-block-height,
            rent-cap-override: none,
            is-active: true
        })
        
        (var-set next-property-id (+ property-id u1))
        (ok property-id)
    )
)

(define-public (update-rent (property-id uint) (new-rent uint))
    (let (
        (caller tx-sender)
        (property-data (unwrap! (map-get? properties property-id) ERR-INVALID-PROPERTY))
        (current-rent (get current-rent property-data))
        (rent-cap (default-to (var-get global-rent-cap) (get rent-cap-override property-data)))
        (max-allowed-rent (+ current-rent (/ (* current-rent rent-cap) u100)))
    )
        (asserts! (is-eq caller (get owner property-data)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active property-data) ERR-INVALID-PROPERTY)
        (asserts! (<= new-rent max-allowed-rent) ERR-RENT-CAP-EXCEEDED)
        
        (map-set properties property-id (merge property-data {
            current-rent: new-rent,
            last-rent-increase: stacks-block-height
        }))
        
        (ok true)
    )
)

;; Maintenance Management Functions
(define-public (submit-maintenance-request (property-id uint) (description (string-ascii 300)) (estimated-cost uint))
    (let (
        (caller tx-sender)
        (maintenance-id (var-get next-maintenance-id))
        (property-data (unwrap! (map-get? properties property-id) ERR-INVALID-PROPERTY))
    )
        (asserts! (get is-active property-data) ERR-INVALID-PROPERTY)
        (asserts! (> estimated-cost u0) ERR-INVALID-AMOUNT)
        
        (map-set maintenance-requests maintenance-id {
            property-id: property-id,
            requester: caller,
            description: description,
            estimated-cost: estimated-cost,
            assigned-contractor: none,
            status: MAINTENANCE-SUBMITTED,
            submission-date: stacks-block-height,
            completion-date: none,
            actual-cost: u0
        })
        
        (var-set next-maintenance-id (+ maintenance-id u1))
        (ok maintenance-id)
    )
)

(define-public (assign-contractor (maintenance-id uint) (contractor principal))
    (let (
        (caller tx-sender)
        (maintenance-data (unwrap! (map-get? maintenance-requests maintenance-id) ERR-MAINTENANCE-NOT-FOUND))
        (contractor-data (unwrap! (map-get? contractors contractor) ERR-CONTRACTOR-NOT-APPROVED))
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (>= (get token-balance member-data) u500) ERR-INSUFFICIENT-TOKENS) ;; Minimum tokens for assignment
        (asserts! (get is-approved contractor-data) ERR-CONTRACTOR-NOT-APPROVED)
        (asserts! (is-eq (get status maintenance-data) MAINTENANCE-SUBMITTED) ERR-INVALID-STATUS)
        
        (map-set maintenance-requests maintenance-id (merge maintenance-data {
            assigned-contractor: (some contractor),
            status: MAINTENANCE-ASSIGNED
        }))
        
        (ok true)
    )
)

(define-public (update-maintenance-status (maintenance-id uint) (new-status uint))
    (let (
        (caller tx-sender)
        (maintenance-data (unwrap! (map-get? maintenance-requests maintenance-id) ERR-MAINTENANCE-NOT-FOUND))
        (assigned-contractor (unwrap! (get assigned-contractor maintenance-data) ERR-NOT-AUTHORIZED))
    )
        (asserts! (is-eq caller assigned-contractor) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-status MAINTENANCE-COMPLETED) ERR-INVALID-STATUS)
        
        (map-set maintenance-requests maintenance-id (merge maintenance-data {
            status: new-status
        }))
        
        (ok true)
    )
)

(define-public (complete-maintenance (maintenance-id uint) (actual-cost uint))
    (let (
        (caller tx-sender)
        (maintenance-data (unwrap! (map-get? maintenance-requests maintenance-id) ERR-MAINTENANCE-NOT-FOUND))
        (assigned-contractor (unwrap! (get assigned-contractor maintenance-data) ERR-NOT-AUTHORIZED))
        (current-treasury (var-get dao-treasury))
    )
        (asserts! (is-eq caller assigned-contractor) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status maintenance-data) MAINTENANCE-COMPLETED) ERR-INVALID-STATUS)
        (asserts! (>= current-treasury actual-cost) ERR-INSUFFICIENT-FUNDS)
        (asserts! (> actual-cost u0) ERR-INVALID-AMOUNT)
        
        (map-set maintenance-requests maintenance-id (merge maintenance-data {
            status: MAINTENANCE-PAID,
            completion-date: (some stacks-block-height),
            actual-cost: actual-cost
        }))
        
        ;; Update contractor stats
        (let (
            (contractor-data (unwrap! (map-get? contractors assigned-contractor) ERR-CONTRACTOR-NOT-APPROVED))
        )
            (map-set contractors assigned-contractor (merge contractor-data {
                total-jobs-completed: (+ (get total-jobs-completed contractor-data) u1)
            }))
        )
        
        (var-set dao-treasury (- current-treasury actual-cost))
        (ok true)
    )
)

;; Contractor Management Functions
(define-public (register-contractor (name (string-ascii 100)) (specialties (string-ascii 200)))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        
        (map-set contractors caller {
            name: name,
            specialties: specialties,
            approval-date: stacks-block-height,
            total-jobs-completed: u0,
            average-rating: u0,
            is-approved: true
        })
        
        (ok true)
    )
)

;; Treasury Functions
(define-public (contribute-to-treasury (amount uint))
    (let (
        (caller tx-sender)
        (member-data (unwrap! (map-get? members caller) ERR-NOT-MEMBER))
    )
        (asserts! (get is-active member-data) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        
        (var-set dao-treasury (+ (var-get dao-treasury) amount))
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-member-info (member principal))
    (map-get? members member)
)

(define-read-only (get-proposal-info (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-property-info (property-id uint))
    (map-get? properties property-id)
)

(define-read-only (get-maintenance-info (maintenance-id uint))
    (map-get? maintenance-requests maintenance-id)
)

(define-read-only (get-contractor-info (contractor principal))
    (map-get? contractors contractor)
)

(define-read-only (get-vote-info (proposal-id uint) (voter principal))
    (map-get? votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-global-rent-cap)
    (var-get global-rent-cap)
)

(define-read-only (get-dao-treasury)
    (var-get dao-treasury)
)

(define-read-only (get-total-members)
    (var-get total-members)
)

(define-read-only (check-rent-compliance (property-id uint) (proposed-rent uint))
    (match (map-get? properties property-id)
        property-data
        (let (
            (current-rent (get current-rent property-data))
            (rent-cap (default-to (var-get global-rent-cap) (get rent-cap-override property-data)))
            (max-allowed-rent (+ current-rent (/ (* current-rent rent-cap) u100)))
        )
            (<= proposed-rent max-allowed-rent)
        )
        false
    )
)

(define-read-only (get-next-ids)
    {
        next-proposal-id: (var-get next-proposal-id),
        next-property-id: (var-get next-property-id),
        next-maintenance-id: (var-get next-maintenance-id)
    }
)

;; title: roof-dao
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

